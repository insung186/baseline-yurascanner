#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "usage: $0 <setup|admin|login|site> <halo-status.json> [extra yurascanner args...]" >&2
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
PREWARM_ASSETS="${YURA_PREWARM_ASSETS:-0}"
PREWARM_CONCURRENCY="${YURA_PREWARM_CONCURRENCY:-4}"
PREWARM_CURL_TIMEOUT="${YURA_PREWARM_CURL_TIMEOUT:-120}"
PHASE="${YURA_PHASE:-smoke}"
DIST_DIR="$WORKSPACE_DIR/fcrawler_repos/halo/codebase/halo/ui/build/dist"

DEFAULT_USERNAME=""
DEFAULT_PASSWORD=""

case "$ROLE" in
  setup)
    URL_FIELDS=("setup_url" "app_url" "url")
    DEFAULT_START_PATH=""
    DEFAULT_SMOKE_TASK="Verify that the Halo setup entry is reachable and then stop."
    ;;
  admin)
    URL_FIELDS=("admin_url" "app_url" "url")
    DEFAULT_START_PATH=""
    DEFAULT_USERNAME="admin"
    DEFAULT_PASSWORD="admin"
    export YURA_SKIP_BLACKWIDOW_EVENT_WRAPPER="${YURA_SKIP_BLACKWIDOW_EVENT_WRAPPER:-1}"
    DEFAULT_SMOKE_TASK="Open the Halo admin console dashboard and then stop."
    ;;
  login)
    URL_FIELDS=("login_url" "admin_url" "url")
    DEFAULT_START_PATH=""
    DEFAULT_USERNAME="admin"
    DEFAULT_PASSWORD="admin"
    DEFAULT_SMOKE_TASK="Log in to Halo with the prepared administrator and then stop."
    ;;
  site)
    URL_FIELDS=("app_url" "url")
    DEFAULT_START_PATH="/"
    DEFAULT_SMOKE_TASK="Open the Halo public site entry and then stop."
    ;;
  *)
    usage
    ;;
esac

START_PATH="${YURA_START_PATH:-$DEFAULT_START_PATH}"
USERNAME="${YURA_USERNAME:-$DEFAULT_USERNAME}"
PASSWORD="${YURA_PASSWORD:-$DEFAULT_PASSWORD}"
if [ "${YURA_NO_LOGIN:-0}" = "1" ]; then
  USERNAME=""
  PASSWORD=""
fi

if [ ! -x "$NODE_HOME/bin/node" ]; then
  echo "missing Node 18 runtime: $NODE_HOME/bin/node" >&2
  exit 1
fi

if [ ! -x "$CHROME_BIN" ]; then
  echo "missing Chrome executable: $CHROME_BIN" >&2
  exit 1
fi

if [ ! -f "$STATUS_JSON" ]; then
  echo "missing Halo status file: $STATUS_JSON" >&2
  exit 1
fi

if { [ -n "$USERNAME" ] && [ -z "$PASSWORD" ]; } || { [ -z "$USERNAME" ] && [ -n "$PASSWORD" ]; }; then
  echo "set both YURA_USERNAME and YURA_PASSWORD, or set YURA_NO_LOGIN=1" >&2
  exit 1
fi

if [ -z "${OPENAI_API_KEY:-${YURA_API_KEY:-${MINIMAX_API_KEY:-}}}" ] && [ -z "${YURA_MANUAL:-}" ]; then
  echo "set OPENAI_API_KEY, YURA_API_KEY, or MINIMAX_API_KEY before running the LLM scan" >&2
  exit 1
fi

export PATH="$NODE_HOME/bin:$PATH"
export PUPPETEER_EXECUTABLE_PATH="$CHROME_BIN"
export OPENAI_API_KEY="${OPENAI_API_KEY:-${YURA_API_KEY:-${MINIMAX_API_KEY:-}}}"

if [[ "${MODEL,,}" == *minimax* ]]; then
  export YURA_REASONING_SPLIT="${YURA_REASONING_SPLIT:-true}"
else
  export YURA_REASONING_SPLIT="${YURA_REASONING_SPLIT:-false}"
fi

