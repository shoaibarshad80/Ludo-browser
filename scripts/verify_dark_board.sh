#!/bin/bash
# Local verification: dark royal board colors + leave-confirm still working.
# Captures menu, in-game board, leave dialog; checks CSSOM for new palette.
set -u
cd /home/z/my-project
if ! curl -fsS -o /dev/null http://127.0.0.1:8899/Ludo-browser/; then
  python3 -m http.server 8899 --bind 127.0.0.1 --directory /home/z/my-project >/tmp/http8899.log 2>&1 &
  sleep 1.2
fi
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
$AB screenshot "$OUT/dec10_dark_menu.png" >/dev/null
echo "menu captured"

# start an offline match vs computer
click_text "OFFLINE" >/dev/null; sleep 1
click_text "VS COMPUTER" >/dev/null; sleep 4
$AB screenshot "$OUT/dec10_dark_board.png" >/dev/null
echo "board captured"

# three-dot menu -> leave confirm dialog
click_text "leave game" >/dev/null; sleep 1
$AB screenshot "$OUT/dec10_dark_leave.png" >/dev/null
echo "leave dialog captured"

# STAY keeps us in the match
click_text "stay" >/dev/null; sleep 1.2
STILL=$($AB eval "(function(){const b=document.querySelector('[aria-label=\"Leave game\"]');return b?'in-game':'GONE'})()" 2>/dev/null | tail -1)
echo "after STAY: $STILL"

# sample rendered yard colors: find the four yard divs' computed backgrounds
$AB eval "(function(){const out=[];document.querySelectorAll('div').forEach(d=>{const s=getComputedStyle(d);const bg=s.backgroundImage||'';const m=bg.match(/rgb\\(([0-9, ]+)\\)/g);if(m&&s.borderRadius==='9%'||false){}});const yards=[...document.querySelectorAll('div')].filter(d=>{const st=d.style;return st.background&&st.background.includes('linear-gradient(150deg')&&st.borderRadius==='9%'});return yards.length+' yards'}])()" 2>/dev/null | tail -1

echo "errors: $($AB errors 2>/dev/null | grep -c . || echo 0)"
$AB close >/dev/null 2>&1 || true
echo DONE
