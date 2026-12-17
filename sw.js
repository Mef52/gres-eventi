/* Service worker: rende la pagina apribile anche senza rete.
   - pagina, configurazione e programma (events.json): prima la rete, se manca si usa la copia salvata;
   - icone e librerie Firebase (indirizzo con versione fissa): prima la copia salvata;
   - caratteri di Google Fonts: copia salvata, aggiornata in sottofondo.
   Il database (Firestore) e l'accesso non passano di qui: hanno una loro cache offline.
   Quando cambi questo file, aumenta VERSIONE. */
const VERSIONE = "v4";
const CACHE = "gres-" + VERSIONE;
const FB = "https://www.gstatic.com/firebasejs/10.14.1/";
const TABLER = "https://cdn.jsdelivr.net/npm/@tabler/core@1.6.1/";
const BASE = [
  "./", "index.html", "manifest.webmanifest", "firebase-config.js", "events.json",
  "icone/icona-192.png", "icone/icona-512.png", "icone/icona-maskable-192.png", "icone/icona-maskable-512.png",
  "icone/apple-touch-icon.png", "icone/favicon-48.png",
  FB + "firebase-app-compat.js", FB + "firebase-auth-compat.js", FB + "firebase-firestore-compat.js",
  TABLER + "dist/css/tabler.min.css"
];
/* pagine con una propria copia offline (oltre alla principale) */
const PAGINE = ["classica/", "anteprima/"];

self.addEventListener("install", e => {
  e.waitUntil((async () => {
    const c = await caches.open(CACHE);
    /* un file mancante (es. events.json prima del punto 3) non blocca l'installazione */
    await Promise.all(BASE.map(u => c.add(new Request(u, { cache: "reload" })).catch(() => {})));
    await self.skipWaiting();
  })());
});

self.addEventListener("activate", e => {
  e.waitUntil((async () => {
    for (const k of await caches.keys()) if (k.startsWith("gres-") && k !== CACHE) await caches.delete(k);
    await self.clients.claim();
  })());
});

async function primaRete(req, chiave) {
  const c = await caches.open(CACHE);
  try {
    const r = await fetch(req, { cache: "no-cache" });
    if (r.ok) c.put(chiave || req, r.clone());
    return r;
  } catch (err) {
    const hit = await c.match(chiave || req, { ignoreSearch: true });
    if (hit) return hit;
    throw err;
  }
}
async function primaCache(req) {
  const c = await caches.open(CACHE);
  const hit = await c.match(req);
  if (hit) return hit;
  const r = await fetch(req);
  if (r.ok || r.type === "opaque") c.put(req, r.clone());
  return r;
}
async function cacheAggiorna(req) {
  const c = await caches.open(CACHE);
  const hit = await c.match(req);
  const rete = fetch(req).then(r => { if (r.ok || r.type === "opaque") c.put(req, r.clone()); return r; }).catch(() => null);
  return hit || (await rete) || Response.error();
}

self.addEventListener("fetch", e => {
  const req = e.request;
  if (req.method !== "GET") return;
  const url = new URL(req.url);

  if (url.origin === self.location.origin) {
    /* apertura di una pagina (anche dal link di accesso con parametri): ogni pagina ha la sua copia offline */
    if (req.mode === "navigate") {
      const base = new URL(self.registration.scope).pathname;
      const rel = url.pathname.startsWith(base) ? url.pathname.slice(base.length) : null;
      if (rel === "" || rel === "index.html") { e.respondWith(primaRete(req, new URL("index.html", self.registration.scope).href)); return; }
      const p = PAGINE.find(d => rel === d || rel === d + "index.html");
      if (p) { e.respondWith(primaRete(req, new URL(p + "index.html", self.registration.scope).href)); return; }
      return; /* altre pagine (es. strumenti/): sempre in rete */
    }
    if (/\/(index\.html|firebase-config\.js|events\.json|manifest\.webmanifest)$/.test(url.pathname)) { e.respondWith(primaRete(req)); return; }
    if (url.pathname.includes("/icone/")) { e.respondWith(primaCache(req)); return; }
    return; /* il resto (es. strumenti/) va sempre in rete */
  }
  if (url.href.startsWith(FB) || url.href.startsWith(TABLER)) { e.respondWith(primaCache(req)); return; }
  if (url.hostname === "fonts.googleapis.com" || url.hostname === "fonts.gstatic.com") { e.respondWith(cacheAggiorna(req)); return; }
});
