-- SarzMate: Login with Username or Email
-- Run this in Supabase SQL Editor after 001–004.

create or replace function public.get_email_by_username(p_username text)
returns text
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_clean text := regexp_replace(trim(coalesce(p_username, '')), '^@+', '');
  v_email text;
begin
  if length(v_clean) < 3 then
    return null;
  end if;

  select u.email
    into v_email
    from public.profiles p
    join auth.users u on u.id = p.id
   where lower(p.username) = lower(v_clean)
   limit 1;

  return v_email;
end;
$$;

grant execute on function public.get_email_by_username(text) to anon, authenticated;
