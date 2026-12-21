-- Waarschuwingen tellen alleen afkeuringen die nog gelden: teruggedraaid of later goedgekeurd telt niet meer mee.
-- Eén keer per dag, ook als dezelfde dag vaker is afgekeurd.
create or replace function my_warnings() returns table (day date, nth int, at timestamptz)
language sql security definer stable set search_path = public as $$
  select s.day, (row_number() over (order by s.day))::int,
         (select max(l.at) from review_log l where l.participant_id = s.participant_id and l.day = s.day and l.action = 'reject')
  from daily_steps s join participants p on p.id = s.participant_id
  where p.auth_user_id = auth.uid() and s.status = 'rejected' and s.reason ilike 'Bewerkt%'
  order by s.day
$$;
revoke execute on function my_warnings() from public, anon;
grant execute on function my_warnings() to authenticated, service_role;

-- In de wachtrij: aantal dagen dat iemand nu nog afgekeurd staat wegens bewerken
drop function if exists admin_queue();
create function admin_queue() returns table (participant_id uuid, name text, team_id int, day date, steps int, source_kind text, reason text, screenshot_path text, fraud_rejections int, warning text)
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
      ), '')
    from daily_steps s join participants p on p.id = s.participant_id where s.status = 'pending' order by s.day desc, p.name;
end $$;
revoke execute on function admin_queue() from public, anon;
grant execute on function admin_queue() to authenticated, service_role;
