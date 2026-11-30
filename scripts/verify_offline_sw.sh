#!/bin/bash
# Offline proof: with the SW active, kill the server and reload — the app
# must still boot fully from the device cache.
set -u
cd /home/z/my-project

python3 -m http.server 8899 --bind 127.0.0.1 >/tmp/http8899.log 2>&1 &
SRV=$!
sleep 1.2
AB="agent-browser"
$AB close >/dev/null 2>&1 || true

$AB set viewport 390 844
$AB open http://127.0.0.1:8899/Ludo-browser/ >/dev/null
$AB wait --load networkidle
sleep 4   # SW install + precache
$AB open http://127.0.0.1:8899/Ludo-browser/ >/dev/null
$AB wait --load networkidle
sleep 2
echo "warmed: $($AB eval "navigator.serviceWorker.controller? 'controlled':'NOT controlled'" 2>/dev/null | tail -1)"

kill $SRV 2>/dev/null   # server gone = nothing to load from network
sleep 0.5
$AB offline on >/dev/null 2>&1 || echo "(offline cmd unavailable)"

echo "== reload with server dead + offline =="
$AB open http://127.0.0.1:8899/Ludo-browser/ >/dev/null 2>&1
sleep 3
$AB eval "({title:document.title, booted:!!window.__LUDO_BOOTED, tokens:document.querySelectorAll('[data-token]').length, boxes:document.querySelectorAll('main button, [role=button]').length})" 2>/dev/null | tail -1
$AB eval "document.querySelector('h1,[class*=logo]') ? 'menu DOM rendered' : 'no menu DOM'" 2>/dev/null | tail -1

$AB offline off >/dev/null 2>&1 || true
cleanup() { kill $SRV 2>/dev/null; }
$AB screenshot /tmp/offline_menu_390.png >/dev/null 2>&1 && echo "screenshot ok"
echo DONE
