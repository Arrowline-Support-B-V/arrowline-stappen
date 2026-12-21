// Schrijft public/config.js tijdens de Vercel-deploy, uit de Environment Variables van die omgeving.
// Production (main) → echte Supabase; Preview (bijv. branch "staging") → test-Supabase.
// Zonder variabelen blijft de bestaande public/config.js staan (handig lokaal).
import fs from 'node:fs';
const env = process.env, url = env.ARROWLINE_SUPABASE_URL, key = env.ARROWLINE_SUPABASE_ANON_KEY;
const where = env.VERCEL_ENV ? `${env.VERCEL_ENV}${env.VERCEL_GIT_COMMIT_REF ? ' · branch ' + env.VERCEL_GIT_COMMIT_REF : ''}` : 'lokaal';
// De ontwikkelpagina (demo zonder inloggen) hoort nooit in productie
if (env.VERCEL_ENV === 'production' && fs.existsSync('public/demo.html')) { fs.rmSync('public/demo.html'); console.log('[config] productie: public/demo.html verwijderd'); }
if (!url && !key) { console.log(`[config] Geen ARROWLINE_* variabelen (${where}): public/config.js blijft zoals hij is.`); process.exit(0); }
if (!url || !key) { console.error('[config] Vul zowel ARROWLINE_SUPABASE_URL als ARROWLINE_SUPABASE_ANON_KEY in.'); process.exit(1); }
try { const p = JSON.parse(Buffer.from(key.split('.')[1].replace(/-/g, '+').replace(/_/g, '/'), 'base64').toString());
  if (p.role === 'service_role') { console.error('[config] STOP: dit is de service_role key. Gebruik de anon public key. De deploy is afgebroken.'); process.exit(1); } } catch { /* nieuw sleutelformaat: geen JWT */ }
if (/^sb_secret_/.test(key)) { console.error('[config] STOP: dit is een geheime sleutel (sb_secret_…). Gebruik de publieke sleutel. De deploy is afgebroken.'); process.exit(1); }
const cfg = { supabaseUrl: url, supabaseAnonKey: key, mapboxToken: env.ARROWLINE_MAPBOX_TOKEN || '', registrationUrl: env.ARROWLINE_REGISTRATION_URL || './', environment: env.VERCEL_ENV === 'production' ? 'production' : 'test' };
// Testomgeving: inloggen zonder e-mail met gedeelde testaccounts. NOOIT in productie.
if (env.VERCEL_ENV !== 'production' && env.ARROWLINE_TEST_PASSWORD) {
  cfg.testPassword = env.ARROWLINE_TEST_PASSWORD;
  cfg.testUsers = (env.ARROWLINE_TEST_USERS || '').split(',').map(x => x.trim()).filter(Boolean).map(x => { const [email, name] = x.split('='); return { email, name: name || email }; })
    .filter(u => !/beheer|admin/i.test(u.name));   // beheerders nooit via een openbare testknop (zij loggen in met hun eigen wachtwoord)
}
fs.writeFileSync('public/config.js', `/* Automatisch gemaakt bij de deploy (${where}). Niet met de hand aanpassen op Vercel. */\nwindow.ARROWLINE_CONFIG = ${JSON.stringify(cfg, null, 2)};\n`);
console.log(`[config] public/config.js geschreven voor ${where} → ${url}`);
