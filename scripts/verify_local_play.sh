#!/bin/bash
# Enter offline VS COMPUTER game, play 12 cycles, verify no toasts + clean console
set -u
cd /home/z/my-project
python3 -m http.server 8899 --bind 127.0.0.1 >/tmp/http8899.log 2>&1 &
SRV=$!
sleep 1.2
cleanup() { kill $SRV 2>/dev/null; }
trap cleanup EXIT
AB="agent-browser"

findref() { # $1 = role, $2 = substring (case-insensitive)
  $AB snapshot -i -c --json 2>/dev/null | python3 -c "
import json,sys
try: d=json.load(sys.stdin)['data']['refs']
except Exception: sys.exit(0)
want_role=sys.argv[1]; sub=sys.argv[2].upper()
for ref,info in d.items():
    if info.get('role')==want_role and sub in str(info.get('name','')).upper():
        print(ref); break
" "$1" "$2"
}

$AB set viewport 390 844 >/dev/null
$AB open http://127.0.0.1:8899/Ludo-browser/ >/dev/null
$AB wait --load networkidle >/dev/null
sleep 1.5

echo "== offline sheet -> VS COMPUTER =="
OFF=$(findref button "Play offline")
[ -n "$OFF" ] || { echo "offline box not found"; exit 1; }
$AB click "$OFF" >/dev/null || { echo "click offline failed"; exit 1; }
sleep 1
VS=$(findref button "VS COMPUTER")
[ -n "$VS" ] || { echo "vsComputer not found"; exit 1; }
$AB click "$VS" >/dev/null || { echo "click vsComputer failed"; exit 1; }
sleep 3
$AB snapshot -i -c | rg -i 'roll|die' | head -3

echo "== play 12 cycles =="
MOVED=0; ROLLS=0
for i in $(seq 1 12); do
  R=$(findref button "Roll dice")
  if [ -n "$R" ]; then $AB click "$R" >/dev/null 2>&1 && ROLLS=$((ROLLS+1)); fi
  sleep 1.8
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
    echo "cycle $i: moved token ($TOK)"
    if [ "$MOVED" == "2" ]; then sleep 0.35; $AB screenshot /tmp/render/local_midhop_390.png >/dev/null; fi
  else
    echo "cycle $i: no movable token"
  fi
  sleep 1.0
done
echo "rolls=$ROLLS moved=$MOVED"

echo "== verify on GAME screen =="
$AB eval "(() => { const t=document.body.innerText; const hits=['captured','Three sixes','Pair locked','No possible move','Doubles!'].filter(k=>t.includes(k)); return JSON.stringify({toastHits:hits, toastContainer: !!document.querySelector('[class*=top-12][class*=pointer-events-none]'), tokens: document.querySelectorAll('[data-token]').length }); })()"

$AB screenshot /tmp/render/local_game_390.png
echo "== console errors =="
$AB errors
