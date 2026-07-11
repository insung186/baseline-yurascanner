#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "usage: $0 <admin> <microservices-platform-status.json> [extra yurascanner args...]" >&2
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
PRELOGIN="${YURA_MICROSERVICES_PLATFORM_PRELOGIN:-1}"
PRELOGIN_TIMEOUT_MS="${YURA_MICROSERVICES_PLATFORM_PRELOGIN_TIMEOUT_MS:-120000}"
READY_MIN_CLICKABLES="${YURA_MICROSERVICES_PLATFORM_READY_MIN_CLICKABLES:-3}"
MENU_READY_TIMEOUT_MS="${YURA_MICROSERVICES_PLATFORM_MENU_READY_TIMEOUT_MS:-15000}"
MENU_READY_MIN_ITEMS="${YURA_MICROSERVICES_PLATFORM_MENU_READY_MIN_ITEMS:-3}"
RELOAD_AFTER_LOGIN="${YURA_MICROSERVICES_PLATFORM_RELOAD_AFTER_LOGIN:-1}"
MENU_CLICK_PROXY="${YURA_MICROSERVICES_PLATFORM_MENU_CLICK_PROXY:-0}"
SMOKE_TASK="${YURA_SMOKE_TASK:-0}"

case "$ROLE" in
  admin)
    USERNAME="${YURA_USERNAME:-admin}"
    PASSWORD="${YURA_PASSWORD:-admin}"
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
  echo "missing microservices-platform status file: $STATUS_JSON" >&2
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
  YURA_OUTPUT_DIR="$OUTPUT_ROOT/microservices-platform-${RUN_ID}-${ROLE}-${PHASE_ID}-${RUN_TS}-$$"
