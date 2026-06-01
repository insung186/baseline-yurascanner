#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "usage: $0 <public|share|admin> <zfile-status.json> [extra yurascanner args...]" >&2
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
TARGET_DIR="${YURA_ZFILE_TARGET_DIR:-$WORKSPACE_DIR/fcrawler_repos/ZFile}"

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
PREWARM_ASSETS="${YURA_PREWARM_ASSETS:-1}"
PREWARM_CONCURRENCY="${YURA_PREWARM_CONCURRENCY:-4}"
PREWARM_CURL_TIMEOUT="${YURA_PREWARM_CURL_TIMEOUT:-120}"
PREWARM_ENTRY_ONLY="${YURA_PREWARM_ENTRY_ONLY:-1}"
PREWARM_MAX_ASSETS="${YURA_PREWARM_MAX_ASSETS:-80}"
STATIC_DIR="${YURA_ZFILE_STATIC_DIR:-$TARGET_DIR/codebase/zfile-release/4.5.0/extracted/static}"
export YURA_LOGIN_XHR_TIMEOUT_MS="${YURA_LOGIN_XHR_TIMEOUT_MS:-90000}"
export YURA_LOGIN_WAIT_MS="${YURA_LOGIN_WAIT_MS:-20000}"
export YURA_POST_LOGIN_SETTLE_MS="${YURA_POST_LOGIN_SETTLE_MS:-5000}"

if [[ "${MODEL,,}" == *minimax* ]]; then
  export YURA_REASONING_SPLIT="${YURA_REASONING_SPLIT:-true}"
else
  export YURA_REASONING_SPLIT="${YURA_REASONING_SPLIT:-false}"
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
  echo "missing ZFile status file: $STATUS_JSON" >&2
  exit 1
fi

if [ -z "${OPENAI_API_KEY:-${YURA_API_KEY:-${MINIMAX_API_KEY:-}}}" ] && [ -z "${YURA_MANUAL:-}" ]; then
  echo "set OPENAI_API_KEY, YURA_API_KEY, or MINIMAX_API_KEY before running the LLM scan" >&2
  exit 1
fi

export PATH="$NODE_HOME/bin:$PATH"
export PUPPETEER_EXECUTABLE_PATH="$CHROME_BIN"
export OPENAI_API_KEY="${OPENAI_API_KEY:-${YURA_API_KEY:-${MINIMAX_API_KEY:-}}}"
export NO_PROXY="${NO_PROXY:-localhost,127.0.0.1,::1}"

read_status_field() {
  node -e "const fs=require('fs'); const status=JSON.parse(fs.readFileSync(process.argv[1], 'utf8')); const fields=process.argv.slice(2); const value=fields.map((field) => status[field]).find(Boolean); if (!value) process.exit(2); console.log(value);" "$STATUS_JSON" "$@"
}

read_status_field_or_default() {
  node -e "const fs=require('fs'); const status=JSON.parse(fs.readFileSync(process.argv[1], 'utf8')); const fallback=process.argv[2]; const fields=process.argv.slice(3); const value=fields.map((field) => status[field]).find(Boolean); console.log(value || fallback);" "$STATUS_JSON" "$@"
}

