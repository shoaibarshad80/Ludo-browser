#!/bin/bash
# Focused check: three-dot (⋮) leave-confirm dialog on the dark board.
set -u
cd /home/z/my-project
AB="agent-browser"
U="http://127.0.0.1:8899/Ludo-browser/"
OUT=/home/z/my-project/download/screenshots
mkdir -p "$OUT"

$AB close >/dev/null 2>&1 || true
$AB set viewport 390 844 >/dev/null
$AB open "$U" >/dev/null
$AB wait --load networkidle >/dev/null 2>&1 || true
sleep 4

$AB eval "(function(){const els=[...document.querySelectorAll('button,[role=button],a')];const el=els.find(e=>(e.textContent||'').trim().toLowerCase().includes('offline'));if(el){el.click();return 'ok'}return 'NOT FOUND'})()" 2>/dev/null | tail -1
sleep 1
$AB eval "(function(){const els=[...document.querySelectorAll('button,[role=button],a')];const el=els.find(e=>(e.textContent||'').trim().toLowerCase().includes('vs computer'));if(el){el.click();return 'ok'}return 'NOT FOUND'})()" 2>/dev/null | tail -1
sleep 4

# tap the three-dot HUD button via its aria-label
$AB eval "(function(){const b=document.querySelector('button[aria-label=\"Leave game\"]');if(!b)return 'NO BTN';b.click();return 'clicked'})()" 2>/dev/null | tail -1
sleep 1.2
$AB screenshot "$OUT/dec10_dark_leave2.png" >/dev/null

DIALOG=$($AB eval "(function(){const d=document.querySelector('[aria-label=\"Leave game confirmation\"]');if(!d)return 'NO DIALOG';const t=(d.querySelector('h2')||{}).textContent||'';const btns=[...d.querySelectorAll('button')].map(b=>b.textContent.trim());return t+' | '+btns.join('/')})()" 2>/dev/null | tail -1)
echo "dialog: $DIALOG"

# STAY keeps the match
$AB eval "(function(){const d=document.querySelector('[aria-label=\"Leave game confirmation\"]');if(!d)return 'NO DIALOG';const b=[...d.querySelectorAll('button')].find(x=>x.textContent.trim()==='STAY');if(!b)return 'NO STAY';b.click();return 'stayed'})()" 2>/dev/null | tail -1
sleep 1.2
STILL=$($AB eval "(function(){const b=document.querySelector('button[aria-label=\"Leave game\"]');const d=document.querySelector('[aria-label=\"Leave game confirmation\"]');return b&&!d?'in-game':'BROKEN'})()" 2>/dev/null | tail -1)
echo "after STAY: $STILL"

# now LEAVE returns to lobby
$AB eval "(function(){const b=document.querySelector('button[aria-label=\"Leave game\"]');if(!b)return 'NO BTN';b.click();return 'clicked'})()" 2>/dev/null | tail -1
sleep 1
$AB eval "(function(){const d=document.querySelector('[aria-label=\"Leave game confirmation\"]');if(!d)return 'NO DIALOG';const b=[...d.querySelectorAll('button')].find(x=>x.textContent.trim()==='LEAVE');if(!b)return 'NO LEAVE';b.click();return 'left'})()" 2>/dev/null | tail -1
sleep 1.5
WHERE=$($AB eval "(function(){const b=document.querySelector('button[aria-label=\"Leave game\"]');return b?'still-in-game':'back-in-lobby'})()" 2>/dev/null | tail -1)
echo "after LEAVE: $WHERE"

echo "errors: $($AB errors 2>/dev/null | grep -c . || echo 0)"
$AB close >/dev/null 2>&1 || true
echo DONE
