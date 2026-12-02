-- Stappen doorgeven (zonder automatische controle): de deelnemer uploadt een screenshot en typt het aantal stappen over.
-- De inzending staat op 'pending' tot een beheerder hem goedkeurt (admin_approve) of afkeurt (admin_reject).
create function submit_steps(p_day date, p_steps int, p_path text) returns text
language plpgsql security definer set search_path = public as $$
declare me participants; c challenge; cur daily_steps; today date := today_nl();
begin
  select * into me from participants where auth_user_id = auth.uid();
  if me.id is null then raise exception 'Niet ingelogd of geen deelnemer'; end if;
  select * into c from challenge;
  if p_day < c.start_date or p_day > c.start_date + c.days - 1 then raise exception 'Deze dag hoort niet bij de challenge'; end if;
  if p_day > today then raise exception 'Je kunt geen stappen doorgeven voor een dag in de toekomst'; end if;
  if p_day < today - c.backfill_days then raise exception 'Te laat: je kunt maximaal % dagen terug stappen doorgeven', c.backfill_days; end if;
  if p_steps is null or p_steps < 0 or p_steps > 200000 then raise exception 'Vul een geldig aantal stappen in'; end if;
  if p_path is null or p_path not like me.id::text || '/%' then raise exception 'Upload eerst een screenshot'; end if;
  select * into cur from daily_steps where participant_id = me.id and day = p_day;
  if cur.status = 'ok' then raise exception 'Deze dag is al goedgekeurd'; end if;
  insert into daily_steps (participant_id, day, steps, source_kind, status, reason, screenshot_path)
  values (me.id, p_day, p_steps, 'screenshot', 'pending', null, p_path)
  on conflict (participant_id, day) do update set steps = excluded.steps, status = 'pending', reason = null, screenshot_path = excluded.screenshot_path, reviewed_by = null, synced_at = now();
  return 'pending';
end $$;
revoke all on function submit_steps(date, int, text) from public, anon;
grant execute on function submit_steps(date, int, text) to authenticated;

-- Voortgang per team: gemiddeld aantal goedgekeurde stappen per teamlid (bepaalt de positie op de route), alleen aantallen.
create function public_team_progress() returns table (team_id int, name text, charity text, members int, avg_steps numeric)
language sql security definer stable set search_path = public as $$
  select t.id, t.name, t.charity, count(distinct p.id)::int,
         coalesce(sum(s.steps) filter (where s.status = 'ok'), 0)::numeric / greatest(count(distinct p.id), 1)
  from teams t left join participants p on p.team_id = t.id left join daily_steps s on s.participant_id = p.id
  group by t.id order by t.id
$$;
revoke all on function public_team_progress() from public, anon;
grant execute on function public_team_progress() to authenticated;

-- Beheerders mogen alle screenshots bekijken (via een tijdelijke, ondertekende link vanuit de beheerpagina)
create policy "beheerders lezen screenshots" on storage.objects for select to authenticated
  using (bucket_id = 'screenshots' and public.is_admin());
