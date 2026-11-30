#!/bin/bash
# Live site screenshot verification at 3 viewports
set -e
URL="https://shoaibarshad80.github.io/Ludo-browser/"
OUT=/home/z/my-project/download/screenshots
mkdir -p "$OUT"

for vp in "390,844,nov30_mobile" "360,640,nov30_small" "1440,900,nov30_desktop"; do
  W=${vp%,*,*}; H=$(echo $vp | cut -d, -f2); NAME=$(echo $vp | cut -d, -f3)
  agent-browser close >/dev/null 2>&1 || true
  agent-browser set viewport "$W" "$H" >/dev/null
  agent-browser open "$URL" >/dev/null
  sleep 6
  agent-browser screenshot "$OUT/${NAME}_menu.png" >/dev/null
  echo "$NAME: menu captured"
done
agent-browser close >/dev/null 2>&1 || true
echo "DONE"
