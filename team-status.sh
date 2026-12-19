#!/usr/bin/env bash
# Show remaining Abacus credits and the tracked cloud spend so far.
# Usage: team-status.sh
set -uo pipefail

# Read the key the same way start-team.sh does.
KEY="${ABACUS_API_KEY:-}"
if [ -z "$KEY" ]; then
  CRED_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/aidevtool/credentials"
  if [ -f "$CRED_FILE" ]; then
    KEY="$(head -n 1 "$CRED_FILE" | tr -d '\r\n')"
  fi
fi
if [ -z "$KEY" ]; then
  KEY="$(grep -oP 'ABACUS_API_KEY=["'"'"']?\K[^"'"'"' ]+' "$HOME/.bashrc" 2>/dev/null | tail -1 || true)"
fi
TOOL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -z "${APOGEE_HOME:-}" ]; then
  if [ -d "$TOOL_DIR/apogee-home" ]; then
    APOGEE_HOME="$TOOL_DIR/apogee-home"
  else
    APOGEE_HOME="$HOME/.apogee"
  fi
fi

report_spend() {
  python3 - "$APOGEE_HOME/sessions" <<'PY'
import glob, json, os, sys
sessions = glob.glob(os.path.join(sys.argv[1], "*.json"))
total = 0
priced = 0
unpriced = 0
for path in sessions:
    try:
        with open(path, encoding="utf-8") as fh:
            meta = json.load(fh).get("meta", {})
    except Exception:
        continue
    usage = meta.get("usage") or {}
    cost = usage.get("costMicros") or 0
    if usage.get("pricedCalls"):
        priced += 1
        total += cost
    if usage.get("unpricedCalls"):
        unpriced += 1
print(f"Tracked cloud spend (all saved sessions): ${total / 1_000_000:.4f} USD  ({priced} priced, {unpriced} unpriced)")
PY
}

if [ -n "$KEY" ]; then
  POINTS="$(curl -fsS -m 8 -H "Authorization: Bearer $KEY" \
    "https://apps.abacus.ai/api/_getOrganizationComputePoints" 2>/dev/null || true)"
  if [ -n "$POINTS" ]; then
    printf '%s' "$POINTS" | python3 -c '
import json, sys
try:
    res = json.load(sys.stdin).get("result") or {}
except Exception:
    raise SystemExit(1)
left = res.get("computePointsLeft")
total = res.get("totalComputePoints")
if left is None or total is None:
    raise SystemExit(1)
print(f"Abacus credits left: {left:,.2f} of {total:,.2f}")
if res.get("is75Percent"):
    print("  Warning: 75% or more of the monthly credits are used.")
'
  else
    echo "Abacus credits left: unavailable (network or API key problem)"
  fi
else
  echo "Abacus credits left: unavailable (no ABACUS_API_KEY)"
fi

report_spend
