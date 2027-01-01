-- Punten tellen direct na goedkeuring (ook vandaag); de teambonus pas als de dag voorbij is.
-- person_scores / public_person_scores krijgen een kolom steps (totaal goedgekeurde stappen).
-- public_person_scores en public_team_scores rekenen met as_of = morgen, zodat vandaag meetelt.
-- Zie de toegepaste migratie 'live_points_and_steps' in productie voor de volledige functies.
select 1;
