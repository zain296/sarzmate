-- SarzMate: DB-checked Password Reset + Real Friend Requests
-- Run this migration in your Supabase SQL Editor after 001_online_multiplayer_and_ratings.sql.

-- ============================================================
-- 1. CHECK IF EMAIL IS REGISTERED BEFORE SENDING ANY RESET MAIL
-- ============================================================
create or replace function public.check_email_registered(p_email text)
returns boolean
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_exists boolean;
begin
  if p_email is null or length(trim(p_email)) = 0 then
    return false;
  end if;

  select exists (
    select 1
      from auth.users
     where lower(email) = lower(trim(p_email))
  ) into v_exists;

  return coalesce(v_exists, false);
end;
$$;

grant execute on function public.check_email_registered(text) to anon, authenticated;

-- ============================================================
-- 2. FRIEND REQUESTS TABLE
-- ============================================================
create table if not exists public.friend_requests (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.profiles(id) on delete cascade,
  receiver_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending', 'accepted', 'declined')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint chk_no_self_request check (sender_id <> receiver_id),
  unique (sender_id, receiver_id)
);

alter table public.friend_requests enable row level security;

drop policy if exists "Users can view their own friend requests" on public.friend_requests;
create policy "Users can view their own friend requests"
  on public.friend_requests
  for select
  to authenticated
  using (sender_id = auth.uid() or receiver_id = auth.uid());

-- ============================================================
-- 3. SEND & RESPOND FRIEND REQUEST RPCs
-- ============================================================
create or replace function public.send_friend_request(p_receiver_id uuid)
returns public.friend_requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_req public.friend_requests;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;
  if v_uid = p_receiver_id then
    raise exception 'Cannot send a friend request to yourself';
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

create or replace function public.respond_friend_request(
  p_request_id uuid,
  p_accept boolean
)
returns public.friend_requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_req public.friend_requests;
begin
  select * into v_req
    from public.friend_requests
   where id = p_request_id
     and receiver_id = v_uid
     and status = 'pending'
   for update;

  if not found then
    raise exception 'Friend request not found';
  end if;

  update public.friend_requests
     set status = case when p_accept then 'accepted' else 'declined' end,
         updated_at = now()
   where id = p_request_id
   returning * into v_req;

  return v_req;
end;
$$;
