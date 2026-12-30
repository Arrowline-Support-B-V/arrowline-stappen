-- Tweede screenshot per dag (andere activiteit + gelopen stappen), alleen gebruikt bij de uitzondering alt_activity.
alter table daily_steps add column if not exists screenshot_path2 text;

drop function if exists submit_steps(date, int, text, text, text);
create function submit_steps(p_day date, p_steps int, p_path text, p_note text default null, p_hash text default null, p_path2 text default null) returns text
language plpgsql security definer set search_path = public as $$
declare me participants; c challenge; cur daily_steps; today date := today_nl(); h text := lower(nullif(trim(p_hash), '')); dup date; p2 text := nullif(trim(p_path2), '');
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
  if p2 is not null then
    if not me.alt_activity then p2 := null;
    elsif p2 not like me.id::text || '/%' or not exists (select 1 from storage.objects o where o.bucket_id = 'screenshots' and o.name = p2) then
      raise exception 'De tweede screenshot is niet goed geüpload. Probeer het opnieuw.';
    end if;
  end if;
  if h is not null and h !~ '^[0-9a-f]{64}$' then h := null; end if;
  if h is not null then
    select s.day into dup from daily_steps s where s.participant_id = me.id and s.screenshot_hash = h and s.day <> p_day and s.status <> 'rejected' limit 1;
    if dup is not null then raise exception 'Deze screenshot heb je al doorgegeven voor %. Kies de screenshot van de juiste dag.', to_char(dup, 'DD-MM'); end if;
  end if;
  select * into cur from daily_steps where participant_id = me.id and day = p_day;
  if cur.status = 'ok' then raise exception 'Deze dag is al goedgekeurd'; end if;
  insert into daily_steps (participant_id, day, steps, source_kind, status, reason, screenshot_path, screenshot_hash, screenshot_path2)
  values (me.id, p_day, p_steps, 'screenshot', 'pending', left(nullif(trim(p_note), ''), 300), p_path, h, p2)
  on conflict (participant_id, day) do update set steps = excluded.steps, status = 'pending', reason = excluded.reason,
    screenshot_path = excluded.screenshot_path, screenshot_hash = excluded.screenshot_hash, screenshot_path2 = excluded.screenshot_path2, reviewed_by = null, synced_at = now();
  return 'pending';
end $$;

drop function if exists admin_queue();
create function admin_queue() returns table (participant_id uuid, name text, team_id int, day date, steps int, source_kind text, reason text, screenshot_path text, fraud_rejections int, warning text, screenshot_path2 text)
language plpgsql security definer stable set search_path = public as $$
begin
  if not is_admin() then raise exception 'Alleen voor beheerders'; end if;
  return query select s.participant_id, p.name, p.team_id, s.day, s.steps, s.source_kind, s.reason, s.screenshot_path,
      (select count(*)::int from daily_steps r where r.participant_id = s.participant_id and r.status = 'rejected' and r.reason ilike 'Bewerkt%'),
      nullif(concat_ws(' · ',
        (select 'Zelfde screenshot als ' || case when o.participant_id = s.participant_id then 'eigen inzending' else op.name end || ' van ' || to_char(o.day, 'DD-MM')
           from daily_steps o join participants op on op.id = o.participant_id
          where s.screenshot_hash is not null and o.screenshot_hash = s.screenshot_hash and (o.participant_id, o.day) <> (s.participant_id, s.day) limit 1),
        (select 'Exact hetzelfde aantal als ' || to_char(o.day, 'DD-MM')
           from daily_steps o where o.participant_id = s.participant_id and o.day <> s.day and o.steps = s.steps and o.status <> 'rejected' and s.steps > 0 limit 1)
      ), ''),
      s.screenshot_path2
    from daily_steps s join participants p on p.id = s.participant_id where s.status = 'pending' order by s.day desc, p.name;
end $$;

drop policy if exists "eigen losse screenshots verwijderen" on storage.objects;
create policy "eigen losse screenshots verwijderen" on storage.objects for delete to authenticated
  using (bucket_id = 'screenshots'
         and (storage.foldername(name))[1] in (select id::text from participants where auth_user_id = auth.uid())
         and not exists (select 1 from public.daily_steps s where s.screenshot_path = storage.objects.name or s.screenshot_path2 = storage.objects.name));

revoke execute on function submit_steps(date, int, text, text, text, text), admin_queue() from public, anon;
grant execute on function submit_steps(date, int, text, text, text, text), admin_queue() to authenticated, service_role;
