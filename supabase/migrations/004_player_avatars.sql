-- SarzMate: Complete Player Display Picture (DP) System
-- Run this in Supabase SQL Editor after 001, 002, and 003.

-- ============================================================
-- 1. ADD avatar_url COLUMN TO PROFILES
-- ============================================================
alter table public.profiles
  add column if not exists avatar_url text not null default '';

-- ============================================================
-- 2. CREATE PUBLIC `avatars` STORAGE BUCKET + RLS POLICIES
--    Each user can only upload/update/delete files inside their
--    own folder: avatars/<auth.uid()>/avatar.<ext>
-- ============================================================
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'avatars',
  'avatars',
  true,
  2097152, -- 2 MB max per avatar
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
  set public = true,
      file_size_limit = 2097152,
      allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp'];

drop policy if exists "Anyone can view avatars" on storage.objects;
create policy "Anyone can view avatars"
  on storage.objects
  for select
  using (bucket_id = 'avatars');

drop policy if exists "Users can upload their own avatar" on storage.objects;
create policy "Users can upload their own avatar"
  on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Users can update their own avatar" on storage.objects;
create policy "Users can update their own avatar"
  on storage.objects
  for update
  to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Users can delete their own avatar" on storage.objects;
create policy "Users can delete their own avatar"
  on storage.objects
  for delete
  to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- ============================================================
-- 3. UPDATE search_players RPC TO RETURN avatar_url
-- ============================================================
drop function if exists public.search_players(text);

create or replace function public.search_players(p_query text default '')
returns table (
  id uuid,
  username text,
  full_name text,
  player_code text,
  avatar_url text,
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
         coalesce(p.avatar_url, ''),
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
