#!/bin/bash
# Local verification of the midnight-jade palette: menu + shop + game board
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
OUT=/home/z/my-project/download/screenshots
mkdir -p "$OUT"

click_text() {
  $AB eval "(function(){const t='$1';const els=[...document.querySelectorAll('button,[role=button],a')];const el=els.find(e=>(e.textContent||'').trim().toLowerCase().includes(t.toLowerCase()));if(el){el.click();return 'ok'}return 'NOT FOUND'})()" 2>/dev/null | tail -1
}

$AB close >/dev/null 2>&1 || true
$AB set viewport 390 844 >/dev/null
$AB open "$U" >/dev/null
$AB wait --load networkidle >/dev/null 2>&1 || true
sleep 4
$AB screenshot "$OUT/dec10_jade_menu.png" >/dev/null
echo "menu captured"
click_text "Shop" >/dev/null; sleep 1.5
$AB screenshot "$OUT/dec10_jade_shop.png" >/dev/null
echo "shop captured"
$AB open "$U" >/dev/null; sleep 2.5
click_text "OFFLINE" >/dev/null; sleep 1
click_text "VS COMPUTER" >/dev/null; sleep 3
$AB screenshot "$OUT/dec10_jade_game.png" >/dev/null
echo "game captured"
echo "errors: $($AB errors 2>/dev/null | grep -c . || echo 0)"
$AB close >/dev/null 2>&1 || true
echo DONE
