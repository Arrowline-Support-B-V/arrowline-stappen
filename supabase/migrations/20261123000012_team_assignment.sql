-- De organisatie deelt de teams in; bij het inloggen wordt het account gekoppeld aan de aanmelding.

-- 1) Indelen: verdeelt aanmeldingen zonder team over de teams, zo gelijk mogelijk (willekeurige volgorde,
--    steeds naar het kleinste team). p_opnieuw = true verdeelt iedereen opnieuw. Alleen vóór de start.
--    Niet aanroepbaar vanuit de app: uitvoeren in de SQL Editor.
--      select * from assign_teams();       -- alleen nieuwe aanmeldingen
--      select * from assign_teams(true);   -- iedereen opnieuw
create function assign_teams(p_opnieuw boolean default false) returns table (team_id int, team text, leden int)
language plpgsql security definer set search_path = public as $$
#variable_conflict use_column
declare r record; t int;
begin
  if today_nl() >= (select start_date from challenge) then raise exception 'De challenge is gestart: de indeling staat vast'; end if;
  if not exists (select 1 from teams) then raise exception 'Maak eerst de teams aan (tabel teams)'; end if;
  if p_opnieuw then update registrations set team_id = null, updated_at = now(); end if;
  for r in select id from registrations where team_id is null order by random() loop
    select tm.id into t from teams tm left join registrations x on x.team_id = tm.id
      group by tm.id order by count(x.id), tm.id limit 1;
    update registrations set team_id = t, updated_at = now() where id = r.id;
  end loop;
  update participants p set team_id = rg.team_id
    from registrations rg join auth.users u on lower(u.email) = rg.email
    where p.auth_user_id = u.id and rg.team_id is not null and p.team_id is distinct from rg.team_id;
  return query select tm.id, tm.name, (select count(*)::int from registrations x where x.team_id = tm.id) from teams tm order by tm.id;
end $$;
revoke all on function assign_teams(boolean) from public, anon, authenticated;

-- 2) Koppelen bij inloggen: maakt de deelnemer aan (of werkt hem bij) op basis van de aanmelding met hetzelfde e-mailadres.
--    Vóór de start volgt de deelnemer de indeling; na de start staat het team vast.
create function claim_registration() returns participants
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
  if rg.team_id is null then raise exception 'Nog niet ingedeeld: de organisatie deelt de teams binnenkort in'; end if;
  insert into participants (auth_user_id, name, team_id, source) values (auth.uid(), rg.name, rg.team_id, 'screenshot')
  on conflict (auth_user_id) do update set name = excluded.name, team_id = excluded.team_id
  returning * into me;
  return me;
end $$;
revoke all on function claim_registration() from public, anon;
grant execute on function claim_registration() to authenticated;
