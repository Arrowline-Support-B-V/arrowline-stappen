-- Deelnemers kunnen vooraf (door de organisatie) worden aangemaakt vanuit de aanmeldingen.
-- Bij het eerste inloggen koppelt claim_registration het account aan die bestaande rij, in plaats van een nieuwe te maken.
alter table participants add column registration_id bigint unique references registrations(id) on delete set null;

create or replace function claim_registration() returns participants
language plpgsql security definer set search_path = public as $$
declare me participants; em text; rg registrations; started boolean := today_nl() >= (select start_date from challenge);
begin
  if auth.uid() is null then raise exception 'Niet ingelogd'; end if;
  select * into me from participants where auth_user_id = auth.uid();
  if me.id is not null and started then return me; end if;
  select lower(email) into em from auth.users where id = auth.uid();
  select * into rg from registrations where email = em;
  if rg.id is null then
    if me.id is not null then return me; end if;
    raise exception 'Niet aangemeld: meld je eerst aan via het aanmeldformulier';
  end if;
  if me.id is null then                                              -- vooraf aangemaakte deelnemer: alleen koppelen
    update participants set auth_user_id = auth.uid() where registration_id = rg.id and auth_user_id is null returning * into me;
    if me.id is not null then return me; end if;
  end if;
  if rg.team_id is null then raise exception 'Nog niet ingedeeld: de organisatie deelt de teams binnenkort in'; end if;
  if started and me.id is null then raise exception 'Inschrijven is gesloten: de challenge is gestart'; end if;
  insert into participants (auth_user_id, name, team_id, source, registration_id) values (auth.uid(), rg.name, rg.team_id, 'screenshot', rg.id)
  on conflict (auth_user_id) do update set name = excluded.name, team_id = excluded.team_id, registration_id = excluded.registration_id
  returning * into me;
  return me;
end $$;

-- Organisatie: maak voor elke ingedeelde aanmelding een deelnemer aan (en werk naam/team bij). Niet aanroepbaar vanuit de app.
create function create_participants() returns int
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  insert into participants (name, team_id, source, registration_id, auth_user_id)
  select rg.name, rg.team_id, 'screenshot', rg.id, (select u.id from auth.users u where lower(u.email) = rg.email)
  from registrations rg where rg.team_id is not null
  on conflict (registration_id) do update set name = excluded.name, team_id = excluded.team_id;
  get diagnostics n = row_count; return n;
end $$;
revoke all on function create_participants() from public, anon, authenticated;
