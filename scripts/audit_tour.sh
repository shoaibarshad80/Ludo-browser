#!/bin/bash
# UI audit tour: capture every main screen locally
set -u
cd /home/z/my-project
mkdir -p /tmp/render

python3 -m http.server 8899 --bind 127.0.0.1 >/tmp/http8899.log 2>&1 &
SRV=$!
sleep 1.2
cleanup() { kill $SRV 2>/dev/null; }
trap cleanup EXIT
AB="agent-browser"
U="http://127.0.0.1:8899/Ludo-browser/"

$AB close >/dev/null 2>&1 || true
$AB set viewport 390 844
$AB open "$U" >/dev/null
$AB wait --load networkidle
sleep 3
$AB screenshot /tmp/render/audit_menu.png >/dev/null

# find refs via snapshot json
getref() {
  $AB snapshot -i -c --json 2>/dev/null | python3 -c "
import sys, json
d = json.load(sys.stdin)
refs = d.get('data', {}).get('refs', d.get('refs', {}))
name = '$1'.lower()
for r, info in refs.items():
    n = str(info.get('name', '')).lower()
    role = str(info.get('role', '')).lower()
    if name in n and ('button' in role or 'link' in role or 'tab' in role):
        print(r); break
"
}

for page in Shop Friends Profile Chest; do
  REF=$(getref "$page")
  if [ -n "$REF" ]; then
    $AB click "$REF" >/dev/null 2>&1
    sleep 1.2
    $AB screenshot "/tmp/render/audit_$(echo $page | tr 'A-Z' 'a-z').png" >/dev/null
    echo "$page captured (ref $REF)"
  else
    echo "$page: ref not found"
  fi
done

# home, then start a game for board screenshot
HOME_REF=$(getref "Home")
[ -n "$HOME_REF" ] && $AB click "$HOME_REF" >/dev/null 2>&1 && sleep 1
OFFLINE_REF=$(getref "OFFLINE")
if [ -n "$OFFLINE_REF" ]; then
  $AB click "$OFFLINE_REF" >/dev/null 2>&1
  sleep 1
  VS_REF=$(getref "VS COMPUTER")
  [ -n "$VS_REF" ] && $AB click "$VS_REF" >/dev/null 2>&1
  sleep 2
  $AB screenshot /tmp/render/audit_game.png >/dev/null
  echo "game captured"
fi
echo DONE
