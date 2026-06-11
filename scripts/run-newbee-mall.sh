#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "usage: $0 <app|admin> <newbee-mall-status.json> [extra yurascanner args...]" >&2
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
PREWARM_ASSETS="${YURA_PREWARM_ASSETS:-0}"
PREWARM_CONCURRENCY="${YURA_PREWARM_CONCURRENCY:-4}"
PREWARM_CURL_TIMEOUT="${YURA_PREWARM_CURL_TIMEOUT:-120}"
SMOKE_TASK="${YURA_SMOKE_TASK:-0}"

if [[ "${MODEL,,}" == *minimax* ]]; then
  export YURA_REASONING_SPLIT="${YURA_REASONING_SPLIT:-true}"
else
  export YURA_REASONING_SPLIT="${YURA_REASONING_SPLIT:-false}"
fi

case "$ROLE" in
  app)
    URL_FIELDS=("app_url" "url")
    START_HASH="${YURA_START_HASH:-#/home}"
    USERNAME="${YURA_USERNAME:-13700002703}"
    PASSWORD="${YURA_PASSWORD:-123456}"
    DIST_DIR="$WORKSPACE_DIR/fcrawler_repos/newbee-mall/codebase/newbee-mall-vue3-app/dist"
    SMOKE_TASK_TEXT="${YURA_TASK:-Open the storefront home page and stop.}"
    ;;
  admin)
    URL_FIELDS=("admin_url")
    # Starting at dashboard lets newbee-mall redirect to login first, then return to admin after login.
    START_HASH="${YURA_START_HASH:-#/dashboard}"
    USERNAME="${YURA_USERNAME:-admin}"
    PASSWORD="${YURA_PASSWORD:-123456}"
    DIST_DIR="$WORKSPACE_DIR/fcrawler_repos/newbee-mall/codebase/vue3-admin/dist"
    SMOKE_TASK_TEXT="${YURA_TASK:-Open the admin dashboard and stop.}"
    ;;
  *)
    usage
    ;;
esac

if [ ! -x "$NODE_HOME/bin/node" ]; then
  echo "missing Node 18 runtime: $NODE_HOME/bin/node" >&2
  exit 1
fi

if [ ! -x "$CHROME_BIN" ]; then
  echo "missing Chrome executable: $CHROME_BIN" >&2
  exit 1
fi

if [ ! -f "$STATUS_JSON" ]; then
  echo "missing newbee-mall status file: $STATUS_JSON" >&2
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
PHASE_ID="$(node -e "const value=String(process.argv[1] || 'run').toLowerCase().replace(/[^a-z0-9_.-]+/g, '_'); console.log(value || 'run');" "$PHASE")"
RUN_TS="$(date -u +%Y%m%dT%H%M%SZ)"
OUTPUT_ROOT="${YURA_OUTPUT_ROOT:-$ROOT_DIR/output/runs}"
if [[ "$OUTPUT_ROOT" != /* ]]; then
  OUTPUT_ROOT="$ROOT_DIR/$OUTPUT_ROOT"
fi
if [ -z "${YURA_OUTPUT_DIR:-}" ]; then
  YURA_OUTPUT_DIR="$OUTPUT_ROOT/newbee-mall-${RUN_ID}-${ROLE}-${PHASE_ID}-${RUN_TS}-$$"
elif [[ "$YURA_OUTPUT_DIR" != /* ]]; then
  YURA_OUTPUT_DIR="$ROOT_DIR/$YURA_OUTPUT_DIR"
fi
export YURA_OUTPUT_DIR
mkdir -p "$YURA_OUTPUT_DIR"
echo "[INFO] YuraScanner output dir: $YURA_OUTPUT_DIR"

read_status_field() {
  node -e "const fs=require('fs'); const status=JSON.parse(fs.readFileSync(process.argv[1], 'utf8')); const fields=process.argv.slice(2); const value=fields.map((field) => status[field]).find(Boolean); if (!value) process.exit(2); console.log(value);" "$STATUS_JSON" "$@"
}

URL="$(read_status_field "${URL_FIELDS[@]}")"
if [ -n "$START_HASH" ]; then
  URL="${URL%%#*}"
  URL="${URL%/}/$START_HASH"
fi
echo "[INFO] Start URL: $URL"

strip_hash_url() {
  local value="$1"
  value="${value%%#*}"
  printf '%s\n' "${value%/}"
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

  local dist_assets="$DIST_DIR/assets"
  if [ ! -d "$dist_assets" ]; then
    echo "[WARN] newbee-mall $ROLE assets not found for prewarm: $dist_assets" >&2
    return 0
  fi

  local page_base
  page_base="$(strip_hash_url "$URL")"
  local asset_list="$YURA_OUTPUT_DIR/prewarm-assets.txt"
  find "$dist_assets" -maxdepth 1 -type f \( -name '*.js' -o -name '*.css' \) -printf '%f\n' | sort >"$asset_list"
  local asset_count
  asset_count="$(wc -l <"$asset_list" | tr -d ' ')"
  if [ "$asset_count" = "0" ]; then
    return 0
  fi

  echo "[INFO] Prewarming $asset_count newbee-mall $ROLE frontend assets through JS proxy..."
  if ! xargs -r -P "$PREWARM_CONCURRENCY" -I '{}' \
    sh -c 'curl --noproxy "*" --max-time "$2" -fsS -o /dev/null "$1/assets/{}"' sh "$page_base" "$PREWARM_CURL_TIMEOUT" <"$asset_list"; then
    echo "[WARN] newbee-mall $ROLE asset prewarm did not fully complete; continuing with the scan." >&2
  fi
}

prewarm_assets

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
elif [ -n "${YURA_TASK:-}" ] || [ "$SMOKE_TASK" = "1" ]; then
  YURA_TASKFILE="$YURA_OUTPUT_DIR/newbee-mall-${ROLE}-tasks.txt"
  printf '%s\n' "$SMOKE_TASK_TEXT" >"$YURA_TASKFILE"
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
