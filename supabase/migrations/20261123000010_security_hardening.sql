-- Beveiliging (gevonden bij controle van het live project):
-- 1) screenshot_reads had geen RLS. Alleen de screenshot-controle (service role) mag erbij.
alter table screenshot_reads enable row level security;
revoke all on table screenshot_reads from anon, authenticated;

-- 2) Interne rekenfuncties niet rechtstreeks aanroepbaar vanuit de app.
--    De app gebruikt de beveiligde varianten (public_team_scores, public_person_scores, public_team_day_status, my_warnings).
revoke execute on function find_duplicate(uuid, date, text, integer, text) from public, anon, authenticated;
revoke execute on function review_stats(date)  from public, anon, authenticated;
revoke execute on function person_days(date)   from public, anon, authenticated;
revoke execute on function team_days(date)     from public, anon, authenticated;
revoke execute on function team_scores(date)   from public, anon, authenticated;
revoke execute on function person_scores(date) from public, anon, authenticated;

-- 3) Zelf een team kiezen kan niet meer: de organisatie deelt in.
revoke execute on function join_challenge(text, integer) from public, anon, authenticated;
