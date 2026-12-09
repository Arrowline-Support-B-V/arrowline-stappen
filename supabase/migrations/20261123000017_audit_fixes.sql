-- Fixes uit de QA-audit (december 2026)
--   D1  aanmelden kan geen bestaande aanmelding meer overschrijven en verraadt niet of iemand al bestaat; limiet per IP
--   D2  alleen wie echt inlogt telt mee; de organisatie kan inactieve deelnemers uit de telling halen
--   D3  opslag: max 12 MB, alleen PNG/JPG/WEBP
--   D4  submit_steps controleert dat de screenshot echt in de opslag staat
--   D5  dubbele screenshots (zelfde bestand) worden herkend; beheerder ziet waarschuwingen
--   S2  niet-ingelogde bezoekers kunnen alleen nog register() aanroepen
--   +   beheer: terugdraaien (ook afgekeurd), recent beoordeeld, deelnemersoverzicht

-- ───────── D1 · veilig aanmelden ─────────
alter table registrations add column if not exists created_ip text;
create index if not exists registrations_ip_idx on registrations (created_ip, created_at);

create or replace function register(p_name text, p_email text, p_consent boolean) returns text
language plpgsql security definer set search_path = public as $$
declare nm text := regexp_replace(trim(coalesce(p_name, '')), '\s+', ' ', 'g');
        em text := lower(trim(coalesce(p_email, '')));
        hdr json := nullif(current_setting('request.headers', true), '')::json;
        ip text := coalesce(nullif(trim(split_part(hdr->>'x-forwarded-for', ',', 1)), ''), hdr->>'x-real-ip', '?');
begin
  if today_nl() >= (select start_date from challenge) then raise exception 'Aanmelden is gesloten: de challenge is gestart'; end if;
  if length(nm) < 2 or length(nm) > 60 or nm ~ '[<>{}\\]' then raise exception 'Vul je naam in (2 tot 60 tekens)'; end if;
  if em !~* '^[^@[:space:]]+@[^@[:space:]]+\.[a-z]{2,}$' or length(em) > 120 then raise exception 'Vul een geldig e-mailadres in'; end if;
  if coalesce(p_consent, false) is not true then raise exception 'Geef toestemming voor het gebruik van je gegevens'; end if;
  if (select count(*) from registrations where created_ip = ip and created_at > now() - interval '1 hour') >= 10 then
    raise exception 'Te veel aanmeldingen vanaf dit adres. Probeer het over een uur opnieuw.';
  end if;
  insert into registrations (name, email, consent_at, created_ip) values (nm, em, now(), ip)
  on conflict (email) do nothing;                    -- een bestaande aanmelding wordt NOOIT overschreven
  return 'aangemeld';                                -- altijd hetzelfde antwoord: verraadt niet of iemand al bestaat
end $$;

-- ───────── D2 · alleen echte deelnemers tellen ─────────
alter table participants add column if not exists active boolean not null default true;

-- Telt mee = in een team, gekoppeld aan een account (heeft ingelogd) en niet door de organisatie uit de telling gehaald
create or replace function person_days(as_of date default today_nl())
returns table (participant_id uuid, team_id int, day date, steps int, status text, points int, qualifies boolean)
language sql stable as $$
  with c as (select * from challenge),
       d as (select g::date as day from c, generate_series(c.start_date, least(as_of - 1, c.start_date + c.days - 1), interval '1 day') g)
  select p.id, p.team_id, d.day,
         coalesce(s.steps, 0),
         coalesce(s.status, 'none'),
         case when s.status = 'ok' then points_for(s.steps) else 0 end,
         coalesce(s.status = 'ok' and s.steps >= (select min_steps from c), false)
  from participants p
  cross join d
  left join daily_steps s on s.participant_id = p.id and s.day = d.day
  where p.team_id is not null and p.active and p.auth_user_id is not null
$$;

