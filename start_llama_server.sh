#!/usr/bin/env bash
# =============================================================================
# start_llama_server.sh
# Starts llama-server in the background, suitable as an MCP/OpenAI-compatible
# model endpoint for Claude Code.
#
# Usage:
#   ./start_llama_server.sh [MODEL_PATH]
#
# Arguments:
#   MODEL_PATH  (optional) Path to the GGUF model file.
#               Defaults to the built-in default below.
#
# Examples:
#   ./start_llama_server.sh
#   ./start_llama_server.sh /path/to/my-model.gguf
# =============================================================================

set -euo pipefail

# ---------------------------------------------------------------------------
# Configuration - edit these defaults to suit your environment
# ---------------------------------------------------------------------------
DEFAULT_MODEL="llm/unsloth/Qwen3.5-35B-A3B-GGUF/Qwen3.5-35B-A3B-Q4_K_M.gguf"
ALIAS="Qwen3.5-35B-A3B"
PORT=8000
CTX_SIZE=65536
BATCH_SIZE=4096
UBATCH_SIZE=1024
TEMP=0.6
TOP_P=0.95
TOP_K=20
MIN_P=0.00
CACHE_TYPE_K="q8_0"
CACHE_TYPE_V="q8_0"
FLASH_ATTN="on"

LOG_FILE="/tmp/llama-server.log"
PID_FILE="/tmp/llama-server.pid"
# ---------------------------------------------------------------------------

# --- Resolve model path -----------------------------------------------------
MODEL="${1:-$DEFAULT_MODEL}"

if [[ ! -f "$MODEL" ]]; then
  echo "[ERROR] Model file not found: $MODEL" >&2
  exit 1
fi

# --- Check for existing instance --------------------------------------------
if [[ -f "$PID_FILE" ]]; then
  OLD_PID=$(cat "$PID_FILE")
  if kill -0 "$OLD_PID" 2>/dev/null; then
    echo "[INFO] llama-server is already running (PID $OLD_PID)."
    echo "       Stop it first with:  kill $OLD_PID"
    exit 0
  else
    echo "[INFO] Stale PID file found - removing."
    rm -f "$PID_FILE"
  fi
fi

# --- Check that llama-server is available -----------------------------------
if ! command -v llama-server &>/dev/null; then
  echo "[ERROR] 'llama-server' not found in PATH." >&2
  exit 1
fi

# --- Launch -----------------------------------------------------------------
echo "[INFO] Starting llama-server..."
echo "[INFO]   Model : $MODEL"
echo "[INFO]   Alias : $ALIAS"
echo "[INFO]   Port  : $PORT"
echo "[INFO]   Log   : $LOG_FILE"

nohup llama-server \
  -m "$MODEL" \
  --alias "$ALIAS" \
  --port "$PORT" \
  --jinja \
  --kv-unified \
  --cache-type-k "$CACHE_TYPE_K" \
  --cache-type-v "$CACHE_TYPE_V" \
  --flash-attn "$FLASH_ATTN" \
  --batch-size "$BATCH_SIZE" \
  --ubatch-size "$UBATCH_SIZE" \
  --ctx-size "$CTX_SIZE" \
  --temp "$TEMP" \
  --top-p "$TOP_P" \
  --top-k "$TOP_K" \
  --min-p "$MIN_P" \
  --metrics \
  >"$LOG_FILE" 2>&1 &

SERVER_PID=$!
echo "$SERVER_PID" > "$PID_FILE"
echo "[INFO] llama-server started (PID $SERVER_PID)."

# --- Wait for the server to be ready ----------------------------------------
echo -n "[INFO] Waiting for server to be ready on port $PORT"
MAX_WAIT=300  # 5 minutes - large models take time to load
ELAPSED=0
until curl -sf "http://127.0.0.1:$PORT/health" >/dev/null 2>&1; do
  if (( ELAPSED >= MAX_WAIT )); then
    echo ""
    echo "[ERROR] Server did not become ready within ${MAX_WAIT}s." >&2
    echo "        Check logs: $LOG_FILE" >&2
    exit 1
  fi
  sleep 5
  (( ELAPSED += 5 ))
  echo -n " ${ELAPSED}s..."
done
echo " ready!"

# --- Summary ----------------------------------------------------------------
cat <<EOF

[OK] llama-server is running.
     Base URL : http://127.0.0.1:$PORT
     OpenAI API: http://127.0.0.1:$PORT/v1
     PID file : $PID_FILE
     Log file : $LOG_FILE

Claude Code configuration (~/.claude.json or CLAUDE_CODE_LLMCONFIG):
  {
    "type": "openai",
    "baseURL": "http://127.0.0.1:$PORT/v1",
    "model": "$ALIAS"
  }

To stop the server:
  kill \$(cat $PID_FILE) && rm -f $PID_FILE
EOF
