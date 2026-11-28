#!/bin/bash
# Local smoke-verification of the built app (serves out/ and drives agent-browser)
set -u
cd /home/z/my-project
mkdir -p /tmp/render

python3 -m http.server 8899 --bind 127.0.0.1 >/tmp/http8899.log 2>&1 &
SRV=$!
sleep 1.2

cleanup() { kill $SRV 2>/dev/null; }
trap cleanup EXIT

AB="agent-browser"

echo "== open menu =="
$AB set viewport 390 844
$AB open http://127.0.0.1:8899/Ludo-browser/ || exit 1
$AB wait --load networkidle
sleep 2
$AB screenshot /tmp/render/local_menu_390.png

echo "== console errors so far =="
$AB errors

echo "== snapshot menu (find Play button) =="
$AB snapshot -i -c | head -40
