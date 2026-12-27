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
if [ -z "${LLAMA_SERVER_BIN:-}" ] && [ -x "$TOOL_DIR/bin/llama-server" ]; then
  LLAMA_SERVER_BIN="$TOOL_DIR/bin/llama-server"
else
  LLAMA_SERVER_BIN="${LLAMA_SERVER_BIN:-llama-server}"
fi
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
    --cache-ram 0
    --parallel 1 --jinja --reasoning-format deepseek
    --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0 --repeat-penalty 1.0
    --load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU
    --offline --host "$HOST" --port "$PORT"
  )
  # Qwen4-35B-A3B on a 16 GB Vulkan GPU with 30 GB system RAM.
  # Keep 22 layers of experts in RAM; keep the n-gram table on disk.
  ARGS=(-dev Vulkan0 -ngl 99 -fit off -fa on --n-cpu-moe 22
        -t 8 -tb 8 -b 512 -ub 256 "${ARGS[@]}")
  MTP_FILE="$(dirname "$MODEL")/mtp-Qwen4-35B-A3B-Q4_0.gguf"
  if [ -f "$MTP_FILE" ]; then
    ARGS+=(--spec-type draft-mtp --spec-draft-n-max 2 -md "$MTP_FILE")
  fi
fi

mkdir -p "$(dirname "$LOG_FILE")"
echo "Starting llama-server (workstation lane)..."
# Use the system llama.cpp libraries: the CPU backend plugins in
# /usr/lib/ggml must match them. The bundled libggml is older.
setsid env -u LD_LIBRARY_PATH "$LLAMA_SERVER_BIN" -m "$MODEL" "${ARGS[@]}" >"$LOG_FILE" 2>&1 </dev/null &
SERVER_PID=$!
for _ in $(seq 1 180); do
  curl -fsS -m 2 "$ENDPOINT/v1/models" >/dev/null 2>&1 && break
  if ! kill -0 "$SERVER_PID" 2>/dev/null; then break; fi
  sleep 1
done
if ! curl -fsS -m 2 "$ENDPOINT/v1/models" >/dev/null 2>&1; then
  echo "llama-server did not start. See $LOG_FILE" >&2
  exit 1
fi
echo "llama-server is up on $ENDPOINT"