create or replace function public_team_day_status(p_day date) returns table (team_id int, members int, qualified int, pending int, missing int)
language sql security definer stable set search_path = public as $$
  select p.team_id, count(*)::int,
         count(*) filter (where s.status = 'ok' and s.steps >= (select min_steps from challenge))::int,
         count(*) filter (where s.status = 'pending')::int,
         count(*) filter (where s.status is null)::int
  from participants p left join daily_steps s on s.participant_id = p.id and s.day = p_day
  where p.team_id is not null and p.active and p.auth_user_id is not null group by p.team_id
$$;

create or replace function public_team_progress() returns table (team_id int, name text, charity text, members int, avg_steps numeric)
language sql security definer stable set search_path = public as $$
  with p as (select * from participants where team_id is not null and active and auth_user_id is not null)
  select t.id, t.name, t.charity, count(distinct p.id)::int,
         coalesce(sum(s.steps) filter (where s.status = 'ok'), 0)::numeric / greatest(count(distinct p.id), 1)
  from teams t left join p on p.team_id = t.id left join daily_steps s on s.participant_id = p.id
  group by t.id order by t.id
$$;

-- Nieuwe deelnemers worden pas bij het eerste inloggen aangemaakt, en kunnen dat tot en met dag 3
-- (met 3 dagen terug aanvullen kunnen ze dag 1 en 2 dan nog doorgeven).
create or replace function claim_registration() returns participants
language plpgsql security definer set search_path = public as $$
declare me participants; em text; rg registrations; c challenge;
begin
  if auth.uid() is null then raise exception 'Niet ingelogd'; end if;
  select * into c from challenge;
  select * into me from participants where auth_user_id = auth.uid();
  if me.id is not null and today_nl() >= c.start_date then return me; end if;
  select lower(email) into em from auth.users where id = auth.uid();
  select * into rg from registrations where email = em;
  if rg.id is null then
    if me.id is not null then return me; end if;
    raise exception 'Niet aangemeld: meld je eerst aan via het aanmeldformulier';
  end if;
  if me.id is null then                                              -- eerder aangemaakte deelnemer zonder account: koppelen
    update participants set auth_user_id = auth.uid() where registration_id = rg.id and auth_user_id is null returning * into me;
    if me.id is not null then return me; end if;
  end if;
  if rg.team_id is null then raise exception 'Nog niet ingedeeld: de organisatie deelt de teams binnenkort in'; end if;
  if me.id is null and today_nl() > c.start_date + 2 then raise exception 'Inschrijven is gesloten: de challenge is gestart'; end if;
  insert into participants (auth_user_id, name, team_id, source, registration_id) values (auth.uid(), rg.name, rg.team_id, 'screenshot', rg.id)
  on conflict (auth_user_id) do update set name = excluded.name, team_id = excluded.team_id, registration_id = excluded.registration_id
  returning * into me;
  return me;
end $$;

drop function if exists create_participants();                     -- maakte no-shows aan die het teamgemiddelde drukten

-- Beheer: overzicht van deelnemers met hoeveel afgeronde dagen ze niets hebben doorgegeven
create or replace function admin_participants() returns table (participant_id uuid, name text, team_id int, active boolean, linked boolean, submitted int, missing int, last_day date)
language plpgsql security definer stable set search_path = public as $$
declare c challenge; last_done date;
begin
  if not is_admin() then raise exception 'Alleen voor beheerders'; end if;
  select * into c from challenge;
  last_done := least(today_nl() - 1, c.start_date + c.days - 1);
  return query
    select p.id, p.name, p.team_id, p.active, p.auth_user_id is not null,
           count(s.day)::int,
           greatest((last_done - c.start_date + 1) - count(s.day) filter (where s.day <= last_done), 0)::int,
           max(s.day)
    from participants p left join daily_steps s on s.participant_id = p.id
    where p.team_id is not null
    group by p.id order by p.team_id, p.name;
end $$;

