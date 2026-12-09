#!/bin/bash
# Live screenshots of the midnight-jade retheme: menu + game room
set -e
URL="https://shoaibarshad80.github.io/Ludo-browser/"
OUT=/home/z/my-project/download/screenshots
mkdir -p "$OUT"
agent-browser close >/dev/null 2>&1 || true
agent-browser set viewport 390 844 >/dev/null
agent-browser open "$URL" >/dev/null
sleep 7
agent-browser screenshot "$OUT/dec10_live_jade_menu.png" >/dev/null
echo "live menu captured"
click_text() {
  agent-browser eval "(function(){const t='$1';const els=[...document.querySelectorAll('button,[role=button],a')];const el=els.find(e=>(e.textContent||'').trim().toLowerCase().includes(t.toLowerCase()));if(el){el.click();return 'ok'}return 'NOT FOUND'})()" 2>/dev/null | tail -1
}
click_text "OFFLINE" >/dev/null; sleep 1.2
click_text "VS COMPUTER" >/dev/null; sleep 4
agent-browser screenshot "$OUT/dec10_live_jade_game.png" >/dev/null
echo "live game captured"
agent-browser close >/dev/null 2>&1 || true
echo DONE
