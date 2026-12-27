-- SarzMate: Fix player search (RLS-safe RPC) + Daily Games (1 day / move)
-- Run this in Supabase SQL Editor after 001 and 002.

-- ============================================================
-- 1. PUBLIC PLAYER SEARCH RPC (bypasses restrictive SELECT RLS safely)
--    Searches username, full_name, AND player_code (e.g. SM-482917).
-- ============================================================
create or replace function public.search_players(p_query text default '')
returns table (
  id uuid,
  username text,
  full_name text,
  player_code text,
  rapid_rating integer,
  blitz_rating integer,
  bullet_rating integer,
  puzzle_rating integer,
  games_played integer,
  wins integer,
  losses integer,
  draws integer
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_q text := regexp_replace(trim(coalesce(p_query, '')), '^@+', '');
begin
  return query
  select p.id,
         p.username,
         coalesce(p.full_name, ''),
         coalesce(p.player_code, ''),
         coalesce(p.rapid_rating, 1200),
         coalesce(p.blitz_rating, 1200),
         coalesce(p.bullet_rating, 1200),
         coalesce(p.puzzle_rating, 1200),
         coalesce(p.games_played, 0),
         coalesce(p.wins, 0),
         coalesce(p.losses, 0),
         coalesce(p.draws, 0)
    from public.profiles p
   where (v_uid is null or p.id <> v_uid)
     and (
       v_q = ''
       or p.username ilike '%' || v_q || '%'
       or coalesce(p.full_name, '') ilike '%' || v_q || '%'
       or coalesce(p.player_code, '') ilike '%' || v_q || '%'
     )
   order by p.rapid_rating desc nulls last
   limit 30;
end;
$$;

grant execute on function public.search_players(text) to anon, authenticated;

-- Also ensure authenticated users can read public profile fields when viewing a friend profile.
drop policy if exists "Authenticated users can view player profiles" on public.profiles;
create policy "Authenticated users can view player profiles"
  on public.profiles
  for select
  to authenticated
  using (true);

-- ============================================================
-- 2. ENABLE DAILY GAMES (minutes = 1440 => 1 day per move)
-- ============================================================
alter table public.online_games
  drop constraint if exists online_games_minutes_check;

alter table public.online_games
  add constraint online_games_minutes_check
  check (minutes in (1, 3, 5, 10, 15, 30, 1440));

alter table public.online_games
  add column if not exists is_daily boolean not null default false;

-- Update submit_online_move so daily games reset the opponent's move clock to 24h on every move.
create or replace function public.submit_online_move(
  p_game_id uuid,
  p_fen text,
  p_san text,
  p_next_turn text
)
returns public.online_games
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_game public.online_games;
  v_elapsed_ms integer := 0;
  v_white_ms integer;
  v_black_ms integer;
  v_inc_ms integer;
  v_daily_ms constant integer := 86400000;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  select * into v_game
    from public.online_games
   where id = p_game_id
   for update;

  if not found then
    raise exception 'Game not found';
  end if;

  if v_game.status <> 'active' then
    raise exception 'Game is not active';
  end if;

  if (v_game.turn = 'w' and v_game.white_id <> v_uid)
     or (v_game.turn = 'b' and v_game.black_id <> v_uid) then
    raise exception 'It is not your turn';
  end if;

  v_white_ms := v_game.white_time_ms;
  v_black_ms := v_game.black_time_ms;

  if v_game.minutes = 1440 or v_game.is_daily then
    -- Daily chess: each player always gets a fresh 24h window when it's their turn.
    if p_next_turn = 'w' then
      v_white_ms := v_daily_ms;
    else
      v_black_ms := v_daily_ms;
    end if;
  else
    if v_game.turn_started_at is not null then
      v_elapsed_ms := greatest(
        0,
        floor(extract(epoch from (now() - v_game.turn_started_at)) * 1000)::integer
      );
    end if;
    v_inc_ms := v_game.increment_seconds * 1000;
    if v_game.turn = 'w' then
      v_white_ms := greatest(0, v_white_ms - v_elapsed_ms);
      if v_white_ms > 0 then v_white_ms := v_white_ms + v_inc_ms; end if;
    else
      v_black_ms := greatest(0, v_black_ms - v_elapsed_ms);
      if v_black_ms > 0 then v_black_ms := v_black_ms + v_inc_ms; end if;
    end if;
  end if;

  update public.online_games
     set fen = p_fen,
         moves = v_game.moves || to_jsonb(p_san),
         turn = p_next_turn,
         white_time_ms = v_white_ms,
         black_time_ms = v_black_ms,
         turn_started_at = now(),
         updated_at = now()
   where id = p_game_id
   returning * into v_game;

  return v_game;
end;
$$;

-- Also update matchmaking RPC to mark is_daily automatically for 1440-minute games.
create or replace function public.find_or_create_online_game(
  p_minutes integer,
  p_increment integer default 0
)
returns public.online_games
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_game public.online_games;
  v_initial_ms integer := p_minutes * 60000;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  select *
    into v_game
    from public.online_games
   where status = 'waiting'
     and minutes = p_minutes
     and increment_seconds = p_increment
     and white_id <> v_uid
     and created_at > now() - interval '24 hours'
   order by created_at asc
   limit 1
   for update skip locked;

  if found then
    update public.online_games
       set black_id = v_uid,
           status = 'active',
           turn_started_at = now(),
           updated_at = now()
     where id = v_game.id
     returning * into v_game;
    return v_game;
  end if;

  insert into public.online_games (
    white_id, status, minutes, increment_seconds, is_daily, white_time_ms, black_time_ms
  )
  values (
    v_uid, 'waiting', p_minutes, p_increment, (p_minutes = 1440), v_initial_ms, v_initial_ms
  )
  returning * into v_game;

  return v_game;
end;
$$;
