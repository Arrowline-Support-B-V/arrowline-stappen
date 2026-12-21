-- Teamscore = opgetelde punten van alle teamleden per dag (+ teambonus als iedereen 10.000+ haalt), niet meer het gemiddelde.
create or replace function team_days(as_of date default today_nl())
returns table (team_id int, day date, members int, avg_points numeric, all_in boolean, day_score numeric)
language sql stable set search_path = public as $$
  with pd as (select * from person_days(as_of))
  select team_id, day, count(*)::int,
         sum(points)::numeric / count(*),
         bool_and(qualifies),
         sum(points)::numeric + case when bool_and(qualifies) then (select team_bonus from challenge) else 0 end
  from pd group by team_id, day
$$;
