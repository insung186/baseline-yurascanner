#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "usage: $0 <admin> <jeecgboot-status.json> [extra yurascanner args...]" >&2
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
PHASE="${YURA_PHASE:-run}"
PRELOGIN="${YURA_JEECGBOOT_PRELOGIN:-1}"
TOKEN_LOGIN_TIMEOUT_MS="${YURA_JEECGBOOT_TOKEN_LOGIN_TIMEOUT_MS:-90000}"
KEEP_PROFILE="${YURA_JEECGBOOT_KEEP_PROFILE:-0}"
USERNAME="${YURA_USERNAME:-admin}"
PASSWORD="${YURA_PASSWORD:-123456}"

case "$ROLE" in
  admin) ;;
  *) usage ;;
esac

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
  echo "missing JeecgBoot status file: $STATUS_JSON" >&2
  exit 1
fi

if [ -z "${OPENAI_API_KEY:-${YURA_API_KEY:-${MINIMAX_API_KEY:-}}}" ] && [ -z "${YURA_MANUAL:-}" ]; then
  echo "set OPENAI_API_KEY, YURA_API_KEY, or MINIMAX_API_KEY before running the LLM scan" >&2
  exit 1
fi

export PATH="$NODE_HOME/bin:$PATH"
export OPENAI_API_KEY="${OPENAI_API_KEY:-${YURA_API_KEY:-${MINIMAX_API_KEY:-}}}"

read_status_field() {
  node -e "const fs=require('fs'); const status=JSON.parse(fs.readFileSync(process.argv[1], 'utf8')); const fields=process.argv.slice(2); const value=fields.map((field) => status[field]).find(Boolean); if (!value) process.exit(2); console.log(value);" "$STATUS_JSON" "$@"
}

