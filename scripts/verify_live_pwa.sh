#!/bin/bash
# Live PWA verification: icons, manifest, service worker on the real site
set -u
OUT=/home/z/my-project/download/screenshots
mkdir -p "$OUT"
AB="agent-browser"
URL="https://shoaibarshad80.github.io/Ludo-browser/"

echo "== live HTTP status =="
for f in favicon.ico favicon-32.png icon-192.png icon-maskable-192.png icon-maskable-512.png apple-touch-icon.png manifest.webmanifest sw.js; do
  printf '%-24s %s\n' "$f" "$(curl -s -o /dev/null -w '%{http_code} %{size_download}B' "$URL$f")"
done

$AB close >/dev/null 2>&1 || true
$AB set viewport 390 844
$AB open "$URL" >/dev/null
$AB wait --load networkidle
sleep 5

echo "== head icon links (live) =="
$AB eval "JSON.stringify([...document.querySelectorAll('link[rel*=icon],link[rel=manifest]')].map(l=>l.rel+': '+l.getAttribute('href')))" 2>/dev/null | tail -1

echo "== SW on live origin =="
$AB eval "(async()=>{const r=await navigator.serviceWorker.getRegistration();return r?('reg ok scope='+r.scope+' active='+(r.active?r.active.state:'-')):'NO REG'})()" 2>/dev/null | tail -1
$AB eval "(async()=>{const c=await caches.open('ludo-royale-v1');return 'precached='+(await c.keys()).length+' entries'})()" 2>/dev/null | tail -1

echo "== reload, SW controlled =="
$AB open "$URL" >/dev/null
$AB wait --load networkidle
sleep 2
$AB eval "navigator.serviceWorker.controller?('controlled by '+navigator.serviceWorker.controller.scriptURL):'NOT CONTROLLED'" 2>/dev/null | tail -1
echo "== console errors =="
$AB errors 2>/dev/null | head -5
$AB screenshot "$OUT/nov30_pwa_live_390.png" >/dev/null && echo "screenshot saved"
echo DONE
