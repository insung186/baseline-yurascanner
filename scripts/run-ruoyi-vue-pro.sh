#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "usage: $0 <admin> <ruoyi-vue-pro-status.json> [extra yurascanner args...]" >&2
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
PRELOGIN="${YURA_RUOYI_VUE_PRO_PRELOGIN:-1}"
KEEP_PROFILE="${YURA_RUOYI_VUE_PRO_KEEP_PROFILE:-0}"
PRELOGIN_TIMEOUT_MS="${YURA_RUOYI_VUE_PRO_PRELOGIN_TIMEOUT_MS:-120000}"
READY_WAIT="${YURA_RUOYI_VUE_PRO_READY_WAIT:-1}"
READY_TIMEOUT_MS="${YURA_RUOYI_VUE_PRO_READY_TIMEOUT_MS:-60000}"
READY_MIN_CLICKABLES="${YURA_RUOYI_VUE_PRO_READY_MIN_CLICKABLES:-3}"
READY_REQUIRED="${YURA_RUOYI_VUE_PRO_READY_REQUIRED:-1}"
TENANT_NAME="${YURA_TENANT_NAME:-芋道源码}"

case "$ROLE" in
  admin)
    USERNAME="${YURA_USERNAME:-admin}"
    PASSWORD="${YURA_PASSWORD:-admin123}"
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

if [ ! -x "$NODE_HOME/bin/node" ]; then
  echo "missing Node 18 runtime: $NODE_HOME/bin/node" >&2
  exit 1
fi

if [ ! -x "$CHROME_BIN" ]; then
  echo "missing Chrome executable: $CHROME_BIN" >&2
  exit 1
fi

if [ ! -f "$STATUS_JSON" ]; then
  echo "missing ruoyi-vue-pro status file: $STATUS_JSON" >&2
  exit 1
fi

if [ -z "${OPENAI_API_KEY:-${YURA_API_KEY:-${MINIMAX_API_KEY:-}}}" ] && [ -z "${YURA_MANUAL:-}" ]; then
  echo "set OPENAI_API_KEY, YURA_API_KEY, or MINIMAX_API_KEY before running the LLM scan" >&2
  exit 1
fi

export PATH="$NODE_HOME/bin:$PATH"
export OPENAI_API_KEY="${OPENAI_API_KEY:-${YURA_API_KEY:-${MINIMAX_API_KEY:-}}}"

if [ ! -d "$ROOT_DIR/node_modules" ] && [ -d "$WORKSPACE_DIR/baselines/yurascanner/node_modules" ]; then
  export NODE_PATH="${NODE_PATH:+$NODE_PATH:}$WORKSPACE_DIR/baselines/yurascanner/node_modules"
fi

read_status_field() {
  node -e "const fs=require('fs'); const status=JSON.parse(fs.readFileSync(process.argv[1], 'utf8')); const fields=process.argv.slice(2); const value=fields.map((field) => status[field]).find(Boolean); if (!value) process.exit(2); console.log(value);" "$STATUS_JSON" "$@"
}

