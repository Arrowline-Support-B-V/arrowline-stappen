-- Uitzondering voor één deelnemer (blessure): mag een andere activiteit doorgeven, die de app omrekent naar stappen.
-- De beheerder keurt het goed zoals elke inzending.
alter table registrations add column if not exists alt_activity boolean not null default false;
alter table participants add column if not exists alt_activity boolean not null default false;

-- claim_registration neemt de uitzondering over van de aanmelding
create or replace function claim_registration() returns participants
language plpgsql security definer set search_path = public as $$
declare me participants; em text; rg registrations; c challenge;
begin
  if auth.uid() is null then raise exception 'Niet ingelogd'; end if;
  select * into c from challenge;
  select lower(email) into em from auth.users where id = auth.uid();
  select * into rg from registrations where email = em;
  select * into me from participants where auth_user_id = auth.uid();
  if me.id is not null and rg.id is not null and me.alt_activity is distinct from rg.alt_activity then
    update participants set alt_activity = rg.alt_activity where id = me.id returning * into me;
  end if;
  if me.id is not null and today_nl() >= c.start_date then return me; end if;
  if rg.id is null then
    if me.id is not null then return me; end if;
    raise exception 'Niet aangemeld: meld je eerst aan via het aanmeldformulier';
  end if;
  if me.id is null then
    update participants set auth_user_id = auth.uid(), alt_activity = rg.alt_activity where registration_id = rg.id and auth_user_id is null returning * into me;
    if me.id is not null then return me; end if;
  end if;
  if rg.team_id is null then raise exception 'Nog niet ingedeeld: de organisatie deelt de teams binnenkort in'; end if;
  if me.id is null and today_nl() > c.start_date + 2 then raise exception 'Inschrijven is gesloten: de challenge is gestart'; end if;
  insert into participants (auth_user_id, name, team_id, source, registration_id, alt_activity) values (auth.uid(), rg.name, rg.team_id, 'screenshot', rg.id, rg.alt_activity)
  on conflict (auth_user_id) do update set name = excluded.name, team_id = excluded.team_id, registration_id = excluded.registration_id, alt_activity = excluded.alt_activity
  returning * into me;
  return me;
end $$;
revoke execute on function claim_registration() from public, anon;
grant execute on function claim_registration() to authenticated, service_role;

update registrations set alt_activity = true where email = 'rik.balder@ctsgroup.nl';
