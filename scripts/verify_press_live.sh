#!/bin/bash
# Live interaction check: press feedback class computed on tiles + game screen shot
set -e
URL="https://shoaibarshad80.github.io/Ludo-browser/"
OUT=/home/z/my-project/download/screenshots
mkdir -p "$OUT"
agent-browser close >/dev/null 2>&1 || true
agent-browser set viewport 390 844 >/dev/null
agent-browser open "$URL" >/dev/null
sleep 6
# 1) tap-highlight disabled + press utility present?
echo "tapHighlightColor: $(agent-browser eval "getComputedStyle(document.body).tapHighlightColor")"
echo "ls-press nodes: $(agent-browser eval "document.querySelectorAll('.ls-press').length")"
echo "tile transition: $(agent-browser eval "const t=document.querySelector('.ls-press'); t?getComputedStyle(t).transitionDuration:'none'")"
# 2) click 4 PLAYER tile -> start sheet -> start game
agent-browser snapshot -i -c --json >/tmp/snap.json
node -e '
const d=JSON.parse(require("fs").readFileSync("/tmp/snap.json","utf8"));
const refs=d.data?.refs||d.refs||{};
const find=(re)=>Object.entries(refs).find(([r,l])=>re.test(l));
const hits=[/4 PLAYER/i,/offline/i].map(find).filter(Boolean);
if(hits.length){console.log("CLICK:"+hits[0][0]);}
else{console.log("NO-REF");console.log(JSON.stringify(refs).slice(0,600));}
' > /tmp/click.txt
cat /tmp/click.txt | head -2
REF=$(grep -o 'CLICK:.*' /tmp/click.txt | sed 's/CLICK://')
if [ -n "$REF" ]; then
  agent-browser click "$REF" >/dev/null
  sleep 2
  agent-browser snapshot -i -c --json >/tmp/snap2.json
  node -e '
const d=JSON.parse(require("fs").readFileSync("/tmp/snap2.json","utf8"));
const refs=d.data?.refs||d.refs||{};
const find=(re)=>Object.entries(refs).find(([r,l])=>re.test(l));
const h=find(/start|play/i);
console.log(h?("CLICK2:"+h[0]):("NO-START "+JSON.stringify(refs).slice(0,500)));
' > /tmp/click2.txt
  cat /tmp/click2.txt | head -2
  REF2=$(grep -o 'CLICK2:.*' /tmp/click2.txt | sed 's/CLICK2://')
  if [ -n "$REF2" ]; then
    agent-browser click "$REF2" >/dev/null
    sleep 4
    agent-browser screenshot "$OUT/dec9_live_game.png" >/dev/null
    echo "game screenshot captured"
  fi
fi
agent-browser close >/dev/null 2>&1 || true
echo "DONE"
