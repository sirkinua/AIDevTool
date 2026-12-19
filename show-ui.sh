#!/usr/bin/env bash
# Show a UI preview to the user in their browser.
# Usage:
#   show-ui.sh <url|file|dir> [--no-open]   open a URL, HTML file, or directory
#   show-ui.sh --serve <file|dir> [--no-open]  serve a file/dir locally and open it
#   show-ui.sh --stop                       stop the local preview server
# The local preview server listens on 127.0.0.1 only and writes no files.
set -uo pipefail

OPEN=1
NO_OPEN=0
SERVE=0
STOP=0
TARGET=""

while [ "$#" -gt 0 ]; do
  case "$1" in
    --no-open) NO_OPEN=1 ;;
    --serve) SERVE=1 ;;
    --stop) STOP=1 ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    -*) echo "Unknown option: $1" >&2; exit 2 ;;
    *) TARGET="$1" ;;
  esac
  shift
done

PID_FILE="${TMPDIR:-/tmp}/aidevtool-ui.pid"
LOG_FILE="${TMPDIR:-/tmp}/aidevtool-ui.log"

stop_server() {
  if [ -f "$PID_FILE" ]; then
    pid="$(cat "$PID_FILE" 2>/dev/null || true)"
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
      kill "$pid" 2>/dev/null || true
      echo "Stopped preview server (PID $pid)."
    fi
    rm -f "$PID_FILE"
  else
    echo "No preview server is running."
  fi
}

open_target() {
  local url="$1"
  echo "UI: $url"
  if [ "$NO_OPEN" = "0" ] && { [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ]; }; then
    if command -v xdg-open >/dev/null 2>&1; then
      xdg-open "$url" >/dev/null 2>&1 &
      echo "Opened in your browser."
      return 0
    fi
  fi
  if [ "$NO_OPEN" = "1" ]; then
    return 0
  fi
  echo "No desktop browser found. Open the address above yourself."
}

if [ "$STOP" = "1" ]; then
  stop_server
  exit 0
fi

if [ -z "$TARGET" ]; then
  echo "Usage: show-ui.sh <url|file|dir> [--no-open]" >&2
  echo "       show-ui.sh --serve <file|dir> [--no-open]" >&2
  echo "       show-ui.sh --stop" >&2
  exit 2
fi

# Already a URL: open it.
case "$TARGET" in
  http://*|https://*|file://*)
    open_target "$TARGET"
    exit 0
    ;;
esac

if [ ! -e "$TARGET" ]; then
  echo "Not found: $TARGET" >&2
  exit 1
fi
TARGET="$(cd "$(dirname "$TARGET")" && pwd)/$(basename "$TARGET")"

if [ "$SERVE" = "1" ]; then
  stop_server >/dev/null 2>&1 || true
  if [ -d "$TARGET" ]; then
    ROOT="$TARGET"
    REL=""
  else
    ROOT="$(dirname "$TARGET")"
    REL="$(basename "$TARGET")"
  fi
  PORT="$(python3 - <<'PY'
import socket
s = socket.socket()
s.bind(("127.0.0.1", 0))
print(s.getsockname()[1])
s.close()
PY
)"
  nohup python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$ROOT" \
    >"$LOG_FILE" 2>&1 &
  echo "$!" >"$PID_FILE"
  for _ in $(seq 1 30); do
    url="http://127.0.0.1:$PORT/$REL"
    curl -fsS -m 1 -o /dev/null "$url" 2>/dev/null && break
    sleep 0.2
  done
  if ! curl -fsS -m 1 -o /dev/null "$url" 2>/dev/null; then
    echo "Preview server did not start. See $LOG_FILE" >&2
    stop_server >/dev/null 2>&1 || true
    exit 1
  fi
  echo "Preview server root: $ROOT"
  echo "Stop it with: show-ui.sh --stop"
  open_target "$url"
  exit 0
fi

# A normal file: open it directly in the browser.
open_target "file://$TARGET"
