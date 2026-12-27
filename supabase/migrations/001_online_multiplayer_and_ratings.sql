-- SarzMate: Real Turn-Based / Async-Safe Online Multiplayer & Server-Side FIDE Ratings
-- Run this migration in your Supabase SQL Editor (or via supabase db push).

-- ============================================================
-- 1. PROTECT PROFILE RATINGS FROM DIRECT CLIENT MODIFICATION
-- ============================================================
create or replace function public.prevent_client_rating_edit()
returns trigger
language plpgsql
security definer
as $$
begin
  -- Allow server-side SECURITY DEFINER functions (session_user/current_user checks)
  -- to update ratings, while blocking direct authenticated client writes.
  if current_setting('app.allow_rating_update', true) is distinct from 'true' then
    new.bullet_rating := old.bullet_rating;
    new.blitz_rating := old.blitz_rating;
    new.rapid_rating := old.rapid_rating;
    new.puzzle_rating := old.puzzle_rating;
    new.best_rapid_rating := old.best_rapid_rating;
    new.games_played := old.games_played;
    new.wins := old.wins;
    new.losses := old.losses;
    new.draws := old.draws;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_prevent_client_rating_edit on public.profiles;
create trigger trg_prevent_client_rating_edit
  before update on public.profiles
  for each row
  execute function public.prevent_client_rating_edit();

-- ============================================================
-- 2. FIDE-STYLE ELO CALCULATION (SERVER-SIDE)
-- ============================================================
create or replace function public.calculate_fide_elo_delta(
  p_player_rating integer,
  p_opponent_rating integer,
  p_score numeric,        -- 1.0 = win, 0.5 = draw, 0.0 = loss
  p_games_played integer
)
returns integer
language plpgsql
immutable
as $$
declare
  v_k numeric;
  v_expected numeric;
begin
  if p_games_played < 30 then
    v_k := 40;
  elsif p_player_rating >= 2400 then
    v_k := 10;
  else
    v_k := 20;
  end if;

  v_expected := 1.0 / (1.0 + power(10.0, (p_opponent_rating - p_player_rating)::numeric / 400.0));
  return round(v_k * (p_score - v_expected))::integer;
end;
$$;

