#!/usr/bin/env bash
# One-command installer and first-run setup for the AIDevTool team.
# Usage: ./install.sh [--no-start] [--prefix DIR] [--model PATH] [--no-download]
# Installs to ~/.local/share/aidevtool, creates the `aidev` launcher in
# ~/.local/bin, checks the Abacus API key, then starts the team.
set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PREFIX="${HOME}/.local/share/aidevtool"
NO_START=0
MODEL_ARG=""
NO_DOWNLOAD=0

while [ "$#" -gt 0 ]; do
  case "$1" in
    --no-start) NO_START=1 ;;
    --prefix) shift; PREFIX="${1:?--prefix needs a directory}" ;;
    --model) shift; MODEL_ARG="${1:?--model needs a path}" ;;
    --no-download) NO_DOWNLOAD=1 ;;
    -h|--help) sed -n '2,7p' "$0"; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

MODEL_DEFAULT="$HOME/llm/models/qwen3-14b-rootmonster/qwen3-14b-abliterated-Q5_K_M.gguf"
MODEL_URL="https://huggingface.co/bartowski/huihui-ai_Qwen3-14B-abliterated-GGUF/resolve/main/huihui-ai_Qwen3-14B-abliterated-Q5_K_M.gguf"
MODEL_NAME="qwen3-14b-abliterated-Q5_K_M.gguf"
APP_DIR="$PREFIX"
BIN_DIR="$APP_DIR/bin"
LIB_DIR="$APP_DIR/lib"
APOGEE_HOME="$APP_DIR/apogee-home"

echo "Installing AIDevTool to $APP_DIR ..."
mkdir -p "$APP_DIR" "$BIN_DIR" "$LIB_DIR" "$APOGEE_HOME" "$APOGEE_HOME/skills" "$APOGEE_HOME/schemes"
chmod 700 "$APOGEE_HOME"

# Copy app files. Keep bin/, lib/, apogee-home/ and other data in place.
for f in start-team.sh start-llama.sh aidev-cli.sh team-status.sh show-ui.sh share.sh setup.sh; do
  cp "$SRC_DIR/$f" "$APP_DIR/$f"
  chmod +x "$APP_DIR/$f"
done
for f in AGENTS.md COMMANDS.md README.md; do
  cp "$SRC_DIR/$f" "$APP_DIR/$f"
done
cp "$SRC_DIR/launcher.sh" "$APP_DIR/aidev"
chmod +x "$APP_DIR/aidev"
rm -rf "$APP_DIR/skills" "$APP_DIR/templates"
cp -r "$SRC_DIR/skills" "$APP_DIR/skills"
cp -r "$SRC_DIR/templates" "$APP_DIR/templates"
if [ -d "$SRC_DIR/schemes" ]; then
  mkdir -p "$APOGEE_HOME/schemes"
  cp "$SRC_DIR/schemes/"*.yaml "$APOGEE_HOME/schemes/" 2>/dev/null || true
fi

# Binaries: use the bundled copies when present, else the ones on this PC.
copy_bin() {
  local name="$1" src
  if [ -x "$SRC_DIR/bundle/bin/$name" ]; then
    src="$SRC_DIR/bundle/bin/$name"
  elif command -v "$name" >/dev/null 2>&1; then
    src="$(command -v "$name")"
  else
    return 1
  fi
  if [ "$(cd "$(dirname "$src")" && pwd)/$(basename "$src")" != "$BIN_DIR/$name" ]; then
    cp "$src" "$BIN_DIR/$name"
  fi
  chmod +x "$BIN_DIR/$name"
}

if copy_bin apogee; then
  echo "apogee: $BIN_DIR/apogee"
else
  echo "apogee was not found. Put the apogee binary in bundle/bin/ or on PATH." >&2
  exit 1
fi

if copy_bin llama-server; then
  echo "llama-server: $BIN_DIR/llama-server"
  if [ -d "$SRC_DIR/bundle/lib" ]; then
    cp -a "$SRC_DIR/bundle/lib/." "$LIB_DIR/"
  else
    for lib in $(ldd "$BIN_DIR/llama-server" 2>/dev/null | awk '{print $3}' | grep -E '/lib(llama|ggml|mtmd)'); do
      [ -f "$lib" ] && cp -a "$lib" "$LIB_DIR/"
    done
  fi
else
  echo "Warning: llama-server was not found. The local lane needs it." >&2
fi

# Local model: use the given path, a bundled model, the existing file, or download.
MODEL="$MODEL_ARG"
if [ -z "$MODEL" ] && [ -n "$(ls "$SRC_DIR"/model/*.gguf 2>/dev/null | head -1)" ]; then
  MODEL="$(ls "$SRC_DIR"/model/*.gguf | head -1)"
fi
if [ -z "$MODEL" ] && [ -f "$MODEL_DEFAULT" ]; then
  MODEL="$MODEL_DEFAULT"
fi
if [ -z "$MODEL" ]; then
  MODEL="$APP_DIR/model/$MODEL_NAME"
fi
if [ ! -f "$MODEL" ] && [ "$NO_DOWNLOAD" = "0" ]; then
  echo "Local model not found. Downloading about 9.8 GB to $MODEL ..."
  mkdir -p "$(dirname "$MODEL")"
  if ! curl -fL --retry 2 -C - -o "$MODEL.part" "$MODEL_URL"; then
    echo "Model download failed. Put a .gguf file in $SRC_DIR/model/ or pass --model PATH." >&2
    exit 1
  fi
  mv "$MODEL.part" "$MODEL"
fi
if [ -f "$MODEL" ]; then
  echo "model: $MODEL"
else
  echo "Warning: no local model found at $MODEL. The local lane needs a model file." >&2
fi
printf '%s\n' "$MODEL" > "$APP_DIR/model_path"

# apogee config for this app (kept separate from ~/.apogee).
if [ ! -f "$APOGEE_HOME/config.yaml" ]; then
  escaped="$(printf '%s' "$MODEL" | sed 's/[\\&|]/\\&/g')"
  sed "s|__MODEL_PATH__|$escaped|g" "$SRC_DIR/config.yaml.template" > "$APOGEE_HOME/config.yaml"
  echo "config: $APOGEE_HOME/config.yaml"
else
  echo "config kept: $APOGEE_HOME/config.yaml"
fi

# Launcher on PATH.
LINK_DIR="$HOME/.local/bin"
mkdir -p "$LINK_DIR"
cat > "$LINK_DIR/aidev" <<EOF
#!/usr/bin/env bash
exec "$APP_DIR/aidev" "\$@"
EOF
chmod +x "$LINK_DIR/aidev"
echo "launcher: $LINK_DIR/aidev"
if [ -f "$HOME/.bashrc" ] && ! grep -q '\.local/bin' "$HOME/.bashrc"; then
  printf '\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "$HOME/.bashrc"
  echo "Added ~/.local/bin to PATH in ~/.bashrc (open a new terminal)."
fi

# First-run setup for the Abacus API key.
CRED_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/aidevtool/credentials"
if [ ! -s "$CRED_FILE" ] || [ -n "${ABACUS_API_KEY:-}" ]; then
  "$APP_DIR/setup.sh"
fi

echo
echo "AIDevTool is ready. Start a project with:"
echo "  cd ~/path/to/project && aidev"
echo "Or start it on a folder: aidev ~/path/to/project"
echo "Command summary: $APP_DIR/COMMANDS.md"

if [ "$NO_START" = "0" ]; then
  exec "$APP_DIR/aidev"
fi
