#!/bin/bash
# UI audit tour v2 — eval-click nav by exact text, verify page, screenshot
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
  $AB eval "(function(){const t='$1';const els=[...document.querySelectorAll('button,[role=button],a')];const el=els.find(e=>(e.textContent||'').trim().toLowerCase().includes(t.toLowerCase()));if(el){el.click();return 'clicked '+t}return 'NOT FOUND '+t})()" 2>/dev/null | tail -1
}

$AB close >/dev/null 2>&1 || true
$AB set viewport 390 844
$AB open "$U" >/dev/null
$AB wait --load networkidle
sleep 3

for p in Shop Friends Profile Chest; do
  click_text "$p" >/dev/null
  sleep 1.2
  $AB screenshot "/tmp/render/audit2_$(echo $p | tr 'A-Z' 'a-z').png" >/dev/null
  echo "$p: $($AB eval "document.querySelector('h1,h2,[class*=title]')?.textContent?.trim()?.slice(0,30) || 'no-title'" 2>/dev/null | tail -1)"
done

# game screen: Home → OFFLINE → VS COMPUTER
click_text "Home" >/dev/null; sleep 1
click_text "OFFLINE" >/dev/null; sleep 1.2
click_text "VS COMPUTER" >/dev/null; sleep 2.5
$AB screenshot /tmp/render/audit2_game.png >/dev/null
echo "game: $($AB eval "document.querySelectorAll('[data-token]').length + ' tokens on board'" 2>/dev/null | tail -1)"
echo DONE
