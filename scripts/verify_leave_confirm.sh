#!/bin/bash
# Verify the leave-game confirmation dialog on the dev preview (port 3000)
set -u
AB="agent-browser"
click_text() {
  $AB eval "(function(){const t='$1';const els=[...document.querySelectorAll('button,[role=button],a')];const el=els.find(e=>(e.textContent||'').trim().toLowerCase().includes(t.toLowerCase()));if(el){el.click();return 'ok'}return 'NOT FOUND'})()" 2>/dev/null | tail -1
}
$AB close >/dev/null 2>&1 || true
$AB set viewport 390 844 >/dev/null
$AB open "http://localhost:3000/" >/dev/null
$AB wait --load networkidle >/dev/null 2>&1 || true
sleep 4
click_text "OFFLINE" >/dev/null; sleep 1
click_text "VS COMPUTER" >/dev/null; sleep 3
echo "in game, tap three-dot menu:"
click_text "Leave game" >/dev/null || true
$AB eval "document.querySelector('[aria-label=\"Leave game\"]').click(); 'clicked'" 2>/dev/null | tail -1
sleep 1.2
echo "dialog visible: $($AB eval "!!document.querySelector('[aria-label=\"Leave game confirmation\"]') ? 'YES' : 'NO'" 2>/dev/null | tail -1)"
echo "dialog text: $($AB eval "document.querySelector('[aria-label=\"Leave game confirmation\"]')?.innerText.replace(/\n/g,' | ').slice(0,120)" 2>/dev/null | tail -1)"
$AB screenshot /home/z/my-project/download/screenshots/dec10_leave_confirm.png >/dev/null
echo "confirm screenshot captured"
# press STAY — game should remain
$AB eval "(function(){const els=[...document.querySelectorAll('button')];const el=els.find(e=>(e.textContent||'').trim()==='STAY');if(el){el.click();return 'ok'}return 'NOT FOUND'})()" >/dev/null 2>&1
sleep 1
echo "after STAY still in game: $($AB eval "!!document.querySelector('[aria-label=\"Leave game confirmation\"]') === false && !!document.querySelector('[data-token]') ? 'YES' : 'CHECK'" 2>/dev/null | tail -1)"
# reopen and LEAVE — should exit to lobby
$AB eval "document.querySelector('[aria-label=\"Leave game\"]').click()" >/dev/null 2>&1; sleep 0.8
$AB eval "(function(){const els=[...document.querySelectorAll('button')];const el=els.find(e=>(e.textContent||'').trim()==='LEAVE');if(el){el.click();return 'ok'}return 'NOT FOUND'})()" >/dev/null 2>&1
sleep 1.5
echo "after LEAVE back at lobby: $($AB eval "(document.body.innerText.includes('LUDO') && !document.querySelector('[aria-label=\"Leave game confirmation\"]')) ? 'YES' : 'CHECK'" 2>/dev/null | tail -1)"
$AB close >/dev/null 2>&1 || true
echo DONE