RUN_ID="$(node -e "const fs=require('fs'); const path=require('path'); const statusPath=process.argv[1]; let value=path.basename(path.dirname(statusPath)); try { const status=JSON.parse(fs.readFileSync(statusPath, 'utf8')); value=status.run_id || status.requested_run_id || value; } catch (_) {} value=String(value || 'run').toLowerCase().replace(/[^a-z0-9_.-]+/g, '_'); console.log(value || 'run');" "$STATUS_JSON")"
PHASE="$(printf '%s' "$PHASE" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9_.-]/_/g')"
[ -n "$PHASE" ] || PHASE="smoke"
RUN_TS="$(date -u +%Y%m%dT%H%M%SZ)"
OUTPUT_ROOT="${YURA_OUTPUT_ROOT:-$ROOT_DIR/output/runs}"
if [[ "$OUTPUT_ROOT" != /* ]]; then
  OUTPUT_ROOT="$ROOT_DIR/$OUTPUT_ROOT"
fi
if [ -z "${YURA_OUTPUT_DIR:-}" ]; then
  YURA_OUTPUT_DIR="$OUTPUT_ROOT/zfile-${RUN_ID}-${ROLE}-${PHASE}-${RUN_TS}-$$"
elif [[ "$YURA_OUTPUT_DIR" != /* ]]; then
  YURA_OUTPUT_DIR="$ROOT_DIR/$YURA_OUTPUT_DIR"
fi
export YURA_OUTPUT_DIR
mkdir -p "$YURA_OUTPUT_DIR"
echo "[INFO] YuraScanner output dir: $YURA_OUTPUT_DIR"

USERNAME=""
PASSWORD=""
case "$ROLE" in
  public)
    URL="$(read_status_field url)"
    ;;
  share)
    URL="$(read_status_field share_url url)"
    ;;
  admin)
    URL="$(read_status_field login_url url)"
    USERNAME="${YURA_USERNAME:-$(read_status_field_or_default admin admin_username)}"
    PASSWORD="${YURA_PASSWORD:-$(read_status_field_or_default zfile123 admin_password)}"
    ;;
  *)
    usage
    ;;
esac
echo "[INFO] Start URL: $URL"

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
  if [ ! -d "$STATIC_DIR" ]; then
    echo "[WARN] ZFile static assets not found for prewarm: $STATIC_DIR" >&2
    return 0
  fi

  local origin
  origin="$(node -e "const u=new URL(process.argv[1]); console.log(u.origin);" "$URL")"
  local asset_list="$YURA_OUTPUT_DIR/prewarm-${ROLE}-assets.txt"
  if [ "$PREWARM_ENTRY_ONLY" = "1" ] && [ -f "$STATIC_DIR/index.html" ]; then
    node -e "const fs=require('fs'); const html=fs.readFileSync(process.argv[1], 'utf8'); const assets=[...html.matchAll(/\\b(?:src|href|data-src)=[\"']\\/([^\"']+\\.(?:js|css))[\"']/g)].map((m) => m[1]); console.log([...new Set(assets)].sort().join('\\n'));" "$STATIC_DIR/index.html" >"$asset_list"
  else
    find "$STATIC_DIR" -maxdepth 4 -type f \( -name '*.js' -o -name '*.css' \) -printf '%P\n' | sort >"$asset_list"
  fi
  if [[ "$PREWARM_MAX_ASSETS" =~ ^[1-9][0-9]*$ ]]; then
    head -n "$PREWARM_MAX_ASSETS" "$asset_list" >"$asset_list.limited"
    mv "$asset_list.limited" "$asset_list"
  fi
  local asset_count
  asset_count="$(wc -l <"$asset_list" | tr -d ' ')"
  if [ "$asset_count" = "0" ]; then
    return 0
  fi

  echo "[INFO] Prewarming $asset_count ZFile frontend assets through JS proxy..."
  if ! xargs -r -P "$PREWARM_CONCURRENCY" -I '{}' \
    sh -c 'curl --noproxy "*" --max-time "$2" -fsS -o /dev/null "$1/{}"' sh "$origin" "$PREWARM_CURL_TIMEOUT" <"$asset_list"; then
    echo "[WARN] ZFile asset prewarm did not fully complete; continuing with the scan." >&2
  fi
}

prewarm_assets

ARGS=(
  "$URL"
  --headless
  --model "$MODEL"
  --model-endpoint "$MODEL_ENDPOINT"
  --context-window "$CONTEXT_WINDOW"
  --timeout "$TIMEOUT_MINUTES"
  --output-dir "$YURA_OUTPUT_DIR"
)

if [ -n "$USERNAME" ] || [ -n "$PASSWORD" ]; then
  ARGS+=(--username "$USERNAME" --password "$PASSWORD")
fi

if [ "$SCREENSHOT" != "0" ]; then
  ARGS+=(--screenshot)
fi

if [ -n "${YURA_TASKFILE:-}" ]; then
  TASKFILE="$YURA_TASKFILE"
  if [[ "$TASKFILE" != /* ]]; then
    TASKFILE="$(pwd -P)/$TASKFILE"
  fi
  if [ ! -f "$TASKFILE" ]; then
    echo "missing task file: $TASKFILE" >&2
    exit 1
  fi
  ARGS+=(--taskfile "$TASKFILE")
elif [ -n "${YURA_TASK:-}" ]; then
  TASKFILE="$YURA_OUTPUT_DIR/taskfile.txt"
  printf '%s\n' "$YURA_TASK" >"$TASKFILE"
  ARGS+=(--taskfile "$TASKFILE")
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