RUN_ID="$(node -e "const fs=require('fs'); const path=require('path'); const statusPath=process.argv[1]; let value=path.basename(path.dirname(statusPath)); try { const status=JSON.parse(fs.readFileSync(statusPath, 'utf8')); value=status.run_id || status.requested_run_id || value; } catch (_) {} value=String(value || 'run').toLowerCase().replace(/[^a-z0-9_.-]+/g, '_'); console.log(value || 'run');" "$STATUS_JSON")"
PHASE="$(printf '%s' "$PHASE" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9_.-]/_/g')"
RUN_TS="$(date -u +%Y%m%dT%H%M%SZ)"
OUTPUT_ROOT="${YURA_OUTPUT_ROOT:-$ROOT_DIR/output/runs}"
if [[ "$OUTPUT_ROOT" != /* ]]; then
  OUTPUT_ROOT="$ROOT_DIR/$OUTPUT_ROOT"
fi
if [ -z "${YURA_OUTPUT_DIR:-}" ]; then
  YURA_OUTPUT_DIR="$OUTPUT_ROOT/halo-${RUN_ID}-${ROLE}-${PHASE}-${RUN_TS}-$$"
elif [[ "$YURA_OUTPUT_DIR" != /* ]]; then
  YURA_OUTPUT_DIR="$ROOT_DIR/$YURA_OUTPUT_DIR"
fi
export YURA_OUTPUT_DIR
mkdir -p "$YURA_OUTPUT_DIR"
echo "[INFO] YuraScanner output dir: $YURA_OUTPUT_DIR"

read_status_field() {
  node -e "const fs=require('fs'); const status=JSON.parse(fs.readFileSync(process.argv[1], 'utf8')); const fields=process.argv.slice(2); const value=fields.map((field) => status[field]).find(Boolean); if (!value) process.exit(2); console.log(value);" "$STATUS_JSON" "$@"
}

apply_start_path() {
  node -e "const current=process.argv[1]; const path=process.argv[2]; if (!path || path === '-') { console.log(current); process.exit(0); } if (/^https?:\\/\\//i.test(path)) { console.log(path); process.exit(0); } const u = new URL(current); const noHash = current.split('#')[0]; if (path.startsWith('#')) { console.log(noHash.replace(/\\/*$/, '/') + path); } else if (path.startsWith('/')) { console.log(u.origin + path); } else { console.log(noHash.replace(/\\/*$/, '/') + path); }" "$1" "$2"
}

URL="$(read_status_field "${URL_FIELDS[@]}")"
if [ "$ROLE" = "site" ] && [ -z "${YURA_START_PATH:-}" ]; then
  URL="$(node -e "const u=new URL(process.argv[1]); console.log(u.origin + '/');" "$URL")"
else
  URL="$(apply_start_path "$URL" "$START_PATH")"
fi
echo "[INFO] Start URL: $URL"

prewarm_assets() {
  if [ "$PREWARM_ASSETS" = "0" ]; then
    return 0
  fi
  if [ ! -d "$DIST_DIR" ]; then
    echo "[WARN] Halo UI dist not found for prewarm: $DIST_DIR" >&2
    return 0
  fi
  if ! [[ "$PREWARM_CONCURRENCY" =~ ^[1-9][0-9]*$ ]]; then
    PREWARM_CONCURRENCY=4
  fi
  if ! [[ "$PREWARM_CURL_TIMEOUT" =~ ^[1-9][0-9]*$ ]]; then
    PREWARM_CURL_TIMEOUT=120
  fi

  local asset_base
  asset_base="$(node -e "const u=new URL(process.argv[1]); console.log(u.origin);" "$URL")"
  local asset_list="$YURA_OUTPUT_DIR/prewarm-${ROLE}-assets.txt"
  find "$DIST_DIR" -maxdepth 4 -type f \( -name '*.js' -o -name '*.css' \) -printf '%P\n' | sort >"$asset_list"
  local asset_count
  asset_count="$(wc -l <"$asset_list" | tr -d ' ')"
  if [ "$asset_count" = "0" ]; then
    return 0
  fi

  echo "[INFO] Prewarming $asset_count Halo UI assets through JS proxy..."
  if ! xargs -r -P "$PREWARM_CONCURRENCY" -I '{}' \
    sh -c 'curl --noproxy "*" --max-time "$2" -fsS -o /dev/null "$1/{}"' sh "$asset_base" "$PREWARM_CURL_TIMEOUT" <"$asset_list"; then
    echo "[WARN] Halo asset prewarm did not fully complete; continuing with the scan." >&2
  fi
}

prewarm_assets

if [ "${YURA_SMOKE_TASK:-0}" = "1" ] && [ -z "${YURA_TASKFILE:-}" ] && [ -z "${YURA_TASK:-}" ]; then
  YURA_TASKFILE="$YURA_OUTPUT_DIR/smoke-task.txt"
  printf '%s\n' "$DEFAULT_SMOKE_TASK" >"$YURA_TASKFILE"
fi

if [ -n "${YURA_TASK:-}" ] && [ -z "${YURA_TASKFILE:-}" ]; then
  YURA_TASKFILE="$YURA_OUTPUT_DIR/taskfile.txt"
  printf '%s\n' "$YURA_TASK" >"$YURA_TASKFILE"
fi

ARGS=(
  "$URL"
  --headless
  --model "$MODEL"
  --model-endpoint "$MODEL_ENDPOINT"
  --context-window "$CONTEXT_WINDOW"
  --timeout "$TIMEOUT_MINUTES"
  --output-dir "$YURA_OUTPUT_DIR"
)

if [ -n "$USERNAME" ]; then
  ARGS+=(--username "$USERNAME" --password "$PASSWORD")
fi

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
