#!/usr/bin/env bash
# Live progress bar for the Qwen4 model download.
# Measures bytes on disk (finished chunks plus partial chunks), and shows
# download speed and time left. Safe to stop with Ctrl+C.
set -euo pipefail

PARTS="${QWEN4_PARTS:-$HOME/.local/share/aidevtool/model/qwen4-35b-a3b/.parts}"
MODEL_DIR="$(dirname "$PARTS")"
MANIFEST="$PARTS/manifest.txt"
SLEEP="${QWEN4_REFRESH:-2}"
WIDTH=40

if [ ! -f "$MANIFEST" ]; then
  echo "Manifest not found: $MANIFEST" >&2
  exit 1
fi

# Manifest columns: url start end out_name size
TOTAL_CHUNKS=$(wc -l < "$MANIFEST")
TOTAL_BYTES=$(awk '{s += $5} END {print s}' "$MANIFEST")

# Human-readable helper: bytes -> "12.3 GB" style value.
human() {
  awk -v b="$1" -v u="$2" 'BEGIN {
    if (u == "GB") printf "%.2f", b / 1000000000
    else if (u == "MB") printf "%.1f", b / 1000000
    else printf "%.0f", b
  }'
}

# Seconds -> "12m 05s" or "1h 02m".
eta_fmt() {
  local s="$1"
  if [ "$s" -ge 3600 ]; then
    printf '%dh %02dm' $((s / 3600)) $(((s % 3600) / 60))
  elif [ "$s" -ge 60 ]; then
    printf '%dm %02ds' $((s / 60)) $((s % 60))
  else
    printf '%ds' "$s"
  fi
}

LAST_BYTES=0
LAST_TS=0
SPEED=0

trap 'printf "\n"' EXIT INT TERM

while :; do
  DONE_CHUNKS=0
  ACTIVE_CHUNKS=0
  BYTES=0
  while read -r out expected; do
    [ -z "$out" ] && continue
    if [ -f "$PARTS/$out" ]; then
      DONE_CHUNKS=$((DONE_CHUNKS + 1))
      BYTES=$((BYTES + expected))
    else
      for f in "$PARTS/$out".*.tmp.*; do
        [ -f "$f" ] || continue
        size=$(stat -c '%s' "$f" 2>/dev/null || echo 0)
        BYTES=$((BYTES + size))
        ACTIVE_CHUNKS=$((ACTIVE_CHUNKS + 1))
      done
    fi
  done < <(awk '{print $4, $5}' "$MANIFEST")

  NOW=$(date +%s)
  if [ "$LAST_TS" -gt 0 ] && [ "$NOW" -gt "$LAST_TS" ]; then
    DB=$((BYTES - LAST_BYTES))
    DT=$((NOW - LAST_TS))
    [ "$DB" -lt 0 ] && DB=0
    INST=$((DB / DT))
    if [ "$SPEED" -eq 0 ]; then
      SPEED=$INST
    else
      SPEED=$(((SPEED * 3 + INST) / 4))
    fi
  fi
  if [ "$LAST_TS" -eq 0 ] || [ "$NOW" -gt "$LAST_TS" ]; then
    LAST_BYTES=$BYTES
    LAST_TS=$NOW
  fi

  FINAL=0
  if [ -f "$MODEL_DIR/Qwen4-35B-A3B-Q4_K_M-00003-of-00003.gguf" ] && [ -f "$MODEL_DIR/mtp-Qwen4-35B-A3B-Q4_0.gguf" ]; then
    FINAL=1
    BYTES=$TOTAL_BYTES
    DONE_CHUNKS=$TOTAL_CHUNKS
    ACTIVE_CHUNKS=0
  fi

  PCT10=$((BYTES * 1000 / TOTAL_BYTES))
  [ "$PCT10" -gt 1000 ] && PCT10=1000
  FILL=$((PCT10 * WIDTH / 1000))
  EMPTY=$((WIDTH - FILL))
  BAR="$(printf '%0.s#' $(seq 1 "$FILL" 2>/dev/null) || true)"
  GAP="$(printf '%0.s-' $(seq 1 "$EMPTY" 2>/dev/null) || true)"

  if [ "$FINAL" -eq 1 ]; then
    STATUS="complete (assembling/verifying)"
  elif kill -0 "$(cat "$PARTS/runner.pid" 2>/dev/null || echo 0)" 2>/dev/null; then
    REM=$((TOTAL_BYTES - BYTES))
    if [ "$SPEED" -gt 0 ]; then
      ETA="ETA $(eta_fmt $((REM / SPEED)))"
    else
      ETA="ETA --"
    fi
    STATUS="$(human "$SPEED" MB) MB/s  $ETA  (${ACTIVE_CHUNKS} active)"
  else
    STATUS="download not running"
  fi

  printf '\r[%s%s] %3d.%d%%  %s/%s GB  %d/%d chunks  %s' \
    "$BAR" "$GAP" $((PCT10 / 10)) $((PCT10 % 10)) \
    "$(human "$BYTES" GB)" "$(human "$TOTAL_BYTES" GB)" \
    "$DONE_CHUNKS" "$TOTAL_CHUNKS" "$STATUS"

  if [ "$FINAL" -eq 1 ] || [ "$DONE_CHUNKS" -ge "$TOTAL_CHUNKS" ]; then
    printf '\n'
    exit 0
  fi
  sleep "$SLEEP"
done
