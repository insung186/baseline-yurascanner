#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "usage: $0 <mogu-status.json> [extra yurascanner args...]" >&2
  exit 1
}

if [ "$#" -lt 1 ]; then
  usage
fi

STATUS_JSON="$1"
shift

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
PREWARM_ASSETS="${YURA_PREWARM_ASSETS:-1}"
PREWARM_CONCURRENCY="${YURA_PREWARM_CONCURRENCY:-4}"
PREWARM_CURL_TIMEOUT="${YURA_PREWARM_CURL_TIMEOUT:-120}"
REGISTER_USER="${YURA_REGISTER_USER:-1}"
USERNAME="${YURA_USERNAME:-userA}"
PASSWORD="${YURA_PASSWORD:-user123456}"
NICKNAME="${YURA_NICKNAME:-$USERNAME}"
if [[ "${MODEL,,}" == *minimax* ]]; then
  export YURA_REASONING_SPLIT="${YURA_REASONING_SPLIT:-true}"
else
  export YURA_REASONING_SPLIT="${YURA_REASONING_SPLIT:-false}"
fi
export YURA_LOGIN_TRIGGER_WAIT_MS="${YURA_LOGIN_TRIGGER_WAIT_MS:-30000}"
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
  echo "missing mogu status file: $STATUS_JSON" >&2
  exit 1
fi

if [ -z "${OPENAI_API_KEY:-${YURA_API_KEY:-${MINIMAX_API_KEY:-}}}" ] && [ -z "${YURA_MANUAL:-}" ]; then
  echo "set OPENAI_API_KEY, YURA_API_KEY, or MINIMAX_API_KEY before running the LLM scan" >&2
  exit 1
fi

export PATH="$NODE_HOME/bin:$PATH"
export PUPPETEER_EXECUTABLE_PATH="$CHROME_BIN"
export OPENAI_API_KEY="${OPENAI_API_KEY:-${YURA_API_KEY:-${MINIMAX_API_KEY:-}}}"

RUN_ID="$(node -e "const fs=require('fs'); const path=require('path'); const statusPath=process.argv[1]; let value=path.basename(path.dirname(statusPath)); try { const status=JSON.parse(fs.readFileSync(statusPath, 'utf8')); value=status.run_id || status.requested_run_id || value; } catch (_) {} value=String(value || 'run').toLowerCase().replace(/[^a-z0-9_.-]+/g, '_'); console.log(value || 'run');" "$STATUS_JSON")"
RUN_TS="$(date -u +%Y%m%dT%H%M%SZ)"
OUTPUT_ROOT="${YURA_OUTPUT_ROOT:-$ROOT_DIR/output/runs}"
if [[ "$OUTPUT_ROOT" != /* ]]; then
  OUTPUT_ROOT="$ROOT_DIR/$OUTPUT_ROOT"
fi
if [ -z "${YURA_OUTPUT_DIR:-}" ]; then
  YURA_OUTPUT_DIR="$OUTPUT_ROOT/mogu-${RUN_ID}-web-${RUN_TS}-$$"
elif [[ "$YURA_OUTPUT_DIR" != /* ]]; then
  YURA_OUTPUT_DIR="$ROOT_DIR/$YURA_OUTPUT_DIR"
fi
export YURA_OUTPUT_DIR
mkdir -p "$YURA_OUTPUT_DIR"
echo "[INFO] YuraScanner output dir: $YURA_OUTPUT_DIR"

read_status_field() {
  node -e "const fs=require('fs'); const status=JSON.parse(fs.readFileSync(process.argv[1], 'utf8')); const fields=process.argv.slice(2); const value=fields.map((field) => status[field]).find(Boolean); if (!value) process.exit(2); console.log(value);" "$STATUS_JSON" "$@"
}

URL="$(read_status_field url)"
RAW_URL="$(read_status_field raw_url url)"
if [[ "$URL" != *"#"* ]]; then
  URL="${URL%/}/#/"
fi
echo "[INFO] Start URL: $URL"

strip_hash_url() {
  local value="$1"
  value="${value%%#*}"
  printf '%s\n' "${value%/}"
}

RAW_BASE="$(strip_hash_url "$RAW_URL")"

ensure_mogu_user() {
  if [ "$REGISTER_USER" = "0" ]; then
    echo "[INFO] Skipping mogu user registration because YURA_REGISTER_USER=0"
    return 0
  fi

  local register_url="$RAW_BASE/mogu-web/login/register"
  local payload
  payload="$(node -e "console.log(JSON.stringify({userName: process.argv[1], passWord: process.argv[2], nickName: process.argv[3]}))" "$USERNAME" "$PASSWORD" "$NICKNAME")"

  echo "[INFO] Ensuring mogu test user exists: $USERNAME"
  local response=""
  for _ in $(seq 1 60); do
    response="$(curl --noproxy '*' -sS -H 'Content-Type: application/json' -X POST "$register_url" -d "$payload" 2>/dev/null || true)"
    if [[ "$response" == *'"code":"success"'* ]] || [[ "$response" == *'已被注册'* ]] || [[ "$response" == *'already'* ]]; then
      echo "[INFO] mogu test user is ready."
      return 0
    fi
    sleep 2
  done

  echo "[WARN] Could not confirm mogu user registration; last response: $response" >&2
}

prewarm_assets() {
  if [ "$PREWARM_ASSETS" = "0" ]; then
    return 0
  fi
  if ! [[ "$PREWARM_CONCURRENCY" =~ ^[1-9][0-9]*$ ]]; then
    PREWARM_CONCURRENCY=4
  fi
  if ! [[ "$PREWARM_CURL_TIMEOUT" =~ ^[1-9][0-9]*$ ]]; then
    PREWARM_CURL_TIMEOUT=120
  fi

  local dist_dir="$WORKSPACE_DIR/fcrawler_repos/mogu/codebase/mogu_blog_v2/vue_mogu_web/dist"
  if [ ! -d "$dist_dir" ]; then
    echo "[WARN] mogu frontend dist not found for prewarm: $dist_dir" >&2
    return 0
  fi

  local page_base
  page_base="$(strip_hash_url "$URL")"
  local asset_list="$YURA_OUTPUT_DIR/prewarm-web-assets.txt"
  find "$dist_dir" -maxdepth 3 -type f \( -name '*.js' -o -name '*.css' \) -printf '%P\n' | sort >"$asset_list"
  local asset_count
  asset_count="$(wc -l <"$asset_list" | tr -d ' ')"
  if [ "$asset_count" = "0" ]; then
    return 0
  fi

  echo "[INFO] Prewarming $asset_count mogu frontend assets through JS proxy..."
  if ! xargs -r -P "$PREWARM_CONCURRENCY" -I '{}' \
    sh -c 'curl --noproxy "*" --max-time "$2" -fsS -o /dev/null "$1/{}"' sh "$page_base" "$PREWARM_CURL_TIMEOUT" <"$asset_list"; then
    echo "[WARN] mogu asset prewarm did not fully complete; continuing with the scan." >&2
  fi
}

ensure_mogu_user
prewarm_assets

ARGS=(
  "$URL"
  --username "$USERNAME"
  --password "$PASSWORD"
  --headless
  --screenshot
  --model "$MODEL"
  --model-endpoint "$MODEL_ENDPOINT"
  --context-window "$CONTEXT_WINDOW"
  --timeout "$TIMEOUT_MINUTES"
  --output-dir "$YURA_OUTPUT_DIR"
)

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
