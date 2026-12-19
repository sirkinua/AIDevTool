#!/usr/bin/env bash
# First-run setup: ask for the Abacus AI API key, check it, and save it.
# The key is stored with owner-only permissions, never in the app files.
# Usage: setup.sh
# Env: ABACUS_API_KEY (skip the prompt), AIDEV_SKIP_KEY_CHECK=1 (no network test)
set -uo pipefail

CRED_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/aidevtool"
CRED_FILE="$CRED_DIR/credentials"
POINTS_URL="https://apps.abacus.ai/api/_getOrganizationComputePoints"

validate_key() {
  local key="$1" code
  if [ "${AIDEV_SKIP_KEY_CHECK:-0}" = "1" ]; then
    return 0
  fi
  code="$(curl -sS -m 10 -o /dev/null -w '%{http_code}' \
    -H "Authorization: Bearer $key" "$POINTS_URL" 2>/dev/null || true)"
  [ "$code" = "200" ]
}

FROM_ENV=0
KEY="${ABACUS_API_KEY:-}"
[ -n "$KEY" ] && FROM_ENV=1

while [ -z "$KEY" ]; do
  if [ -t 0 ]; then
    printf 'Paste your Abacus AI API key (input is hidden): '
    IFS= read -rs KEY
    echo
  else
    echo "Abacus API key is not set. Run this in a terminal, or set ABACUS_API_KEY." >&2
    exit 1
  fi
done

while true; do
  if validate_key "$KEY"; then
    break
  fi
  echo "The Abacus API key was not accepted (or the network check failed)." >&2
  if [ "$FROM_ENV" = "1" ] || [ ! -t 0 ]; then
    exit 1
  fi
  printf 'Paste your Abacus AI API key again: '
  IFS= read -rs KEY
  echo
done

umask 077
mkdir -p "$CRED_DIR"
chmod 700 "$CRED_DIR"
printf '%s\n' "$KEY" > "$CRED_FILE"
chmod 600 "$CRED_FILE"
echo "Saved Abacus API key to $CRED_FILE"
