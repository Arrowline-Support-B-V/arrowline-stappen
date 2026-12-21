import { PGlite } from "@electric-sql/pglite"; import fs from "fs";
const db = new PGlite(); let fails = 0; const ck = (n, ok, x = "") => { console.log((ok ? "✓ " : "✗ ") + n, ok ? "" : x); if (!ok) fails++; };
await db.exec("create schema auth; create table auth.users(id uuid primary key, email text); create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('test.uid', true), '')::uuid $$; create role authenticated; create role anon; create role service_role bypassrls;");
for (const f of ["20261123000001_schema.sql","20261123000002_rls.sql","20261123000003_screenshot_review.sql","20261123000005_admin.sql","20261123000006_signup.sql"]) await db.exec(fs.readFileSync("supabase/migrations/" + f, "utf8"));
// Supabase geeft standaard rechten op tabellen/functies in public aan anon en authenticated: nabootsen
await db.exec("grant usage on schema public to anon, authenticated, service_role; grant all on all tables in schema public to anon, authenticated, service_role; grant all on all sequences in schema public to anon, authenticated, service_role;");
await db.exec("insert into teams(id,name,charity) values (1,'Team 1','A'); insert into participants(id,auth_user_id,name,team_id,source) values (gen_random_uuid(),'00000000-0000-0000-0000-000000000001','Sanne',1,'screenshot');");
const as = async (role, uid = "") => db.exec(`reset role; select set_config('test.uid','${uid}',false); set role ${role};`);
const err = async (sql) => { try { await db.query(sql); return null; } catch (e) { return e.message; } };
await as("anon"); ck("vóór de fix: anon kan screenshot_reads lezen (het lek)", (await err("select * from screenshot_reads")) === null);
await as("postgres"); await db.exec("reset role;"); await db.exec(fs.readFileSync("supabase/migrations/20261123000010_security_hardening.sql", "utf8"));
await as("anon"); ck("na de fix: anon kan screenshot_reads niet lezen", /permission denied/.test(await err("select * from screenshot_reads") || ""));
await as("authenticated", "00000000-0000-0000-0000-000000000001"); ck("na de fix: ingelogde kan screenshot_reads niet lezen", /permission denied/.test(await err("select * from screenshot_reads") || ""));
for (const f of ["team_scores(null)", "person_scores(null)", "person_days(null)", "team_days(null)", "review_stats(null)", "find_duplicate(null,null,null,null,null)"]) ck(`na de fix: ${f.split("(")[0]} dicht voor de app`, /permission denied/.test(await err(`select * from ${f}`) || ""));
ck("na de fix: zelf team kiezen dicht", /permission denied/.test(await err("select join_challenge('X',1)") || ""));
for (const f of ["public_team_scores()", "public_person_scores()", "public_team_day_status(null)", "my_warnings()"]) { const e = await err(`select * from ${f}`); ck(`na de fix: ${f.split("(")[0]} werkt nog voor ingelogden`, e === null, e); }
await as("service_role"); { const e = await err("select count(*) from screenshot_reads"); ck("na de fix: screenshot-controle (service role) kan de tabel nog lezen", e === null, e);
  const e2 = await err("insert into screenshot_reads(participant_id, day, sha256, model_read, auth_signals, verdict, steps) select id, current_date, 'abc', '{}'::jsonb, '{}'::jsonb, 'approve', 12000 from participants limit 1"); ck("na de fix: screenshot-controle (service role) kan nog schrijven", e2 === null, e2); }
console.log(fails ? `${fails} FOUT` : "alle beveiligingstests geslaagd"); process.exit(fails ? 1 : 0);
