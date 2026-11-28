#!/bin/bash
# Long session: 40 cycles so my color gets several turns; capture evidence
set -u
cd /home/z/my-project
python3 -m http.server 8899 --bind 127.0.0.1 >/tmp/http8899.log 2>&1 &
SRV=$!
sleep 1.2
cleanup() { kill $SRV 2>/dev/null; }
trap cleanup EXIT
AB="agent-browser"

findref() {
  $AB snapshot -i -c --json 2>/dev/null | python3 -c "
import json,sys
try: d=json.load(sys.stdin)['data']['refs']
except Exception: sys.exit(0)
sub=sys.argv[1].upper()
for ref,info in d.items():
    if info.get('role')=='button' and sub in str(info.get('name','')).upper():
        print(ref); break
" "$1"
}

$AB set viewport 390 844 >/dev/null
$AB open http://127.0.0.1:8899/Ludo-browser/ >/dev/null
$AB wait --load networkidle >/dev/null
sleep 1.5

OFF=$(findref "Play offline"); [ -n "$OFF" ] && $AB click "$OFF" >/dev/null; sleep 1
VS=$(findref "VS COMPUTER"); [ -n "$VS" ] && $AB click "$VS" >/dev/null; sleep 3

MOVED=0; ROLLS=0; SIXSEEN=0
for i in $(seq 1 40); do
  R=$(findref "Roll dice")
  if [ -n "$R" ]; then
    $AB click "$R" >/dev/null 2>&1
    ROLLS=$((ROLLS+1))
    # screenshot right as dice settles (six sound/fanfare moment)
    if [ "$ROLLS" == "2" ]; then sleep 0.9; $AB screenshot /tmp/render/local_aftersix.png >/dev/null; fi
  fi
  sleep 1.5
  TOK=$($AB snapshot -i -c --json 2>/dev/null | python3 -c "
import json,sys
try: d=json.load(sys.stdin)['data']['refs']
except Exception: sys.exit(0)
for ref,info in d.items():
    if info.get('role')=='button' and '(movable)' in str(info.get('name','')):
        print(ref); break
" | head -1)
  if [ -n "$TOK" ]; then
    $AB click "$TOK" >/dev/null 2>&1
    MOVED=$((MOVED+1))
    # snap mid-walk (160ms/step)
    sleep 0.25
    $AB screenshot /tmp/render/local_walk_$MOVED.png >/dev/null
    echo "cycle $i: MOVED ($TOK)"
  fi
  # early exit once we have 3 moves + 20 cycles
  if [ "$MOVED" -ge 3 ] && [ "$i" -ge 24 ]; then break; fi
done
echo "rolls=$ROLLS moved=$MOVED"

echo "== final verify =="
$AB eval "(() => { const t=document.body.innerText; const hits=['captured','Three sixes','Pair locked','No possible move','Doubles!'].filter(k=>t.includes(k)); return JSON.stringify({toastHits:hits, toastContainer: !!document.querySelector('[class*=top-12][class*=pointer-events-none]'), movableNow: document.querySelectorAll('[data-token]').length }); })()"
$AB screenshot /tmp/render/local_game_final.png
echo "== errors =="
$AB errors