-- ============================================================
-- 3. ONLINE GAMES TABLE
-- ============================================================
create table if not exists public.online_games (
  id uuid primary key default gen_random_uuid(),
  white_id uuid not null references public.profiles(id) on delete cascade,
  black_id uuid references public.profiles(id) on delete cascade,
  status text not null default 'waiting' check (status in ('waiting', 'active', 'finished', 'aborted')),
  fen text not null default 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
  moves jsonb not null default '[]'::jsonb,
  turn text not null default 'w' check (turn in ('w', 'b')),
  minutes integer not null default 10 check (minutes in (1, 3, 5, 10, 15, 30)),
  increment_seconds integer not null default 0 check (increment_seconds >= 0 and increment_seconds <= 60),
  white_time_ms integer not null,
  black_time_ms integer not null,
  turn_started_at timestamptz,
  winner text check (winner in ('w', 'b', 'draw')),
  result_reason text,
  white_rating_delta integer not null default 0,
  black_rating_delta integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_online_games_waiting
  on public.online_games (status, minutes, increment_seconds, created_at)
  where status = 'waiting';

create index if not exists idx_online_games_players
  on public.online_games (white_id, black_id, status);

alter table public.online_games enable row level security;

drop policy if exists "Players can view their games or open waiting games" on public.online_games;
create policy "Players can view their games or open waiting games"
  on public.online_games
  for select
  to authenticated
  using (
    status = 'waiting'
    or white_id = auth.uid()
    or black_id = auth.uid()
  );

-- Direct client inserts/updates are denied; clients use RPCs below.
drop policy if exists "No direct inserts" on public.online_games;
drop policy if exists "No direct updates" on public.online_games;

-- ============================================================
-- 4. MATCHMAKING RPC: FIND OR CREATE WAITING GAME
-- ============================================================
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

  -- Try to join an existing waiting game from another player with row locking.
  select *
    into v_game
    from public.online_games
   where status = 'waiting'
     and minutes = p_minutes
     and increment_seconds = p_increment
     and white_id <> v_uid
     and created_at > now() - interval '10 minutes'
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

  -- Otherwise create a new waiting game.
  insert into public.online_games (
    white_id, status, minutes, increment_seconds, white_time_ms, black_time_ms
  )
  values (
    v_uid, 'waiting', p_minutes, p_increment, v_initial_ms, v_initial_ms
  )
  returning * into v_game;

  return v_game;
end;
$$;

-- ============================================================
-- 5. CANCEL WAITING GAME RPC
-- ============================================================
create or replace function public.cancel_waiting_game(p_game_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.online_games
     set status = 'aborted',
         result_reason = 'Cancelled before match started.',
         updated_at = now()
   where id = p_game_id
     and white_id = auth.uid()
     and status = 'waiting';
end;
$$;

-- ============================================================
-- 6. SUBMIT MOVE RPC (SERVER-TIMESTAMPED CLOCKS)
-- ============================================================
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

  if v_game.turn_started_at is not null then
    v_elapsed_ms := greatest(
      0,
      floor(extract(epoch from (now() - v_game.turn_started_at)) * 1000)::integer
    );
  end if;

  v_inc_ms := v_game.increment_seconds * 1000;
  v_white_ms := v_game.white_time_ms;
  v_black_ms := v_game.black_time_ms;

  if v_game.turn = 'w' then
    v_white_ms := greatest(0, v_white_ms - v_elapsed_ms);
    if v_white_ms > 0 then
      v_white_ms := v_white_ms + v_inc_ms;
    end if;
  else
    v_black_ms := greatest(0, v_black_ms - v_elapsed_ms);
    if v_black_ms > 0 then
      v_black_ms := v_black_ms + v_inc_ms;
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

-- ============================================================
-- 7. FINISH GAME & UPDATE FIDE RATINGS ATOMICALLY
-- ============================================================
create or replace function public.finish_online_game(
  p_game_id uuid,
  p_winner text,   -- 'w', 'b', or 'draw'
  p_reason text
)
returns public.online_games
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_game public.online_games;
  v_white public.profiles;
  v_black public.profiles;
  v_w_score numeric;
  v_b_score numeric;
  v_w_rating integer;
  v_b_rating integer;
  v_w_delta integer;
  v_b_delta integer;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  if p_winner not in ('w', 'b', 'draw') then
    raise exception 'Invalid winner value';
  end if;

  select * into v_game
    from public.online_games
   where id = p_game_id
   for update;

  if not found then
    raise exception 'Game not found';
  end if;

  if v_uid <> v_game.white_id and v_uid <> v_game.black_id then
    raise exception 'Not a participant in this game';
  end if;

  if v_game.status = 'finished' then
    return v_game;
  end if;

  if v_game.status <> 'active' then
    raise exception 'Game is not active';
  end if;

  select * into v_white from public.profiles where id = v_game.white_id for update;
  select * into v_black from public.profiles where id = v_game.black_id for update;

  -- Choose rating pool by time control.
  if v_game.minutes <= 2 then
    v_w_rating := v_white.bullet_rating;
    v_b_rating := v_black.bullet_rating;
  elsif v_game.minutes <= 5 then
    v_w_rating := v_white.blitz_rating;
    v_b_rating := v_black.blitz_rating;
  else
    v_w_rating := v_white.rapid_rating;
    v_b_rating := v_black.rapid_rating;
  end if;

  if p_winner = 'w' then
    v_w_score := 1.0; v_b_score := 0.0;
  elsif p_winner = 'b' then
    v_w_score := 0.0; v_b_score := 1.0;
  else
    v_w_score := 0.5; v_b_score := 0.5;
  end if;

  v_w_delta := public.calculate_fide_elo_delta(v_w_rating, v_b_rating, v_w_score, v_white.games_played);
  v_b_delta := public.calculate_fide_elo_delta(v_b_rating, v_w_rating, v_b_score, v_black.games_played);

  -- Permit trigger bypass strictly within this server-side transaction.
  perform set_config('app.allow_rating_update', 'true', true);

  update public.profiles
     set bullet_rating = case when v_game.minutes <= 2 then greatest(400, bullet_rating + v_w_delta) else bullet_rating end,
         blitz_rating  = case when v_game.minutes > 2 and v_game.minutes <= 5 then greatest(400, blitz_rating + v_w_delta) else blitz_rating end,
         rapid_rating  = case when v_game.minutes > 5 then greatest(400, rapid_rating + v_w_delta) else rapid_rating end,
         best_rapid_rating = case when v_game.minutes > 5 then greatest(best_rapid_rating, greatest(400, rapid_rating + v_w_delta)) else best_rapid_rating end,
         games_played = games_played + 1,
         wins   = wins   + case when p_winner = 'w' then 1 else 0 end,
         losses = losses + case when p_winner = 'b' then 1 else 0 end,
         draws  = draws  + case when p_winner = 'draw' then 1 else 0 end
   where id = v_game.white_id;

  update public.profiles
     set bullet_rating = case when v_game.minutes <= 2 then greatest(400, bullet_rating + v_b_delta) else bullet_rating end,
         blitz_rating  = case when v_game.minutes > 2 and v_game.minutes <= 5 then greatest(400, blitz_rating + v_b_delta) else blitz_rating end,
         rapid_rating  = case when v_game.minutes > 5 then greatest(400, rapid_rating + v_b_delta) else rapid_rating end,
         best_rapid_rating = case when v_game.minutes > 5 then greatest(best_rapid_rating, greatest(400, rapid_rating + v_b_delta)) else best_rapid_rating end,
         games_played = games_played + 1,
         wins   = wins   + case when p_winner = 'b' then 1 else 0 end,
         losses = losses + case when p_winner = 'w' then 1 else 0 end,
         draws  = draws  + case when p_winner = 'draw' then 1 else 0 end
   where id = v_game.black_id;

  update public.online_games
     set status = 'finished',
         winner = p_winner,
         result_reason = p_reason,
         white_rating_delta = v_w_delta,
         black_rating_delta = v_b_delta,
         updated_at = now()
   where id = p_game_id
   returning * into v_game;

  return v_game;
end;
$$;
