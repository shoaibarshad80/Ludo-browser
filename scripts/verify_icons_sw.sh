#!/bin/bash
# Verify icons + manifest + service worker locally (serve project root so
# /Ludo-browser/ resolves through the Ludo-browser -> out symlink)
set -u
cd /home/z/my-project

python3 -m http.server 8899 --bind 127.0.0.1 >/tmp/http8899.log 2>&1 &
SRV=$!
sleep 1.2
cleanup() { kill $SRV 2>/dev/null; }
trap cleanup EXIT
AB="agent-browser"

echo "== icon/manifest HTTP status =="
for f in favicon.ico favicon-32.png icon-192.png icon-512.png icon-maskable-192.png icon-maskable-512.png apple-touch-icon.png manifest.webmanifest sw.js; do
  printf '%-26s %s\n' "$f" "$(curl -s -o /dev/null -w '%{http_code} %{size_download}B' http://127.0.0.1:8899/Ludo-browser/$f)"
done

$AB close >/dev/null 2>&1 || true
echo "== first load (SW installs ~1.2s after load) =="
$AB set viewport 390 844
$AB open http://127.0.0.1:8899/Ludo-browser/ || exit 1
$AB wait --load networkidle
sleep 4

echo "== SW registration state =="
$AB eval "(async()=>{const r=await navigator.serviceWorker.getRegistration();return r?('reg ok, scope='+r.scope+' installing='+(r.installing?r.installing.state:'-')+' active='+(r.active?r.active.state:'-')):'NO REGISTRATION'})()"
$AB eval "(async()=>{const k=await caches.keys();const c=await caches.open('ludo-royale-v1');return 'caches='+JSON.stringify(k)+' precached='+(await c.keys()).length+' entries'})()"

echo "== reload under SW control =="
$AB open http://127.0.0.1:8899/Ludo-browser/
$AB wait --load networkidle
sleep 2
$AB eval "navigator.serviceWorker.controller ? ('controlled, script='+navigator.serviceWorker.controller.scriptURL) : 'NOT CONTROLLED'"

echo "== console errors =="
$AB errors

echo "== manifest parsed? =="
$AB eval "(async()=>{const m=await fetch('/Ludo-browser/manifest.webmanifest').then(r=>r.json());return 'manifest ok: '+m.short_name+' / '+m.icons.length+' icons / display='+m.display})()"

$AB screenshot /tmp/render/icons_menu_390.png
echo DONE