elif [[ "$YURA_OUTPUT_DIR" != /* ]]; then
  YURA_OUTPUT_DIR="$ROOT_DIR/$YURA_OUTPUT_DIR"
fi
export YURA_OUTPUT_DIR
mkdir -p "$YURA_OUTPUT_DIR"
echo "[INFO] YuraScanner output dir: $YURA_OUTPUT_DIR"

STATUS_URL="$(read_status_field url)"
BASE_URL="${STATUS_URL%%#*}"
BASE_URL="${BASE_URL%/}"
LOGIN_URL="${BASE_URL}/#/user/login"
WELCOME_URL="${BASE_URL}/#/welcome"
START_URL="${YURA_START_URL:-$LOGIN_URL}"
echo "[INFO] Login URL: $LOGIN_URL"
echo "[INFO] Start URL: $START_URL"

write_prelogin_preload() {
  local preload

  preload="$YURA_OUTPUT_DIR/microservices-platform-prelogin-preload.js"
  cat >"$preload" <<'NODE'
const puppeteer = require('puppeteer');

const baseUrl = String(process.env.YURA_MICROSERVICES_PLATFORM_BASE_URL || '').replace(/\/$/, '');
const loginUrl = process.env.YURA_MICROSERVICES_PLATFORM_LOGIN_URL;
const welcomeUrl = process.env.YURA_MICROSERVICES_PLATFORM_WELCOME_URL;
const username = process.env.YURA_MICROSERVICES_PLATFORM_USERNAME;
const password = process.env.YURA_MICROSERVICES_PLATFORM_PASSWORD;
const timeoutMs = Number(process.env.YURA_MICROSERVICES_PLATFORM_PRELOGIN_TIMEOUT_MS || 120000);
const minClickables = Number(process.env.YURA_MICROSERVICES_PLATFORM_READY_MIN_CLICKABLES || 3);
const menuReadyTimeoutMs = Number(process.env.YURA_MICROSERVICES_PLATFORM_MENU_READY_TIMEOUT_MS || 15000);
const minMenuItems = Number(process.env.YURA_MICROSERVICES_PLATFORM_MENU_READY_MIN_ITEMS || 3);
const reloadAfterLogin = process.env.YURA_MICROSERVICES_PLATFORM_RELOAD_AFTER_LOGIN !== '0';
const enableMenuClickProxy = process.env.YURA_MICROSERVICES_PLATFORM_MENU_CLICK_PROXY !== '0';

function isTargetUrl(url) {
  return baseUrl && url && String(url).startsWith(baseUrl);
}

async function pageState(page) {
  return page.evaluate(() => ({
    href: location.href,
    title: document.title,
    text: (document.body && document.body.innerText || '').replace(/\s+/g, ' ').trim().slice(0, 220),
    hasToken: !!sessionStorage.getItem('access_token'),
    skeletons: document.querySelectorAll('.ant-skeleton, .ant-skeleton-content, .ant-skeleton-title, .ant-skeleton-paragraph li').length,
    menuItems: [...document.querySelectorAll('.ant-menu-item, .ant-menu-submenu-title')]
      .filter((el) => {
        const style = getComputedStyle(el);
        const rect = el.getBoundingClientRect();
        return style.display !== 'none' &&
          style.visibility !== 'hidden' &&
          rect.width > 0 &&
          rect.height > 0 &&
          (el.innerText || el.textContent || '').trim();
      }).length
  })).catch((error) => ({ error: error && error.message ? error.message : String(error) }));
}

async function fillVisibleLoginForm(page) {
  return page.evaluate(({ username, password }) => {
    const visible = (el) => {
      if (!el || el.disabled || el.readOnly) return false;
      const rect = el.getBoundingClientRect();
      const style = getComputedStyle(el);
      return rect.width > 0 && rect.height > 0 &&
        style.display !== 'none' &&
        style.visibility !== 'hidden' &&
        Number(style.opacity || 1) !== 0;
    };
    const setValue = (el, value) => {
      const setter = Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype, 'value').set;
      setter.call(el, value);
      el.dispatchEvent(new Event('input', { bubbles: true }));
      el.dispatchEvent(new Event('change', { bubbles: true }));
    };
    const inputs = [...document.querySelectorAll('input')].filter(visible);
    const userInput = inputs.find((el) => /account|login|name|user|账号|用户/i.test([el.name, el.id, el.placeholder].join(' '))) ||
      inputs.find((el) => el.type !== 'password');
    const passInput = inputs.find((el) => el.type === 'password');
    if (!userInput || !passInput) {
      return { ok: false, inputCount: inputs.length };
    }
    setValue(userInput, username);
    setValue(passInput, password);
    const buttons = [...document.querySelectorAll('button')].filter(visible);
    const submit = buttons.find((el) => /登\s*录|login|sign in/i.test(el.innerText || el.textContent || '')) ||
      buttons.find((el) => el.type === 'submit') ||
      buttons[0];
    if (!submit) {
      return { ok: false, inputCount: inputs.length, buttonCount: buttons.length };
    }
    submit.click();
    return { ok: true, inputCount: inputs.length, buttonCount: buttons.length };
  }, { username, password });
}

async function addMenuClickProxies(page) {
  if (!enableMenuClickProxy) {
    return { ok: true, disabled: true };
  }

  return page.evaluate(() => {
    const visible = (el) => {
      if (!el || !el.isConnected) return false;
      const rect = el.getBoundingClientRect();
      const style = getComputedStyle(el);
      return rect.width > 0 && rect.height > 0 &&
        style.display !== 'none' &&
        style.visibility !== 'hidden';
    };

    const targets = [...document.querySelectorAll('.ant-menu-item, .ant-menu-submenu-title')]
      .filter((el) => visible(el) && (el.innerText || el.textContent || '').trim());

    let added = 0;
    for (const target of targets) {
      if (target.querySelector(':scope > button[data-yura-menu-proxy="1"]')) {
        continue;
      }
      const label = (target.innerText || target.textContent || '').replace(/\s+/g, ' ').trim().slice(0, 80);
      const proxy = document.createElement('button');
      proxy.type = 'button';
      proxy.dataset.yuraMenuProxy = '1';
      proxy.setAttribute('aria-label', label);
      proxy.setAttribute('title', label);
      proxy.textContent = label;
      Object.assign(proxy.style, {
        position: 'absolute',
        inset: '0',
        width: '100%',
        height: '100%',
        margin: '0',
        padding: '0',
        border: '0',
        background: 'transparent',
        color: 'transparent',
        opacity: '0.01',
        cursor: 'pointer',
        zIndex: '3'
      });
      const targetStyle = getComputedStyle(target);
      if (targetStyle.position === 'static') {
        target.style.position = 'relative';
      }
      target.appendChild(proxy);
      added += 1;
    }

    if (!window.__yuraMicroservicesMenuProxyObserver) {
      window.__yuraMicroservicesMenuProxyObserver = new MutationObserver(() => {
        clearTimeout(window.__yuraMicroservicesMenuProxyTimer);
        window.__yuraMicroservicesMenuProxyTimer = setTimeout(() => {
          const event = new CustomEvent('yura-microservices-menu-proxy-refresh');
          window.dispatchEvent(event);
        }, 100);
      });
      window.__yuraMicroservicesMenuProxyObserver.observe(document.body, { childList: true, subtree: true });
      window.addEventListener('yura-microservices-menu-proxy-refresh', () => {
        for (const el of [...document.querySelectorAll('.ant-menu-item, .ant-menu-submenu-title')]) {
          if (!el.querySelector(':scope > button[data-yura-menu-proxy="1"]') && (el.innerText || el.textContent || '').trim()) {
            const label = (el.innerText || el.textContent || '').replace(/\s+/g, ' ').trim().slice(0, 80);
            const proxy = document.createElement('button');
            proxy.type = 'button';
            proxy.dataset.yuraMenuProxy = '1';
            proxy.setAttribute('aria-label', label);
            proxy.setAttribute('title', label);
            proxy.textContent = label;
            Object.assign(proxy.style, {
              position: 'absolute',
              inset: '0',
              width: '100%',
              height: '100%',
              margin: '0',
              padding: '0',
              border: '0',
              background: 'transparent',
              color: 'transparent',
              opacity: '0.01',
              cursor: 'pointer',
              zIndex: '3'
            });
            if (getComputedStyle(el).position === 'static') {
              el.style.position = 'relative';
            }
            el.appendChild(proxy);
          }
        }
      });
    }

    return { ok: true, targets: targets.length, added };
  }).catch((error) => ({ ok: false, error: error && error.message ? error.message : String(error) }));
}

async function stabilizeAdminShell(page) {
  const isShellReady = async () => page.evaluate(({ minMenuItems }) => {
    const visible = (el) => {
      if (!el || !el.isConnected) return false;
      const style = getComputedStyle(el);
      const rect = el.getBoundingClientRect();
      return style.display !== 'none' &&
        style.visibility !== 'hidden' &&
        rect.width > 0 &&
        rect.height > 0;
    };
    const menuItems = [...document.querySelectorAll('.ant-menu-item, .ant-menu-submenu-title')]
      .filter((el) => visible(el) && (el.innerText || el.textContent || '').trim());
    const skeletons = document.querySelectorAll('.ant-skeleton, .ant-skeleton-content, .ant-skeleton-title, .ant-skeleton-paragraph li').length;
    return {
      ready: !!sessionStorage.getItem('access_token') &&
        !location.href.toLowerCase().includes('/user/login') &&
        skeletons === 0 &&
        menuItems.length >= minMenuItems,
      skeletons,
      menuItems: menuItems.length,
      href: location.href,
      title: document.title
    };
  }, { minMenuItems });

  let shellState = await isShellReady().catch((error) => ({ ready: false, error: error && error.message ? error.message : String(error) }));
  if (!shellState.ready && reloadAfterLogin && !page.__microservicesPlatformReloadedAfterLogin) {
    page.__microservicesPlatformReloadedAfterLogin = true;
    console.log(`[INFO] microservices-platform shell not ready before reload: ${JSON.stringify(shellState)}`);
    await page.reload({ waitUntil: 'domcontentloaded', timeout: menuReadyTimeoutMs }).catch((error) => {
      console.warn(`[WARN] microservices-platform shell reload failed: ${error && error.message ? error.message : error}`);
    });
  }

  try {
    await page.waitForFunction(({ minMenuItems }) => {
      const visible = (el) => {
        if (!el || !el.isConnected) return false;
        const style = window.getComputedStyle(el);
        const rect = el.getBoundingClientRect();
        return style.display !== 'none' &&
          style.visibility !== 'hidden' &&
          rect.width > 0 &&
          rect.height > 0;
      };
      const menuItems = [...document.querySelectorAll('.ant-menu-item, .ant-menu-submenu-title')]
        .filter((el) => visible(el) && (el.innerText || el.textContent || '').trim());
      const skeletons = document.querySelectorAll('.ant-skeleton, .ant-skeleton-content, .ant-skeleton-title, .ant-skeleton-paragraph li').length;
      return !!sessionStorage.getItem('access_token') &&
        !location.href.toLowerCase().includes('/user/login') &&
        skeletons === 0 &&
        menuItems.length >= minMenuItems;
    }, { timeout: menuReadyTimeoutMs, polling: 250 }, { minMenuItems });
  } catch (error) {
    shellState = await isShellReady().catch((stateError) => ({ ready: false, error: stateError && stateError.message ? stateError.message : String(stateError) }));
    console.warn(`[WARN] microservices-platform shell readiness wait failed: ${error && error.message ? error.message : error}; state=${JSON.stringify(shellState)}`);
  }

  const proxyState = await addMenuClickProxies(page);
  shellState = await isShellReady().catch((error) => ({ ready: false, error: error && error.message ? error.message : String(error) }));
  console.log(`[INFO] microservices-platform shell state: ${JSON.stringify(shellState)}; menuProxy=${JSON.stringify(proxyState)}`);
}

async function ensureLoggedIn(page, requestedUrl) {
  if (!isTargetUrl(requestedUrl) && !isTargetUrl(page.url())) {
    return;
  }

  let state = await pageState(page);
  console.log(`[INFO] microservices-platform prelogin check: ${JSON.stringify(state)}`);
  if (state.hasToken && !String(state.href || '').toLowerCase().includes('/user/login')) {
    await stabilizeAdminShell(page);
    return;
  }

  if (state.hasToken && String(state.href || '').toLowerCase().includes('/user/login')) {
    const goto = page.__microservicesPlatformRealGoto || page.goto.bind(page);
    await goto(welcomeUrl, { waitUntil: 'domcontentloaded', timeout: timeoutMs }).catch(() => null);
    await stabilizeAdminShell(page);
    return;
  }

  if (!String(page.url()).toLowerCase().includes('/user/login')) {
    const goto = page.__microservicesPlatformRealGoto || page.goto.bind(page);
    await goto(loginUrl, { waitUntil: 'domcontentloaded', timeout: timeoutMs }).catch(() => null);
  }

  await page.waitForSelector('input', { timeout: timeoutMs }).catch(() => null);
  const filled = await fillVisibleLoginForm(page);
  console.log(`[INFO] microservices-platform prelogin fill: ${JSON.stringify(filled)}`);
  if (!filled.ok) {
    console.warn(`[WARN] microservices-platform prelogin could not fill form: ${JSON.stringify(filled)}`);
    return;
  }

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
      const clickables = [...document.querySelectorAll('a, button, [role="button"], [onclick]')].filter(isVisible);
      const text = document.body ? document.body.innerText : '';
      return !location.href.toLowerCase().includes('/user/login') &&
        sessionStorage.getItem('access_token') &&
        clickables.length >= minClickables &&
        /欢迎|管理员|系统管理|用户管理|microservices-platform/i.test(text);
    }, { timeout: timeoutMs, polling: 250 }, { minClickables });
  } catch (error) {
    state = await pageState(page);
    console.warn(`[WARN] microservices-platform prelogin readiness wait failed: ${error && error.message ? error.message : error}; state=${JSON.stringify(state)}`);
    return;
  }

  state = await pageState(page);
  console.log(`[INFO] microservices-platform prelogin reached: ${JSON.stringify(state)}`);
  await stabilizeAdminShell(page);
}

function wrapPage(page) {
  if (!page || page.__microservicesPlatformPreloginWrapped) return page;
  page.__microservicesPlatformPreloginWrapped = true;

  const realGoto = page.goto.bind(page);
  page.__microservicesPlatformRealGoto = realGoto;
  page.goto = async function microservicesPlatformGoto(url, options) {
    const response = await realGoto(url, options);
    await ensureLoggedIn(page, url);
    return response;
  };
  return page;
}

if (!puppeteer.__microservicesPlatformPreloginPatched) {
  puppeteer.__microservicesPlatformPreloginPatched = true;
  const realLaunch = puppeteer.launch.bind(puppeteer);

  puppeteer.launch = async function microservicesPlatformLaunch(...args) {
    const browser = await realLaunch(...args);

    try {
      for (const page of await browser.pages()) {
        wrapPage(page);
      }
    } catch (error) {
      console.warn('[WARN] microservices-platform could not wrap initial pages:', error && error.message ? error.message : error);
    }

    const realNewPage = browser.newPage.bind(browser);
    browser.newPage = async function microservicesPlatformNewPage(...newPageArgs) {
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

  export YURA_MICROSERVICES_PLATFORM_BASE_URL="$BASE_URL"
  export YURA_MICROSERVICES_PLATFORM_LOGIN_URL="$LOGIN_URL"
  export YURA_MICROSERVICES_PLATFORM_WELCOME_URL="$WELCOME_URL"
  export YURA_MICROSERVICES_PLATFORM_USERNAME="$USERNAME"
  export YURA_MICROSERVICES_PLATFORM_PASSWORD="$PASSWORD"
  export YURA_MICROSERVICES_PLATFORM_PRELOGIN_TIMEOUT_MS="$PRELOGIN_TIMEOUT_MS"
  export YURA_MICROSERVICES_PLATFORM_READY_MIN_CLICKABLES="$READY_MIN_CLICKABLES"
  export YURA_MICROSERVICES_PLATFORM_MENU_READY_TIMEOUT_MS="$MENU_READY_TIMEOUT_MS"
  export YURA_MICROSERVICES_PLATFORM_MENU_READY_MIN_ITEMS="$MENU_READY_MIN_ITEMS"
  export YURA_MICROSERVICES_PLATFORM_RELOAD_AFTER_LOGIN="$RELOAD_AFTER_LOGIN"
  export YURA_MICROSERVICES_PLATFORM_MENU_CLICK_PROXY="$MENU_CLICK_PROXY"
  export NODE_OPTIONS="${NODE_OPTIONS:+$NODE_OPTIONS }--require=$preload"
  echo "[INFO] microservices-platform prelogin preload: $preload"
}

if [ "$PRELOGIN" = "1" ]; then
  write_prelogin_preload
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
elif [ "$SMOKE_TASK" = "1" ]; then
  TASKFILE="$YURA_OUTPUT_DIR/microservices-platform-smoke-task.txt"
  printf 'Confirm the microservices-platform admin welcome page is reachable, then stop.\n' >"$TASKFILE"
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
