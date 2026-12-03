-- Bij het doorgeven wordt een notitie bewaard met wat de app van de screenshot las (stappen en datum),
-- zodat de beheerder dat in de wachtrij ziet. Staat in daily_steps.reason zolang de inzending in behandeling is.
drop function submit_steps(date, int, text);
create function submit_steps(p_day date, p_steps int, p_path text, p_note text default null) returns text
language plpgsql security definer set search_path = public as $$
declare me participants; c challenge; cur daily_steps; today date := today_nl();
begin
  select * into me from participants where auth_user_id = auth.uid();
  if me.id is null then raise exception 'Niet ingelogd of geen deelnemer'; end if;
  select * into c from challenge;
  if p_day < c.start_date or p_day > c.start_date + c.days - 1 then raise exception 'Deze dag hoort niet bij de challenge'; end if;
  if p_day > today then raise exception 'Je kunt geen stappen doorgeven voor een dag in de toekomst'; end if;
  if p_day < today - c.backfill_days then raise exception 'Te laat: je kunt maximaal % dagen terug stappen doorgeven', c.backfill_days; end if;
  if p_steps is null or p_steps < 0 or p_steps > 200000 then raise exception 'Ongeldig aantal stappen'; end if;
  if p_path is null or p_path not like me.id::text || '/%' then raise exception 'Upload eerst een screenshot'; end if;
  select * into cur from daily_steps where participant_id = me.id and day = p_day;
  if cur.status = 'ok' then raise exception 'Deze dag is al goedgekeurd'; end if;
  insert into daily_steps (participant_id, day, steps, source_kind, status, reason, screenshot_path)
  values (me.id, p_day, p_steps, 'screenshot', 'pending', left(nullif(trim(p_note), ''), 300), p_path)
  on conflict (participant_id, day) do update set steps = excluded.steps, status = 'pending', reason = excluded.reason, screenshot_path = excluded.screenshot_path, reviewed_by = null, synced_at = now();
  return 'pending';
end $$;
revoke all on function submit_steps(date, int, text, text) from public, anon;
grant execute on function submit_steps(date, int, text, text) to authenticated;
