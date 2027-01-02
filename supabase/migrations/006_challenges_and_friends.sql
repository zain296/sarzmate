-- SarzMate: Game Challenges, Daily Auto-Pair, Matchmaking Cleanup & Friend Requests
-- Run this migration in your Supabase SQL Editor after 001..005.

-- ============================================================
-- 1. GAME CHALLENGES TABLE
-- ============================================================
create table if not exists public.game_challenges (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.profiles(id) on delete cascade,
  receiver_id uuid not null references public.profiles(id) on delete cascade,
  minutes integer not null default 10 check (minutes in (1, 3, 5, 10, 15, 30, 1440)),
  increment_seconds integer not null default 0 check (increment_seconds >= 0 and increment_seconds <= 60),
  status text not null default 'pending' check (status in ('pending', 'accepted', 'declined', 'cancelled')),
  is_daily boolean not null default false,
  game_id uuid references public.online_games(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint chk_no_self_challenge check (sender_id <> receiver_id)
);

create index if not exists idx_game_challenges_receiver
  on public.game_challenges (receiver_id, status, created_at desc);

create index if not exists idx_game_challenges_sender
  on public.game_challenges (sender_id, status, created_at desc);

alter table public.game_challenges enable row level security;

drop policy if exists "Users can view their own challenges" on public.game_challenges;
create policy "Users can view their own challenges"
  on public.game_challenges
  for select
  to authenticated
  using (sender_id = auth.uid() or receiver_id = auth.uid());

-- ============================================================
-- 2. SEND GAME CHALLENGE RPC
--    For Daily (1440 min / 1 day per move): creates the ACTIVE
--    game immediately without waiting for acceptance.
-- ============================================================
create or replace function public.send_game_challenge(
  p_receiver_id uuid,
  p_minutes integer,
  p_increment integer default 0
)
returns public.game_challenges
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_game public.online_games;
  v_challenge public.game_challenges;
  v_initial_ms integer := p_minutes * 60000;
  v_daily boolean := (p_minutes >= 1440);
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;
  if v_uid = p_receiver_id then
    raise exception 'Cannot challenge yourself';
  end if;

  if v_daily then
    insert into public.online_games (
      white_id, black_id, status, minutes, increment_seconds, is_daily,
      white_time_ms, black_time_ms, turn_started_at
    )
    values (
      v_uid, p_receiver_id, 'active', 1440, 0, true,
      86400000, 86400000, now()
    )
    returning * into v_game;

    insert into public.game_challenges (
      sender_id, receiver_id, minutes, increment_seconds, status, is_daily, game_id
    )
    values (
      v_uid, p_receiver_id, 1440, 0, 'accepted', true, v_game.id
    )
    returning * into v_challenge;

    return v_challenge;
  end if;

  -- Cancel any older duplicate pending challenge between the same two players.
  update public.game_challenges
     set status = 'cancelled',
         updated_at = now()
   where sender_id = v_uid
     and receiver_id = p_receiver_id
     and status = 'pending';

  insert into public.game_challenges (
    sender_id, receiver_id, minutes, increment_seconds, status, is_daily
  )
  values (
    v_uid, p_receiver_id, p_minutes, p_increment, 'pending', false
  )
  returning * into v_challenge;

  return v_challenge;
end;
$$;

grant execute on function public.send_game_challenge(uuid, integer, integer) to authenticated;

-- ============================================================
-- 3. RESPOND TO GAME CHALLENGE RPC (Accept / Decline)
-- ============================================================
create or replace function public.respond_game_challenge(
  p_challenge_id uuid,
  p_accept boolean
)
returns public.game_challenges
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_challenge public.game_challenges;
  v_game public.online_games;
  v_initial_ms integer;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  select * into v_challenge
    from public.game_challenges
   where id = p_challenge_id
     and receiver_id = v_uid
     and status = 'pending'
   for update;

  if not found then
    raise exception 'Challenge not found or already answered';
  end if;

  if p_accept then
    v_initial_ms := v_challenge.minutes * 60000;
    insert into public.online_games (
      white_id, black_id, status, minutes, increment_seconds, is_daily,
      white_time_ms, black_time_ms, turn_started_at
    )
    values (
      v_challenge.sender_id, v_uid, 'active', v_challenge.minutes,
      v_challenge.increment_seconds, v_challenge.is_daily,
      v_initial_ms, v_initial_ms, now()
    )
    returning * into v_game;

    update public.game_challenges
       set status = 'accepted',
           game_id = v_game.id,
           updated_at = now()
     where id = p_challenge_id
     returning * into v_challenge;
  else
    update public.game_challenges
       set status = 'declined',
           updated_at = now()
     where id = p_challenge_id
     returning * into v_challenge;
  end if;

  return v_challenge;
end;
$$;

grant execute on function public.respond_game_challenge(uuid, boolean) to authenticated;

-- ============================================================
-- 4. CANCEL GAME CHALLENGE RPC
-- ============================================================
create or replace function public.cancel_game_challenge(p_challenge_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.game_challenges
     set status = 'cancelled',
         updated_at = now()
   where id = p_challenge_id
     and sender_id = auth.uid()
     and status = 'pending';
end;
$$;

grant execute on function public.cancel_game_challenge(uuid) to authenticated;

-- ============================================================
-- 5. IMPROVED MATCHMAKING: clean stale waiting rows & avoid self-match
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

  -- Clean up any previous stale waiting games by this user for the same pool.
  update public.online_games
     set status = 'aborted',
         result_reason = 'Superseded by new matchmaking request.',
         updated_at = now()
   where white_id = v_uid
     and status = 'waiting'
     and minutes = p_minutes
     and increment_seconds = p_increment;

  -- Pair with the oldest waiting opponent in the same time control.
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
           is_daily = (p_minutes >= 1440),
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
    v_uid, 'waiting', p_minutes, p_increment, (p_minutes >= 1440), v_initial_ms, v_initial_ms
  )
  returning * into v_game;

  return v_game;
end;
$$;

grant execute on function public.find_or_create_online_game(integer, integer) to authenticated;

-- ============================================================
-- 6. IMPROVED FRIEND REQUEST: auto-accept if reverse request exists
-- ============================================================
create or replace function public.send_friend_request(p_receiver_id uuid)
returns public.friend_requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_existing public.friend_requests;
  v_req public.friend_requests;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;
  if v_uid = p_receiver_id then
    raise exception 'Cannot send a friend request to yourself';
  end if;

  -- If the other user already sent a pending request, accept it immediately.
  select * into v_existing
    from public.friend_requests
   where sender_id = p_receiver_id
     and receiver_id = v_uid
     and status = 'pending'
   for update;

  if found then
    update public.friend_requests
       set status = 'accepted',
           updated_at = now()
     where id = v_existing.id
     returning * into v_req;
    return v_req;
  end if;

  insert into public.friend_requests (sender_id, receiver_id, status)
  values (v_uid, p_receiver_id, 'pending')
  on conflict (sender_id, receiver_id) do update
    set status = case when friend_requests.status = 'declined' then 'pending' else friend_requests.status end,
        updated_at = now()
  returning * into v_req;

  return v_req;
end;
$$;

grant execute on function public.send_friend_request(uuid) to authenticated;
grant execute on function public.respond_friend_request(uuid, boolean) to authenticated;
