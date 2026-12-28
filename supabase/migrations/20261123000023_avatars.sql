-- Gekozen avatar per deelnemer, zodat anderen hem zien op de ranglijst
alter table participants add column if not exists avatar smallint check (avatar between 0 and 999);

create or replace function set_my_avatar(p_avatar int) returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_avatar is null or p_avatar < 0 or p_avatar > 999 then raise exception 'Ongeldige avatar'; end if;
  update participants set avatar = p_avatar where auth_user_id = auth.uid();
end $$;

create or replace function public_avatars() returns table (participant_id uuid, avatar int)
language sql security definer stable set search_path = public as $$
  select id, avatar::int from participants where avatar is not null and team_id is not null and auth.uid() is not null
$$;

revoke execute on function set_my_avatar(int), public_avatars() from public, anon;
grant execute on function set_my_avatar(int), public_avatars() to authenticated, service_role;
