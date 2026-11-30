#!/bin/bash
# Dump interactive refs on menu screen
set -u
cd /home/z/my-project
pkill -f 'http.server 8899' 2>/dev/null; sleep 0.4
python3 -m http.server 8899 --bind 127.0.0.1 --directory /home/z/my-project >/tmp/http8899.log 2>&1 &
SRV=$!
sleep 1.2
# hard gate: don't drive the browser unless the URL actually resolves
curl -fsS -o /dev/null http://127.0.0.1:8899/Ludo-browser/ || { echo 'SERVER FAILED'; kill $SRV; exit 1; }
cleanup() { kill $SRV 2>/dev/null; }
trap cleanup EXIT
AB="agent-browser"
$AB close >/dev/null 2>&1 || true
$AB set viewport 390 844
$AB open http://127.0.0.1:8899/Ludo-browser/ >/dev/null
$AB wait --load networkidle
sleep 3
$AB snapshot -i -c --json 2>/dev/null | python3 -c "
import sys, json
d = json.load(sys.stdin)
refs = d.get('data', {}).get('refs', d.get('refs', {}))
print('total refs:', len(refs))
for r, info in refs.items():
    print(r, '|', info.get('role'), '|', str(info.get('name',''))[:48])
"
echo DONE
