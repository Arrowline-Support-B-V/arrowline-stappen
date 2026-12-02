-- Dit project geeft tabellen niet automatisch vrij aan de Data API. Daarom expliciete rechten,
-- precies passend bij de bestaande RLS-regels (die bepalen welke RIJEN iemand ziet):
--   challenge, teams      → iedereen die is ingelogd ziet ze
--   participants          → alleen je eigen profiel
--   daily_steps           → alleen je eigen stappen
--   review_log            → alleen beheerders (is_admin)
-- Geen rechten voor anon: het aanmeldformulier werkt via de functies register() en registration_teams().
-- Geen directe rechten op registrations, admins en screenshot_reads: die lopen via beveiligde functies.
grant usage on schema public to anon, authenticated, service_role;
grant select on table challenge, teams, participants, daily_steps, review_log to authenticated;

-- De screenshot-controle (Edge Function) en het uitnodigingsscript werken met de service role.
-- Die omzeilt RLS en heeft alle rechten nodig; de sleutel staat alleen in Supabase en op je eigen computer.
grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;
