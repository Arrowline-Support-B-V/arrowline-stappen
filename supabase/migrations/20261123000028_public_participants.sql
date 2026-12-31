-- Deelnemerslijst (voornamen) voor de ranglijst, ook vóór de eerste afgeronde dag. Alleen voor ingelogde gebruikers.
create or replace function public.public_participants()
returns table(participant_id uuid, name text, team_id integer, avatar integer)
language sql stable security definer set search_path = public as $$
  select p.id, p.name, p.team_id, p.avatar::int from participants p
  where p.team_id is not null and p.active and p.auth_user_id is not null and auth.uid() is not null
  order by p.name
$$;
revoke all on function public.public_participants() from public, anon;
grant execute on function public.public_participants() to authenticated;
