/* Service worker van de Stappenchallenge-app.
   - Pagina's: eerst het netwerk (nieuwe versie direct zichtbaar), offline de laatst bewaarde versie van díe pagina.
   - Vaste bestanden: eerst uit de cache. API-verkeer en uploads (andere domeinen) worden nooit aangeraakt.
   - Delen naar de app (Android): Samsung Health / Google Fit → "Delen" → Stappenchallenge.
     De gedeelde screenshot wordt hier tijdelijk bewaard en de app opent op "Stappen doorgeven". */
const CACHE = 'arrowline-stappen-20261231-nieuwjaar';
const SHARE = 'arrowline-share';
const SHELL = ['./app.html', './config.js', './i18n-en.js', './manifest.webmanifest', './vendor/d3.min.js', './vendor/supabase.js', './data/route-legs.json', './data/route-table.json', './favicon.ico', './icons/favicon.svg', './icons/icon-192.png', './icons/icon-512.png', './icons/apple-touch-icon.png'];
self.addEventListener('install', e => { e.waitUntil(caches.open(CACHE).then(c => c.addAll(SHELL)).then(() => self.skipWaiting())); });
self.addEventListener('activate', e => { e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== CACHE && k !== SHARE).map(k => caches.delete(k)))).then(() => self.clients.claim())); });
self.addEventListener('fetch', e => {
  const url = new URL(e.request.url);
  if (e.request.method === 'POST' && url.origin === location.origin && url.pathname.endsWith('/share-target')) {   // gedeelde screenshot
    e.respondWith((async () => {
      try {
        const form = await e.request.formData(), file = form.getAll('shot').find(f => f && typeof f === 'object' && /^image\//.test(f.type));
        if (file) { const c = await caches.open(SHARE); await c.put('./shared-shot', new Response(file, { headers: { 'Content-Type': file.type, 'X-File-Name': encodeURIComponent(file.name || 'screenshot.png'), 'X-Shared-At': String(Date.now()) } })); }
      } catch (err) { /* niets bewaard: de app opent gewoon */ }
      return Response.redirect('./app.html#stappen', 303);
    })());
    return;
  }
  if (e.request.method !== 'GET' || url.origin !== location.origin) return;                 // API-verkeer en uploads niet aanraken
  if (e.request.mode === 'navigate' || url.pathname.endsWith('.html') || url.pathname.endsWith('/') || url.pathname.endsWith('/config.js')) {
    e.respondWith(fetch(e.request).then(res => { if (res.ok) { const copy = res.clone(); caches.open(CACHE).then(c => c.put(e.request, copy)); } return res; })
      .catch(() => caches.match(e.request, { ignoreSearch: true }).then(hit => hit || caches.match('./app.html'))));
    return;
  }
  e.respondWith(caches.match(e.request).then(hit => hit || fetch(e.request).then(res => { if (res.ok) { const copy = res.clone(); caches.open(CACHE).then(c => c.put(e.request, copy)); } return res; })));
});
