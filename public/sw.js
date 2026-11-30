/* Ludo Royale service worker — saves the shell, icons and static assets on
   the device so repeat visits load instantly and the game still opens offline.
   Strategy:
   - _next/static + images/fonts/ico: cache-first (build files are immutable;
     gh-pages deploys are additive so old chunks never disappear)
   - navigations: network-first, fall back to the cached shell when offline
   - everything else: network, cached as a fallback for next time            */
const BP = '/Ludo-browser';
const CACHE = 'ludo-royale-v1';

const PRECACHE = [
  `${BP}/`,
  `${BP}/manifest.webmanifest`,
  `${BP}/favicon.ico`,
  `${BP}/icon-192.png`,
  `${BP}/icon-512.png`,
  `${BP}/icon-maskable-192.png`,
  `${BP}/icon-maskable-512.png`,
  `${BP}/apple-touch-icon.png`,
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE).then((cache) =>
      Promise.allSettled(PRECACHE.map((url) => cache.add(url)))
    ).then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

const STATIC_RE = /\/_next\/static\/|\/_next\/image\/|\.(png|webp|jpe?g|gif|svg|ico|woff2?|ttf|mp3|wav|ogg)$/i;

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;

  const url = new URL(req.url);
  if (url.origin !== self.location.origin) return;
  if (!url.pathname.startsWith(BP)) return;
  if (req.headers.has('range')) return;

  // immutable build assets + art: cache-first
  if (STATIC_RE.test(url.pathname)) {
    event.respondWith(
      caches.match(req).then((hit) => {
        if (hit) return hit;
        return fetch(req).then((res) => {
          if (res && res.status === 200 && res.type === 'basic') {
            const copy = res.clone();
            caches.open(CACHE).then((cache) => cache.put(req, copy));
          }
          return res;
        });
      })
    );
    return;
  }

  // navigations: try network first so deploys land immediately,
  // fall back to cached page / cached shell when offline
  if (req.mode === 'navigate') {
    event.respondWith(
      fetch(req)
        .then((res) => {
          if (res && res.status === 200 && res.type === 'basic') {
            const copy = res.clone();
            caches.open(CACHE).then((cache) => cache.put(req, copy));
          }
          return res;
        })
        .catch(() =>
          caches.match(req).then((hit) => hit || caches.match(`${BP}/`))
        )
    );
    return;
  }

  // other same-origin GETs: network, save for offline fallback
  event.respondWith(
    fetch(req)
      .then((res) => {
        if (res && res.status === 200 && res.type === 'basic') {
          const copy = res.clone();
          caches.open(CACHE).then((cache) => cache.put(req, copy));
        }
        return res;
      })
      .catch(() => caches.match(req))
  );
});
