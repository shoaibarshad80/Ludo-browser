#!/bin/bash
# Verify global HCI press rules are live: tap-highlight off + active brightness dip + tile press
set -e
URL="https://shoaibarshad80.github.io/Ludo-browser/"
agent-browser close >/dev/null 2>&1 || true
agent-browser set viewport 390 844 >/dev/null
agent-browser open "$URL" >/dev/null
sleep 6
agent-browser eval '
(() => {
  const out = {};
  // 1) tap-highlight transparent on buttons?
  const btn = document.querySelector("[role=button]");
  out.tapHighlight = btn ? getComputedStyle(btn).webkitTapHighlightColor : "no-btn";
  out.touchAction = btn ? getComputedStyle(btn).touchAction : "no-btn";
  // 2) global active brightness-dip rule present in CSSOM?
  out.dipRule = false;
  out.tilePressRule = false;
  for (const ss of document.styleSheets) {
    let rules; try { rules = ss.cssRules; } catch { continue; }
    for (const r of rules) {
      const t = r.cssText || "";
      if (t.includes("brightness(0.93)")) out.dipRule = true;
      if (/active/.test(t) && /translateY/.test(t)) out.tilePressRule = true;
    }
  }
  // 3) simulated active: force-match check via matches on :active is unreliable;
  //    instead confirm transition covers filter on the tile button
  const tile = document.querySelectorAll("[role=button]")[5];
  if (tile) {
    const cs = getComputedStyle(tile);
    out.tileFilterTransition = cs.transitionProperty + " " + cs.transitionDuration;
  }
  return JSON.stringify(out);
})()
'
agent-browser close >/dev/null 2>&1 || true
echo "DONE"