RUN_ID="$(node -e "const fs=require('fs'); const path=require('path'); const statusPath=process.argv[1]; let value=path.basename(path.dirname(statusPath)); try { const status=JSON.parse(fs.readFileSync(statusPath, 'utf8')); value=status.run_id || status.requested_run_id || value; } catch (_) {} value=String(value || 'run').toLowerCase().replace(/[^a-z0-9_.-]+/g, '_'); console.log(value || 'run');" "$STATUS_JSON")"
RUN_TS="$(date -u +%Y%m%dT%H%M%SZ)"
OUTPUT_ROOT="${YURA_OUTPUT_ROOT:-$ROOT_DIR/output/runs}"
if [[ "$OUTPUT_ROOT" != /* ]]; then
  OUTPUT_ROOT="$ROOT_DIR/$OUTPUT_ROOT"
fi
if [ -z "${YURA_OUTPUT_DIR:-}" ]; then
  YURA_OUTPUT_DIR="$OUTPUT_ROOT/jeecgboot-${RUN_ID}-${ROLE}-${PHASE}-${RUN_TS}-$$"
elif [[ "$YURA_OUTPUT_DIR" != /* ]]; then
  YURA_OUTPUT_DIR="$ROOT_DIR/$YURA_OUTPUT_DIR"
fi
export YURA_OUTPUT_DIR
mkdir -p "$YURA_OUTPUT_DIR"
echo "[INFO] YuraScanner output dir: $YURA_OUTPUT_DIR"

FRONTEND_URL="$(read_status_field url)"
FRONTEND_BASE="${FRONTEND_URL%%#*}"
FRONTEND_BASE="${FRONTEND_BASE%/login}"
FRONTEND_BASE="${FRONTEND_BASE%/}"
DEFAULT_START_URL="$FRONTEND_BASE/dashboard/analysis"
START_URL="${YURA_START_URL:-$DEFAULT_START_URL}"
echo "[INFO] Start URL: $START_URL"

prelogin_with_token() {
  local api_base login_api login_payload login_response token token_url token_info profile_dir launcher

  api_base="$(read_status_field raw_api_url api_url)"
  login_api="${api_base%/}/sys/mLogin"
  login_payload="$(node -e "console.log(JSON.stringify({username: process.argv[1], password: process.argv[2]}))" "$USERNAME" "$PASSWORD")"

  echo "[INFO] Preparing JeecgBoot browser login state through raw API."
  login_response="$(curl --noproxy '*' -sS --max-time 30 -H 'Content-Type: application/json' -X POST "$login_api" -d "$login_payload")"
  token="$(node -e "const fs=require('fs'); const body=fs.readFileSync(0,'utf8'); let data; try { data=JSON.parse(body); } catch (error) { console.error('invalid mLogin JSON response'); process.exit(2); } if (!data.success || !data.result || !data.result.token) { console.error('mLogin did not return a token: ' + (data.message || data.code || 'unknown error')); process.exit(2); } console.log(data.result.token);" <<<"$login_response")"

  token_info="$(node -e "console.log(encodeURIComponent(process.env.YURA_JEECGBOOT_TOKEN_INFO || JSON.stringify({isLowApp: 1})))")"
  token_url="$FRONTEND_BASE/tokenLogin?loginToken=$(node -e "console.log(encodeURIComponent(process.argv[1]))" "$token")&info=$token_info"
  profile_dir="$YURA_OUTPUT_DIR/chrome-profile"
  launcher="$YURA_OUTPUT_DIR/chrome-with-jeecgboot-profile.sh"
  mkdir -p "$profile_dir"

  YURA_REAL_CHROME_BIN="$CHROME_BIN" "$NODE_HOME/bin/node" - "$token_url" "$START_URL" "$profile_dir" "$TOKEN_LOGIN_TIMEOUT_MS" <<'NODE'
const puppeteer = require('puppeteer');

(async () => {
  const [tokenUrl, startUrl, profileDir, timeoutValue] = process.argv.slice(2);
  const timeout = Number(timeoutValue) > 0 ? Number(timeoutValue) : 90000;
  const browser = await puppeteer.launch({
    headless: true,
    executablePath: process.env.YURA_REAL_CHROME_BIN,
    userDataDir: profileDir,
    args: ['--no-sandbox', '--disable-dev-shm-usage'],
    defaultViewport: { width: 1280, height: 800 }
  });
  const page = (await browser.pages())[0];

  await page.goto(tokenUrl, { waitUntil: 'domcontentloaded', timeout });
  await page.waitForFunction(() => {
    for (let i = 0; i < localStorage.length; i += 1) {
      const value = localStorage.getItem(localStorage.key(i)) || '';
      if (value.includes('TOKEN__') && value.includes('USER__INFO__')) {
        return true;
      }
    }
    return false;
  }, { timeout });

  await page.goto(startUrl, { waitUntil: 'domcontentloaded', timeout });
  await page.waitForFunction(() => {
    const path = window.location.pathname.toLowerCase();
    const text = document.body ? document.body.innerText : '';
    return !path.includes('login') && /管理员|系统管理|AI应用平台|首页/.test(text);
  }, { timeout });

  const state = await page.evaluate(() => ({
    href: window.location.href,
    title: document.title,
    text: (document.body && document.body.innerText || '').slice(0, 160).replace(/\s+/g, ' ').trim()
  }));
  console.log(`[INFO] JeecgBoot prelogin reached: ${state.href}`);
  console.log(`[INFO] JeecgBoot prelogin title: ${state.title}`);
  await browser.close();
})().catch((error) => {
  console.error('[ERROR] JeecgBoot prelogin failed:', error && error.message ? error.message : error);
  process.exit(1);
});
NODE

  {
    echo '#!/usr/bin/env bash'
    echo 'set -euo pipefail'
    printf 'REAL_CHROME=%q\n' "$CHROME_BIN"
    printf 'PROFILE_DIR=%q\n' "$profile_dir"
    cat <<'SH'
args=()
for arg in "$@"; do
  case "$arg" in
    --user-data-dir=*) ;;
    *) args+=("$arg") ;;
  esac
done
exec "$REAL_CHROME" --user-data-dir="$PROFILE_DIR" "${args[@]}"
SH
  } >"$launcher"
  chmod +x "$launcher"
  export PUPPETEER_EXECUTABLE_PATH="$launcher"
}

if [ "$PRELOGIN" = "1" ]; then
  prelogin_with_token
else
  export PUPPETEER_EXECUTABLE_PATH="$CHROME_BIN"
fi

ARGS=(
  "$START_URL"
  --headless
  --model "$MODEL"
  --model-endpoint "$MODEL_ENDPOINT"
  --context-window "$CONTEXT_WINDOW"
  --timeout "$TIMEOUT_MINUTES"
  --output-dir "$YURA_OUTPUT_DIR"
)

if [ "$PRELOGIN" != "1" ]; then
  ARGS+=(--username "$USERNAME" --password "$PASSWORD")
fi

if [ "$SCREENSHOT" = "1" ]; then
  ARGS+=(--screenshot)
fi

if [ -n "${YURA_TASKFILE:-}" ]; then
  if [ ! -f "$YURA_TASKFILE" ]; then
    echo "missing task file: $YURA_TASKFILE" >&2
    exit 1
  fi
  ARGS+=(--taskfile "$YURA_TASKFILE")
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
set +e
node src/main.js "${ARGS[@]}" "$@"
STATUS=$?
set -e

if [ "$KEEP_PROFILE" != "1" ]; then
  rm -rf "$YURA_OUTPUT_DIR/chrome-profile"
fi

exit "$STATUS"
