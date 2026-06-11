#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "usage: $0 <admin> <dataease-status.json> [extra yurascanner args...]" >&2
  exit 1
}

if [ "$#" -lt 2 ]; then
  usage
fi

ROLE="$1"
STATUS_JSON="$2"
shift 2

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
WORKSPACE_DIR="$(cd "$ROOT_DIR/../.." && pwd)"

if [ -f "$ROOT_DIR/.env" ]; then
  set -a
  # shellcheck disable=SC1091
  . "$ROOT_DIR/.env"
  set +a
fi

NODE_HOME="${NODE_HOME:-$WORKSPACE_DIR/.tools/node-v18.20.8-linux-x64}"
CHROME_BIN="${PUPPETEER_EXECUTABLE_PATH:-/usr/bin/google-chrome}"
MODEL="${YURA_MODEL:-deepseek-v4-pro}"
MODEL_ENDPOINT="${YURA_MODEL_ENDPOINT:-https://newapi.llzzaa.com/v1}"
CONTEXT_WINDOW="${YURA_CONTEXT_WINDOW:-32768}"
TIMEOUT_MINUTES="${YURA_TIMEOUT_MINUTES:-240}"
CRAWL_TIMEOUT_MINUTES="${YURA_CRAWL_TIMEOUT_MINUTES:-}"
SKIP_ATTACK="${YURA_SKIP_ATTACK:-0}"
SCREENSHOT="${YURA_SCREENSHOT:-1}"
PHASE="${YURA_PHASE:-smoke}"
START_ROUTE="${YURA_START_ROUTE:-#/login}"

case "$ROLE" in
  admin)
    USERNAME="${YURA_USERNAME:-admin}"
    PASSWORD="${YURA_PASSWORD:-DataEase@123456}"
    ;;
  *)
    usage
    ;;
esac

if [[ "${MODEL,,}" == *minimax* ]]; then
  export YURA_REASONING_SPLIT="${YURA_REASONING_SPLIT:-true}"
else
  export YURA_REASONING_SPLIT="${YURA_REASONING_SPLIT:-false}"
fi
export YURA_LOGIN_FORM_WAIT_MS="${YURA_LOGIN_FORM_WAIT_MS:-60000}"
export YURA_LOGIN_WAIT_MS="${YURA_LOGIN_WAIT_MS:-90000}"
export YURA_POST_LOGIN_SETTLE_MS="${YURA_POST_LOGIN_SETTLE_MS:-8000}"

if [ ! -x "$NODE_HOME/bin/node" ]; then
  echo "missing Node 18 runtime: $NODE_HOME/bin/node" >&2
  exit 1
fi

if [ ! -x "$CHROME_BIN" ]; then
  echo "missing Chrome executable: $CHROME_BIN" >&2
  exit 1
fi

if [ ! -f "$STATUS_JSON" ]; then
  echo "missing DataEase status file: $STATUS_JSON" >&2
  exit 1
fi

if [ -z "${OPENAI_API_KEY:-${YURA_API_KEY:-${MINIMAX_API_KEY:-}}}" ] && [ -z "${YURA_MANUAL:-}" ]; then
  echo "set OPENAI_API_KEY, YURA_API_KEY, or MINIMAX_API_KEY before running the LLM scan" >&2
  exit 1
fi

export PATH="$NODE_HOME/bin:$PATH"
export PUPPETEER_EXECUTABLE_PATH="$CHROME_BIN"
export OPENAI_API_KEY="${OPENAI_API_KEY:-${YURA_API_KEY:-${MINIMAX_API_KEY:-}}}"

if [ ! -d "$ROOT_DIR/node_modules" ] && [ -d "$WORKSPACE_DIR/baselines/yurascanner/node_modules" ]; then
  export NODE_PATH="${NODE_PATH:+$NODE_PATH:}$WORKSPACE_DIR/baselines/yurascanner/node_modules"
fi

RUN_ID="$(node -e "const fs=require('fs'); const path=require('path'); const statusPath=process.argv[1]; let value=path.basename(path.dirname(statusPath)); try { const status=JSON.parse(fs.readFileSync(statusPath, 'utf8')); value=status.run_id || status.requested_run_id || value; } catch (_) {} value=String(value || 'run').toLowerCase().replace(/[^a-z0-9_.-]+/g, '_'); console.log(value || 'run');" "$STATUS_JSON")"
RUN_TS="$(date -u +%Y%m%dT%H%M%SZ)"
OUTPUT_ROOT="${YURA_OUTPUT_ROOT:-$ROOT_DIR/output/runs}"
if [[ "$OUTPUT_ROOT" != /* ]]; then
  OUTPUT_ROOT="$ROOT_DIR/$OUTPUT_ROOT"
fi
if [ -z "${YURA_OUTPUT_DIR:-}" ]; then
  YURA_OUTPUT_DIR="$OUTPUT_ROOT/dataease-${RUN_ID}-${ROLE}-${PHASE}-${RUN_TS}-$$"
elif [[ "$YURA_OUTPUT_DIR" != /* ]]; then
  YURA_OUTPUT_DIR="$ROOT_DIR/$YURA_OUTPUT_DIR"
fi
export YURA_OUTPUT_DIR
mkdir -p "$YURA_OUTPUT_DIR"
echo "[INFO] YuraScanner output dir: $YURA_OUTPUT_DIR"

read_status_field() {
  node -e "const fs=require('fs'); const status=JSON.parse(fs.readFileSync(process.argv[1], 'utf8')); const fields=process.argv.slice(2); const value=fields.map((field) => status[field]).find(Boolean); if (!value) process.exit(2); console.log(value);" "$STATUS_JSON" "$@"
}

URL="$(read_status_field login_url app_url url)"
if [[ "$URL" != *"#"* ]] && [ -n "$START_ROUTE" ]; then
  case "$START_ROUTE" in
    \#*) URL="${URL%/}/${START_ROUTE}" ;;
    /*) URL="${URL%/}${START_ROUTE}" ;;
    *) URL="${URL%/}/#/${START_ROUTE#/}" ;;
  esac
fi
echo "[INFO] Start URL: $URL"

ARGS=(
  "$URL"
  --username "$USERNAME"
  --password "$PASSWORD"
  --headless
  --model "$MODEL"
  --model-endpoint "$MODEL_ENDPOINT"
  --context-window "$CONTEXT_WINDOW"
  --timeout "$TIMEOUT_MINUTES"
  --output-dir "$YURA_OUTPUT_DIR"
)

if [ "$SCREENSHOT" != "0" ]; then
  ARGS+=(--screenshot)
fi

if [ -n "${YURA_TASKFILE:-}" ]; then
  if [ ! -f "$YURA_TASKFILE" ]; then
    echo "missing task file: $YURA_TASKFILE" >&2
    exit 1
  fi
  ARGS+=(--taskfile "$YURA_TASKFILE")
else
  ARGS+=(--autotask)
fi

if [ -n "$CRAWL_TIMEOUT_MINUTES" ]; then
  ARGS+=(--crawl-timeout "$CRAWL_TIMEOUT_MINUTES")
fi

if [ "$SKIP_ATTACK" = "1" ]; then
  ARGS+=(--no-attack)
fi

if [ -n "${YURA_MANUAL:-}" ]; then
  ARGS+=(--manual)
fi

cd "$ROOT_DIR"
exec node src/main.js "${ARGS[@]}" "$@"
