#!/usr/bin/env bash
# Make sure the local llama-server (workstation lane) is running.
# Exit 0 when the endpoint answers, or when the local lane is unusable
# (with a warning). Exit 1 when the server was started but did not come up.
#
# Environment:
#   AIDEV_MODEL       path to the .gguf model (else model_path file, else model/*.gguf)
#   AIDEV_ENDPOINT    endpoint to check and serve on (default http://127.0.0.1:8080)
#   AIDEV_LLAMA_ARGS  extra server arguments replacing the built-in defaults
#   AIDEV_LLAMA_LOG   log file (default ${XDG_STATE_HOME:-$HOME/.local/state}/aidevtool/llama-server.log)
set -euo pipefail

TOOL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LLAMA_SERVER_BIN="${LLAMA_SERVER_BIN:-llama-server}"
ENDPOINT="${AIDEV_ENDPOINT:-http://127.0.0.1:8080}"
PORT="${ENDPOINT##*:}"
HOST="${AIDEV_HOST:-127.0.0.1}"
LOG_FILE="${AIDEV_LLAMA_LOG:-${XDG_STATE_HOME:-$HOME/.local/state}/aidevtool/llama-server.log}"

MODEL="${AIDEV_MODEL:-}"
if [ -z "$MODEL" ] && [ -f "$TOOL_DIR/model_path" ]; then
  MODEL="$(head -n 1 "$TOOL_DIR/model_path" | tr -d '\r\n')"
fi
if [ -z "$MODEL" ]; then
  MODEL="$(ls "$TOOL_DIR"/model/*.gguf 2>/dev/null | head -1 || true)"
fi

if curl -fsS -m 2 "$ENDPOINT/v1/models" >/dev/null 2>&1; then
  exit 0
fi

if ! command -v "$LLAMA_SERVER_BIN" >/dev/null 2>&1; then
  echo "Warning: llama-server not found. The local lane will not start." >&2
  exit 0
fi
if [ -z "$MODEL" ] || [ ! -f "$MODEL" ]; then
  echo "Warning: local model not found${MODEL:+ at $MODEL}. Set AIDEV_MODEL, run ./install.sh --model PATH, or put a .gguf file in $TOOL_DIR/model/." >&2
  exit 0
fi

if [ -n "${AIDEV_LLAMA_ARGS:-}" ]; then
  read -r -a ARGS <<< "$AIDEV_LLAMA_ARGS"
else
  ARGS=(
    -c 32768
    --cache-type-k q8_0 --cache-type-v q8_0
    --parallel 1 --jinja --reasoning-format deepseek
    --temp 0.6 --top-p 0.95 --top-k 20 --min-p 0 --repeat-penalty 1.05
    --offline --host "$HOST" --port "$PORT"
  )
  # GPU offload defaults for a Vulkan device. Override with AIDEV_LLAMA_ARGS
  # on a PC with another backend (CUDA, ROCm, CPU only).
  ARGS=(-dev Vulkan0 -ngl 99 -fa on "${ARGS[@]}")
fi

mkdir -p "$(dirname "$LOG_FILE")"
echo "Starting llama-server (workstation lane)..."
nohup "$LLAMA_SERVER_BIN" -m "$MODEL" "${ARGS[@]}" >"$LOG_FILE" 2>&1 &
for _ in $(seq 1 60); do
  curl -fsS -m 2 "$ENDPOINT/v1/models" >/dev/null 2>&1 && break
  sleep 1
done
if ! curl -fsS -m 2 "$ENDPOINT/v1/models" >/dev/null 2>&1; then
  echo "llama-server did not start. See $LOG_FILE" >&2
  exit 1
fi
echo "llama-server is up on $ENDPOINT"
