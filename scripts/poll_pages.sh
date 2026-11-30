#!/bin/bash
# Poll GitHub Pages build status until it is built with our deploy commit.
TOKEN=$(grep -oP '^TOKEN="\K[^"]+' scripts/deploy_ghpages.sh)
REPO="shoaibarshad80/Ludo-browser"
EXPECT=$(cd /tmp/ghpages 2>/dev/null && git rev-parse HEAD || echo "")
# gh-pages worktree may be gone; get sha from remote ref instead
EXPECT=$(git ls-remote "https://x-access-token:${TOKEN}@github.com/${REPO}.git" gh-pages | cut -f1)
echo "expecting gh-pages commit: $EXPECT"

for i in $(seq 1 40); do
  RESP=$(curl -s -H "Authorization: token ${TOKEN}" \
    "https://api.github.com/repos/${REPO}/pages/builds/latest")
  STATUS=$(echo "$RESP" | python3 -c 'import sys,json;print(json.load(sys.stdin).get("status",""))' 2>/dev/null)
  COMMIT=$(echo "$RESP" | python3 -c 'import sys,json;print(json.load(sys.stdin).get("commit",""))' 2>/dev/null)
  echo "poll $i: status=$STATUS commit=${COMMIT:0:8}"
  if [ "$STATUS" = "built" ] && [ "$COMMIT" = "$EXPECT" ]; then
    echo "PAGES BUILD COMPLETE AND MATCHES"
    exit 0
  fi
  sleep 9
done
echo "TIMEOUT waiting for pages build"
exit 1
