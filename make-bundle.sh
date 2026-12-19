#!/usr/bin/env bash
# Refresh the bundled Linux binaries from this PC into bundle/.
# Usage: ./make-bundle.sh
set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$SRC_DIR/bundle/bin"
LIB_DIR="$SRC_DIR/bundle/lib"

for name in apogee llama-server; do
  if ! command -v "$name" >/dev/null 2>&1; then
    echo "Not found on PATH: $name" >&2
    exit 1
  fi
done

mkdir -p "$BIN_DIR" "$LIB_DIR"
cp "$(command -v apogee)" "$BIN_DIR/apogee"
cp "$(command -v llama-server)" "$BIN_DIR/llama-server"
chmod +x "$BIN_DIR/apogee" "$BIN_DIR/llama-server"

# Copy llama-server shared libraries, but keep the core C library from the host.
ldd "$BIN_DIR/llama-server" 2>/dev/null \
  | awk '{for (i = 1; i <= NF; i++) if ($i ~ /^\//) print $i}' \
  | grep -vE '/(libc|libm|libdl|libpthread|librt|ld-linux)[.-]' \
  | while IFS= read -r lib; do
      cp -L "$lib" "$LIB_DIR/"
    done

echo "Bundled in $SRC_DIR/bundle:"
ls -lh "$BIN_DIR" "$LIB_DIR"