RUN_ID="$(node -e "const fs=require('fs'); const path=require('path'); const statusPath=process.argv[1]; let value=path.basename(path.dirname(statusPath)); try { const status=JSON.parse(fs.readFileSync(statusPath, 'utf8')); value=status.run_id || status.requested_run_id || value; } catch (_) {} value=String(value || 'run').toLowerCase().replace(/[^a-z0-9_.-]+/g, '_'); console.log(value || 'run');" "$STATUS_JSON")"
PHASE_ID="$(node -e "const value=String(process.argv[1] || 'run').toLowerCase().replace(/[^a-z0-9_.-]+/g, '_'); console.log(value || 'run');" "$PHASE")"
RUN_TS="$(date -u +%Y%m%dT%H%M%SZ)"
OUTPUT_ROOT="${YURA_OUTPUT_ROOT:-$ROOT_DIR/output/runs}"
if [[ "$OUTPUT_ROOT" != /* ]]; then
  OUTPUT_ROOT="$ROOT_DIR/$OUTPUT_ROOT"
fi
if [ -z "${YURA_OUTPUT_DIR:-}" ]; then
  YURA_OUTPUT_DIR="$OUTPUT_ROOT/ruoyi-vue-pro-${RUN_ID}-${ROLE}-${PHASE_ID}-${RUN_TS}-$$"
elif [[ "$YURA_OUTPUT_DIR" != /* ]]; then
  YURA_OUTPUT_DIR="$ROOT_DIR/$YURA_OUTPUT_DIR"
fi
export YURA_OUTPUT_DIR
mkdir -p "$YURA_OUTPUT_DIR"
echo "[INFO] YuraScanner output dir: $YURA_OUTPUT_DIR"

ADMIN_URL="$(read_status_field admin_url url)"
ADMIN_API_URL="$(read_status_field admin_api_url)"
START_URL="${YURA_START_URL:-${ADMIN_URL%/}/index}"
echo "[INFO] Start URL: $START_URL"

prelogin_with_token() {
  local profile_dir launcher

  profile_dir="$YURA_OUTPUT_DIR/chrome-profile"
  launcher="$YURA_OUTPUT_DIR/chrome-with-ruoyi-vue-pro-profile.sh"
  mkdir -p "$profile_dir"

  YURA_REAL_CHROME_BIN="$CHROME_BIN" \
  YURA_RUOYI_VUE_PRO_ADMIN_URL="$ADMIN_URL" \
  YURA_RUOYI_VUE_PRO_API_URL="$ADMIN_API_URL" \
  YURA_RUOYI_VUE_PRO_START_URL="$START_URL" \
  YURA_RUOYI_VUE_PRO_PROFILE_DIR="$profile_dir" \
  YURA_RUOYI_VUE_PRO_USERNAME="$USERNAME" \
  YURA_RUOYI_VUE_PRO_PASSWORD="$PASSWORD" \
  YURA_RUOYI_VUE_PRO_TENANT_NAME="$TENANT_NAME" \
  YURA_RUOYI_VUE_PRO_PRELOGIN_TIMEOUT_MS="$PRELOGIN_TIMEOUT_MS" \
  YURA_RUOYI_VUE_PRO_READY_MIN_CLICKABLES="$READY_MIN_CLICKABLES" \
  "$NODE_HOME/bin/node" <<'NODE'
const puppeteer = require('puppeteer');

async function readJson(response, label) {
  const text = await response.text();
  let data;
  try {
    data = JSON.parse(text);
  } catch (error) {
    throw new Error(`${label} returned non-JSON response: ${text.slice(0, 200)}`);
  }
  return data;
}

(async () => {
  const adminUrl = process.env.YURA_RUOYI_VUE_PRO_ADMIN_URL;
  const apiUrl = process.env.YURA_RUOYI_VUE_PRO_API_URL.replace(/\/$/, '');
  const startUrl = process.env.YURA_RUOYI_VUE_PRO_START_URL;
  const profileDir = process.env.YURA_RUOYI_VUE_PRO_PROFILE_DIR;
  const username = process.env.YURA_RUOYI_VUE_PRO_USERNAME;
  const password = process.env.YURA_RUOYI_VUE_PRO_PASSWORD;
  const tenantName = process.env.YURA_RUOYI_VUE_PRO_TENANT_NAME;
  const timeout = Number(process.env.YURA_RUOYI_VUE_PRO_PRELOGIN_TIMEOUT_MS || 120000);
  const minClickables = Number(process.env.YURA_RUOYI_VUE_PRO_READY_MIN_CLICKABLES || 3);

  const tenantResponse = await fetch(`${apiUrl}/system/tenant/get-id-by-name?name=${encodeURIComponent(tenantName)}`);
  const tenantData = await readJson(tenantResponse, 'tenant lookup');
  if (tenantData.code !== 0 || !tenantData.data) {
    throw new Error(`tenant lookup failed: ${JSON.stringify(tenantData)}`);
  }
  const tenantId = tenantData.data;

  const loginResponse = await fetch(`${apiUrl}/system/auth/login`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'tenant-id': String(tenantId)
    },
    body: JSON.stringify({
      username,
      password,
      captchaVerification: ''
    })
  });
  const loginData = await readJson(loginResponse, 'login');
  if (loginData.code !== 0 || !loginData.data || !loginData.data.accessToken || !loginData.data.refreshToken) {
    throw new Error(`login failed: ${JSON.stringify(loginData)}`);
  }

  const browser = await puppeteer.launch({
    headless: true,
    executablePath: process.env.YURA_REAL_CHROME_BIN,
    userDataDir: profileDir,
    args: ['--no-sandbox', '--disable-dev-shm-usage'],
    defaultViewport: { width: 1280, height: 900 }
  });
  const page = (await browser.pages())[0];

  await page.goto(adminUrl, { waitUntil: 'domcontentloaded', timeout });
  await page.evaluate(({ tenantId, token }) => {
    const cacheItem = (value) => JSON.stringify({
      c: Date.now(),
      e: 253402300799000,
      v: JSON.stringify(value)
    });
    localStorage.setItem('tenantId', cacheItem(tenantId));
    localStorage.setItem('ACCESS_TOKEN', cacheItem(token.accessToken));
    localStorage.setItem('REFRESH_TOKEN', cacheItem(token.refreshToken));
  }, { tenantId, token: loginData.data });

  await page.goto(startUrl, { waitUntil: 'domcontentloaded', timeout });
  await page.waitForFunction(({ minClickables }) => {
    const isVisible = (element) => {
      if (!element || !element.isConnected) return false;
      const style = window.getComputedStyle(element);
      const rect = element.getBoundingClientRect();
      return style.display !== 'none' &&
        style.visibility !== 'hidden' &&
        Number(style.opacity || 1) !== 0 &&
        rect.width > 0 &&
        rect.height > 0;
    };
    const textFor = (element) => (
      element.innerText ||
      element.textContent ||
      element.getAttribute('aria-label') ||
      element.getAttribute('title') ||
      ''
    ).trim();
    const clickables = [...document.querySelectorAll('a, button, input[type="submit"], input[type="button"], [onclick], [role="button"]')]
      .filter((element) => isVisible(element) && textFor(element).length > 0);
    const visibleLoadingMasks = [...document.querySelectorAll('.el-loading-mask, .ant-spin-spinning, .v-loading')]
      .filter(isVisible);
    const text = document.body ? document.body.innerText : '';
    return !location.href.toLowerCase().includes('/login') &&
      visibleLoadingMasks.length === 0 &&
      clickables.length >= minClickables &&
      /首页|工作台|系统管理|芋道源码|欢迎/.test(text);
  }, { timeout }, { minClickables });

  const state = await page.evaluate(() => ({
    href: window.location.href,
    title: document.title,
    text: (document.body && document.body.innerText || '').replace(/\s+/g, ' ').trim().slice(0, 180)
  }));
  console.log(`[INFO] ruoyi-vue-pro prelogin reached: ${state.href}`);
  console.log(`[INFO] ruoyi-vue-pro prelogin title: ${state.title}`);
  await browser.close();
})().catch((error) => {
  console.error('[ERROR] ruoyi-vue-pro prelogin failed:', error && error.message ? error.message : error);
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

write_ready_preload() {
  local preload

  preload="$YURA_OUTPUT_DIR/ruoyi-vue-pro-yura-ready-preload.js"
  cat >"$preload" <<'NODE'
const puppeteer = require('puppeteer');

const adminUrl = String(process.env.YURA_RUOYI_VUE_PRO_ADMIN_URL || '').replace(/\/$/, '');
const timeoutMs = Number(process.env.YURA_RUOYI_VUE_PRO_READY_TIMEOUT_MS || 60000);
const minClickables = Number(process.env.YURA_RUOYI_VUE_PRO_READY_MIN_CLICKABLES || 3);
const required = process.env.YURA_RUOYI_VUE_PRO_READY_REQUIRED !== '0';

function isRuoyiAdminUrl(url) {
  if (!adminUrl || !url) return false;
  return String(url).startsWith(adminUrl);
}

async function collectReadyState(page) {
  try {
    return await page.evaluate(() => {
      const isVisible = (element) => {
        if (!element || !element.isConnected) return false;
        const style = window.getComputedStyle(element);
        const rect = element.getBoundingClientRect();
        return style.display !== 'none' &&
          style.visibility !== 'hidden' &&
          Number(style.opacity || 1) !== 0 &&
          rect.width > 0 &&
          rect.height > 0;
      };
      const textFor = (element) => (
        element.innerText ||
        element.textContent ||
        element.getAttribute('aria-label') ||
        element.getAttribute('title') ||
        ''
      ).trim();
      const selector = 'a, button, input[type="submit"], input[type="button"], [onclick], [role="button"]';
      const clickables = [...document.querySelectorAll(selector)]
        .filter((element) => isVisible(element) && textFor(element).length > 0);
      const visibleLoadingMasks = [...document.querySelectorAll('.el-loading-mask, .ant-spin-spinning, .v-loading')]
        .filter(isVisible);
      return {
        href: location.href,
        title: document.title,
        readyState: document.readyState,
        clickableCount: clickables.length,
        loadingMaskCount: visibleLoadingMasks.length,
        bodyPrefix: (document.body && document.body.innerText || '').replace(/\s+/g, ' ').trim().slice(0, 160)
      };
    });
  } catch (error) {
    return { error: error && error.message ? error.message : String(error) };
  }
}

async function waitForRuoyiReady(page, requestedUrl) {
  if (!isRuoyiAdminUrl(requestedUrl) && !isRuoyiAdminUrl(page.url())) return;

  const startedAt = Date.now();
  try {
    await page.waitForFunction(({ minClickables }) => {
      const isVisible = (element) => {
        if (!element || !element.isConnected) return false;
        const style = window.getComputedStyle(element);
        const rect = element.getBoundingClientRect();
        return style.display !== 'none' &&
          style.visibility !== 'hidden' &&
          Number(style.opacity || 1) !== 0 &&
          rect.width > 0 &&
          rect.height > 0;
      };
      const textFor = (element) => (
        element.innerText ||
        element.textContent ||
        element.getAttribute('aria-label') ||
        element.getAttribute('title') ||
        ''
      ).trim();
      const selector = 'a, button, input[type="submit"], input[type="button"], [onclick], [role="button"]';
      const clickables = [...document.querySelectorAll(selector)]
        .filter((element) => isVisible(element) && textFor(element).length > 0);
      const visibleLoadingMasks = [...document.querySelectorAll('.el-loading-mask, .ant-spin-spinning, .v-loading')]
        .filter(isVisible);
      const text = document.body ? document.body.innerText : '';
      return document.readyState === 'complete' &&
        !location.href.toLowerCase().includes('/login') &&
        visibleLoadingMasks.length === 0 &&
        clickables.length >= minClickables &&
        /首页|工作台|系统管理|芋道源码|欢迎/.test(text);
    }, { timeout: timeoutMs, polling: 250 }, { minClickables });

    const state = await collectReadyState(page);
    console.log(`[INFO] ruoyi-vue-pro ready after ${Date.now() - startedAt}ms: ${JSON.stringify(state)}`);
  } catch (error) {
    const state = await collectReadyState(page);
    const message = `ruoyi-vue-pro readiness wait timed out after ${Date.now() - startedAt}ms: ${JSON.stringify(state)}`;
    if (required) {
      throw new Error(message);
    }
    console.warn(`[WARN] ${message}`);
  }
}

function wrapPage(page) {
  if (!page || page.__ruoyiVueProReadyWrapped) return page;
  page.__ruoyiVueProReadyWrapped = true;

  const realGoto = page.goto.bind(page);
  page.goto = async function ruoyiVueProReadyGoto(url, options) {
    const response = await realGoto(url, options);
    await waitForRuoyiReady(page, url);
    return response;
  };
  return page;
}

if (!puppeteer.__ruoyiVueProReadyPatched) {
  puppeteer.__ruoyiVueProReadyPatched = true;
  const realLaunch = puppeteer.launch.bind(puppeteer);

  puppeteer.launch = async function ruoyiVueProReadyLaunch(...args) {
    const browser = await realLaunch(...args);

    try {
      for (const page of await browser.pages()) {
        wrapPage(page);
      }
    } catch (error) {
      console.warn('[WARN] ruoyi-vue-pro could not wrap initial pages:', error && error.message ? error.message : error);
    }

    const realNewPage = browser.newPage.bind(browser);
    browser.newPage = async function ruoyiVueProReadyNewPage(...newPageArgs) {
      return wrapPage(await realNewPage(...newPageArgs));
    };

    browser.on('targetcreated', async (target) => {
      try {
        const page = await target.page();
        if (page) wrapPage(page);
      } catch (_) {
        // YuraScanner closes popup pages quickly; no action needed if a target disappears.
      }
    });

    return browser;
  };
}
NODE

  export YURA_RUOYI_VUE_PRO_ADMIN_URL="$ADMIN_URL"
  export YURA_RUOYI_VUE_PRO_READY_TIMEOUT_MS="$READY_TIMEOUT_MS"
  export YURA_RUOYI_VUE_PRO_READY_MIN_CLICKABLES="$READY_MIN_CLICKABLES"
  export YURA_RUOYI_VUE_PRO_READY_REQUIRED="$READY_REQUIRED"
  export NODE_OPTIONS="${NODE_OPTIONS:+$NODE_OPTIONS }--require=$preload"
  echo "[INFO] ruoyi-vue-pro readiness preload: $preload"
}

if [ "$PRELOGIN" = "1" ]; then
  prelogin_with_token
else
  export PUPPETEER_EXECUTABLE_PATH="$CHROME_BIN"
fi

if [ "$READY_WAIT" = "1" ]; then
  write_ready_preload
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

if [ "$SCREENSHOT" != "0" ]; then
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
elif [ "${YURA_SMOKE_TASK:-0}" = "1" ]; then
  TASKFILE="$YURA_OUTPUT_DIR/ruoyi-vue-pro-smoke-task.txt"
  printf 'Open the admin home page and stop.\n' >"$TASKFILE"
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
