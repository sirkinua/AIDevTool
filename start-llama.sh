#!/usr/bin/env bash
# Make sure the local llama-server (workstation lane) is running.
# Exit 0 when the endpoint answers, or when the local lane is unusable
# (with a warning). Exit 1 when the server was started but did not come up.
set -euo pipefail

TOOL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LLAMA_SERVER_BIN="${LLAMA_SERVER_BIN:-llama-server}"
MODEL="${AIDEV_MODEL:-}"
if [ -z "$MODEL" ] && [ -f "$TOOL_DIR/model_path" ]; then
  MODEL="$(head -n 1 "$TOOL_DIR/model_path" | tr -d '\r\n')"
fi
if [ -z "$MODEL" ]; then
  MODEL="$HOME/llm/models/qwen3-14b-rootmonster/qwen3-14b-abliterated-Q5_K_M.gguf"
fi
ENDPOINT="http://127.0.0.1:8080"

if curl -fsS -m 2 "$ENDPOINT/v1/models" >/dev/null 2>&1; then
  exit 0
fi

if ! command -v "$LLAMA_SERVER_BIN" >/dev/null 2>&1; then
  echo "Warning: llama-server not found. The local lane will not start." >&2
  exit 0
fi
if [ ! -f "$MODEL" ]; then
  echo "Warning: local model not found at $MODEL. The local lane will not start." >&2
  exit 0
fi

echo "Starting llama-server (workstation lane)..."
nohup "$LLAMA_SERVER_BIN" -m "$MODEL" \
  -dev Vulkan0 -ngl 99 -fa on -c 32768 \
  --cache-type-k q8_0 --cache-type-v q8_0 \
  --parallel 1 --jinja --reasoning-format deepseek \
  --temp 0.6 --top-p 0.95 --top-k 20 --min-p 0 --repeat-penalty 1.05 \
  --offline --host 127.0.0.1 --port 8080 >/tmp/llama-server.log 2>&1 &
for _ in $(seq 1 60); do
  curl -fsS -m 2 "$ENDPOINT/v1/models" >/dev/null 2>&1 && break
  sleep 1
done
if ! curl -fsS -m 2 "$ENDPOINT/v1/models" >/dev/null 2>&1; then
  echo "llama-server did not start. See /tmp/llama-server.log" >&2
  exit 1
fi
echo "llama-server is up on $ENDPOINT"