create or replace function admin_set_active(p_participant uuid, p_active boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'Alleen voor beheerders'; end if;
  update participants set active = coalesce(p_active, true) where id = p_participant;
  if not found then raise exception 'Deelnemer niet gevonden'; end if;
end $$;

-- ───────── D3 · opslag beperken ─────────
update storage.buckets set file_size_limit = 12 * 1024 * 1024,
  allowed_mime_types = array['image/png', 'image/jpeg', 'image/webp']
where id = 'screenshots';

-- Eigen screenshot weer verwijderen (opruimen na een mislukte inzending), alleen zolang hij niet in gebruik is
drop policy if exists "eigen losse screenshots verwijderen" on storage.objects;
create policy "eigen losse screenshots verwijderen" on storage.objects for delete to authenticated
  using (bucket_id = 'screenshots'
         and (storage.foldername(name))[1] in (select id::text from participants where auth_user_id = auth.uid())
         and not exists (select 1 from public.daily_steps s where s.screenshot_path = storage.objects.name));

-- ───────── D4 + D5 · inzending controleren ─────────
alter table daily_steps add column if not exists screenshot_hash text;
create index if not exists daily_steps_hash_idx on daily_steps (screenshot_hash) where screenshot_hash is not null;

drop function if exists submit_steps(date, int, text, text);
create function submit_steps(p_day date, p_steps int, p_path text, p_note text default null, p_hash text default null) returns text
language plpgsql security definer set search_path = public as $$
declare me participants; c challenge; cur daily_steps; today date := today_nl(); h text := lower(nullif(trim(p_hash), '')); dup date;
begin
  select * into me from participants where auth_user_id = auth.uid();
  if me.id is null then raise exception 'Niet ingelogd of geen deelnemer'; end if;
  select * into c from challenge;
  if p_day < c.start_date or p_day > c.start_date + c.days - 1 then raise exception 'Deze dag hoort niet bij de challenge'; end if;
  if p_day > today then raise exception 'Je kunt geen stappen doorgeven voor een dag in de toekomst'; end if;
  if p_day < today - c.backfill_days then raise exception 'Te laat: je kunt maximaal % dagen terug stappen doorgeven', c.backfill_days; end if;
  if p_steps is null or p_steps < 0 or p_steps > 200000 then raise exception 'Ongeldig aantal stappen'; end if;
  if p_path is null or p_path not like me.id::text || '/%' then raise exception 'Upload eerst een screenshot'; end if;
  if not exists (select 1 from storage.objects o where o.bucket_id = 'screenshots' and o.name = p_path) then
    raise exception 'De screenshot is niet goed geüpload. Probeer het opnieuw.';
  end if;
  if h is not null and h !~ '^[0-9a-f]{64}$' then h := null; end if;
  if h is not null then
    select s.day into dup from daily_steps s where s.participant_id = me.id and s.screenshot_hash = h and s.day <> p_day and s.status <> 'rejected' limit 1;
    if dup is not null then raise exception 'Deze screenshot heb je al doorgegeven voor %. Kies de screenshot van de juiste dag.', to_char(dup, 'DD-MM'); end if;
  end if;
  select * into cur from daily_steps where participant_id = me.id and day = p_day;
  if cur.status = 'ok' then raise exception 'Deze dag is al goedgekeurd'; end if;
  insert into daily_steps (participant_id, day, steps, source_kind, status, reason, screenshot_path, screenshot_hash)
  values (me.id, p_day, p_steps, 'screenshot', 'pending', left(nullif(trim(p_note), ''), 300), p_path, h)
  on conflict (participant_id, day) do update set steps = excluded.steps, status = 'pending', reason = excluded.reason,
    screenshot_path = excluded.screenshot_path, screenshot_hash = excluded.screenshot_hash, reviewed_by = null, synced_at = now();
  return 'pending';
end $$;

-- Wachtrij met waarschuwingen: zelfde screenshot bij een ander (of andere dag), of exact hetzelfde aantal als een andere dag
drop function if exists admin_queue();
create function admin_queue() returns table (participant_id uuid, name text, team_id int, day date, steps int, source_kind text, reason text, screenshot_path text, fraud_rejections int, warning text)
language plpgsql security definer stable set search_path = public as $$
begin
  if not is_admin() then raise exception 'Alleen voor beheerders'; end if;
  return query select s.participant_id, p.name, p.team_id, s.day, s.steps, s.source_kind, s.reason, s.screenshot_path,
      (select count(*)::int from review_log l where l.participant_id = s.participant_id and l.action = 'reject' and l.reason ilike 'Bewerkt%'),
      nullif(concat_ws(' · ',
        (select 'Zelfde screenshot als ' || case when o.participant_id = s.participant_id then 'eigen inzending' else op.name end || ' van ' || to_char(o.day, 'DD-MM')
           from daily_steps o join participants op on op.id = o.participant_id
          where s.screenshot_hash is not null and o.screenshot_hash = s.screenshot_hash and (o.participant_id, o.day) <> (s.participant_id, s.day) limit 1),
        (select 'Exact hetzelfde aantal als ' || to_char(o.day, 'DD-MM')
           from daily_steps o where o.participant_id = s.participant_id and o.day <> s.day and o.steps = s.steps and o.status <> 'rejected' and s.steps > 0 limit 1)
      ), '')
    from daily_steps s join participants p on p.id = s.participant_id where s.status = 'pending' order by s.day desc, p.name;
end $$;

-- Terugdraaien: zowel een goedkeuring als een afkeuring gaat terug naar de wachtrij
create or replace function admin_revert(p_participant uuid, p_day date) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'Alleen voor beheerders'; end if;
  update daily_steps set status = 'pending', reason = 'Teruggedraaid door een beheerder', reviewed_by = null, synced_at = now()
  where participant_id = p_participant and day = p_day and status in ('ok', 'rejected');
  if not found then raise exception 'Niets om terug te draaien'; end if;
  insert into review_log (admin_id, participant_id, day, action) values (auth.uid(), p_participant, p_day, 'revert');
end $$;

-- Recent beoordeeld (laatste beslissing per deelnemer en dag), voor de terugdraaiknop
create or replace function admin_recent(p_limit int default 20) returns table (participant_id uuid, name text, day date, action text, steps int, reason text, at timestamptz, status text)
language plpgsql security definer stable set search_path = public as $$
begin
  if not is_admin() then raise exception 'Alleen voor beheerders'; end if;
  return query
    select x.participant_id, p.name, x.day, x.action, x.steps, x.reason, x.at, s.status
    from (select distinct on (l.participant_id, l.day) l.* from review_log l order by l.participant_id, l.day, l.at desc) x
    join participants p on p.id = x.participant_id
    left join daily_steps s on s.participant_id = x.participant_id and s.day = x.day
    where x.action in ('approve', 'reject')
    order by x.at desc limit least(greatest(coalesce(p_limit, 20), 1), 100);
end $$;

-- ───────── S2 · rechten op functies ─────────
-- Bewaar wat ingelogde gebruikers nu mogen, en sluit alles af voor PUBLIC en anon.
do $$
declare f record;
begin
  for f in select p.oid::regprocedure as sig, p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' loop
    if has_function_privilege('authenticated', f.sig, 'execute') then execute format('grant execute on function %s to authenticated', f.sig); end if;
    execute format('revoke execute on function %s from public, anon', f.sig);
    execute format('grant execute on function %s to service_role', f.sig);
  end loop;
end $$;
grant execute on function register(text, text, boolean) to anon, authenticated;
grant execute on function hook_only_registered(jsonb) to supabase_auth_admin;
revoke execute on function hook_only_registered(jsonb) from authenticated;
grant execute on function submit_steps(date, int, text, text, text), admin_queue(), admin_revert(uuid, date), admin_recent(int),
  admin_participants(), admin_set_active(uuid, boolean), claim_registration() to authenticated;
-- Nieuwe functies zijn voortaan niet meer standaard aanroepbaar voor iedereen
alter default privileges in schema public revoke execute on functions from public, anon;
