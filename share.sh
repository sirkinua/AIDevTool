#!/usr/bin/env bash
# Share an image or document with the user, or take one from the user.
# Usage:
#   share.sh <file...>             open image(s)/document(s) for the user
#   share.sh --to-team <file...>   copy file(s) into ./shared/ for the team
#   share.sh --inbox               open the ./shared folder for the user
# The shared folder is ./shared in the current project. Files are copied
# with their names; an existing file is not overwritten.
set -uo pipefail

SHARE_DIR="${SHARE_DIR:-shared}"
TO_TEAM=0
INBOX=0
FILES=()

while [ "$#" -gt 0 ]; do
  case "$1" in
    --to-team) TO_TEAM=1 ;;
    --inbox) INBOX=1 ;;
    -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
    -*) echo "Unknown option: $1" >&2; exit 2 ;;
    *) FILES+=("$1") ;;
  esac
  shift
done

open_file() {
  local path="$1"
  echo "Shared: $path"
  if [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ]; then
    if command -v xdg-open >/dev/null 2>&1; then
      xdg-open "file://$path" >/dev/null 2>&1 &
      echo "Opened for you."
      return 0
    fi
  fi
  echo "No desktop viewer found. Open the path above yourself."
}

if [ "$INBOX" = "1" ]; then
  mkdir -p "$SHARE_DIR"
  ABS="$(cd "$SHARE_DIR" && pwd)"
  echo "Inbox: $ABS"
  echo "Drop images or documents here. Then tell the team to read them."
  open_file "$ABS"
  exit 0
fi

if [ "${#FILES[@]}" -eq 0 ]; then
  echo "Usage: share.sh <file...>" >&2
  echo "       share.sh --to-team <file...>" >&2
  echo "       share.sh --inbox" >&2
  exit 2
fi

if [ "$TO_TEAM" = "1" ]; then
  mkdir -p "$SHARE_DIR"
  ABS_DIR="$(cd "$SHARE_DIR" && pwd)"
  for f in "${FILES[@]}"; do
    if [ ! -f "$f" ]; then
      echo "Not found or not a file: $f" >&2
      exit 1
    fi
    base="$(basename "$f")"
    dest="$ABS_DIR/$base"
    if [ -e "$dest" ]; then
      stem="${base%.*}"
      ext=""
      [ "$stem" != "$base" ] && ext=".${base##*.}"
      n=1
      while [ -e "$ABS_DIR/${stem}-$n$ext" ]; do n=$((n + 1)); done
      dest="$ABS_DIR/${stem}-$n$ext"
    fi
    cp -p "$f" "$dest"
    echo "To team: $dest"
  done
  echo "The team can now read these files in $ABS_DIR."
  exit 0
fi

for f in "${FILES[@]}"; do
  if [ ! -f "$f" ]; then
    echo "Not found or not a file: $f" >&2
    exit 1
  fi
  abs="$(cd "$(dirname "$f")" && pwd)/$(basename "$f")"
  open_file "$abs"
done
