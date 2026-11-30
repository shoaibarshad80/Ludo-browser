#!/bin/bash
# Verify the UI polish pass: darker palette + press feedback wiring + footers
set -u
cd /home/z/my-project
pkill -f 'http.server 8899' 2>/dev/null; sleep 0.4
python3 -m http.server 8899 --bind 127.0.0.1 --directory /home/z/my-project >/tmp/http8899.log 2>&1 &
SRV=$!
sleep 1.2
curl -fsS -o /dev/null http://127.0.0.1:8899/Ludo-browser/ || { echo 'SERVER FAILED'; kill $SRV; exit 1; }
cleanup() { kill $SRV 2>/dev/null; }
trap cleanup EXIT
AB="agent-browser"
U="http://127.0.0.1:8899/Ludo-browser/"

click_text() {
  $AB eval "(function(){const t='$1';const els=[...document.querySelectorAll('button,[role=button],a')];const el=els.find(e=>(e.textContent||'').trim().toLowerCase().includes(t.toLowerCase()));if(el){el.click();return 'ok'}return 'NOT FOUND'})()" 2>/dev/null | tail -1
}

$AB close >/dev/null 2>&1 || true
$AB set viewport 390 844
$AB open "$U" >/dev/null
$AB wait --load networkidle
sleep 3
$AB screenshot /tmp/render/polish_menu.png >/dev/null

echo "press CSS live: $($AB eval "getComputedStyle(document.querySelector('.ls-tile-gold')).transitionProperty.includes('transform') ? 'tiles animate transform+shadow' : 'MISSING'" 2>/dev/null | tail -1)"
echo "global press:   $($AB eval "getComputedStyle(document.body.querySelector('button')).webkitTapHighlightColor === 'rgba(0, 0, 0, 0)' ? 'tap-highlight off' : 'tap-highlight on'" 2>/dev/null | tail -1)"

click_text "Shop" >/dev/null; sleep 1.2
$AB screenshot /tmp/render/polish_shop.png >/dev/null
click_text "Chest" >/dev/null 2>&1 || true
sleep 1.2
$AB screenshot /tmp/render/polish_chest.png >/dev/null

echo "== gameplay smoke =="
$AB eval "history.length" >/dev/null 2>&1
$AB open "$U" >/dev/null; sleep 2
click_text "OFFLINE" >/dev/null; sleep 1
click_text "VS COMPUTER" >/dev/null; sleep 2.5
echo "tokens: $($AB eval "document.querySelectorAll('[data-token]').length" 2>/dev/null | tail -1)"
echo "errors: $($AB errors 2>/dev/null | grep -c . || echo 0)"
$AB screenshot /tmp/render/polish_game.png >/dev/null
echo DONE
