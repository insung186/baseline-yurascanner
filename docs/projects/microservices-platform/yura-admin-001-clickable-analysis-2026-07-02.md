# microservices-platform yura_admin_001 Clickable Analysis - 2026-07-02

## Scope

- Existing result reviewed:
  `/home/lzn/fcrawler/baselines/yurascanner/output/runs/microservices-platform-yura_admin_001-admin-formal-20260702T044106Z-2725502`
- Terminal log reviewed:
  `/home/lzn/fcrawler/baselines/yurascanner/output/runs/microservices-platform-admin-001-terminal.log`
- Runtime used for validation:
  `/data/fcrawler_repos/microservices-platform/.runtime/microservices-platform/yura_admin_001/status.json`
- Instrumented URL:
  `http://localhost:35692/#/user/login`
- Shared YuraScanner source changes: none
- Attack / full experiment / performance comparison: not run

## Finding

The user's observation is valid. The run started Yura's clickable extraction
while the admin shell was not fully ready. The screenshots show the welcome
dashboard content, but the left menu is still skeleton placeholders. The
BrowserGPT prompt consequently exposed only:

```text
<a id=0>open-source demo title</a>
<a id=1>related links</a>
```

The terminal log also shows task generation from only those two labels, which
led to tasks about adding/editing/deleting related links and the demo project
title.

## Root Cause

There were two related issues:

- The first `/api-user/menus/current` request can return 401 during the login
  transition. The app already has `sessionStorage.access_token`, but the menu
  request has failed and the frontend leaves skeleton menu placeholders in
  place.
- After a hard reload with the token present, the menu request succeeds and
  visible menu items appear, but Ant Design menu entries are `li`/`div` elements
  with React listeners. YuraScanner's existing selector discovers `a`, `button`,
  submit inputs, and literal `[onclick]` attributes, so these React menu entries
  may still be missed unless a project-specific shim is explicitly enabled.

Live validation against `yura_admin_001` confirmed:

```text
before reload: skeletons=8, menuItems=0, /api-user/menus/current=401
after reload:  skeletons=0, menuItems=6, /api-user/menus/current=200
```

## Wrapper Optimization

`scripts/run-microservices-platform.sh` was updated in the generated preload
only. It now:

- logs into the UI as before;
- reloads the page at most once after `sessionStorage.access_token` exists if
  the admin shell is still not ready;
- waits with a bounded menu-ready timeout;
- leaves YuraScanner's normal clickable extraction unchanged by default;
- optionally adds transparent `<button>` proxies to visible Ant Design menu
  entries only when `YURA_MICROSERVICES_PLATFORM_MENU_CLICK_PROXY=1`;
- warns and continues if shell readiness does not complete, avoiding indefinite
  blocking.

The new knobs are:

```text
YURA_MICROSERVICES_PLATFORM_MENU_READY_TIMEOUT_MS
YURA_MICROSERVICES_PLATFORM_MENU_READY_MIN_ITEMS
YURA_MICROSERVICES_PLATFORM_RELOAD_AFTER_LOGIN
YURA_MICROSERVICES_PLATFORM_MENU_CLICK_PROXY
```

## Validation - Optional Proxy Diagnostic

Command:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | \
  YURA_MANUAL=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_SMOKE_TASK=1 \
  YURA_TIMEOUT_MINUTES=2 \
  YURA_CRAWL_TIMEOUT_MINUTES=1 \
  YURA_MICROSERVICES_PLATFORM_PRELOGIN_TIMEOUT_MS=45000 \
  YURA_MICROSERVICES_PLATFORM_MENU_READY_TIMEOUT_MS=20000 \
  scripts/run-microservices-platform.sh admin /data/fcrawler_repos/microservices-platform/.runtime/microservices-platform/yura_admin_001/status.json
```

Output:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/runs/microservices-platform-yura_admin_001-admin-smoke-20260702T045337Z-2851466
```

Key evidence with the optional proxy enabled:

```text
shell state: ready=true, skeletons=0, menuItems=6
menuProxy={"ok":true,"targets":6,"added":6}
```

The resulting prompt exposed the expected broader clickable set:

```text
<button id=0>home</button>
<button id=1>auth management</button>
<button id=2>system management</button>
<button id=3>system monitor</button>
<button id=4>search management</button>
<button id=5>task management</button>
<a id=6>open-source demo title</a>
<a id=7>related links</a>
```

Chinese menu text may appear mojibake in Yura logs because of the target/proxy
encoding behavior, but the count and clickability are now correct for this
opt-in proxy check.

## Validation - Conservative Default

After review, the wrapper default was changed so
`YURA_MICROSERVICES_PLATFORM_MENU_CLICK_PROXY` defaults to `0`. This keeps the
fix to shell readiness only and avoids changing YuraScanner's observed DOM
surface.

Command:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | \
  YURA_MANUAL=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_SMOKE_TASK=1 \
  YURA_TIMEOUT_MINUTES=2 \
  YURA_CRAWL_TIMEOUT_MINUTES=1 \
  YURA_MICROSERVICES_PLATFORM_PRELOGIN_TIMEOUT_MS=45000 \
  YURA_MICROSERVICES_PLATFORM_MENU_READY_TIMEOUT_MS=20000 \
  scripts/run-microservices-platform.sh admin /data/fcrawler_repos/microservices-platform/.runtime/microservices-platform/yura_admin_001/status.json
```

Output:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/runs/microservices-platform-yura_admin_001-admin-smoke-20260702T051621Z-3081057
```

Key evidence:

```text
shell state: ready=true, skeletons=0, menuItems=6
menuProxy={"ok":true,"disabled":true}
```

The resulting prompt intentionally exposed only the original two top links:

```text
<a id=0>open-source demo title</a>
<a id=1>related links</a>
```

This confirms that the conservative default fixes the premature shell-readiness
problem without expanding YuraScanner's clickable extraction behavior. If a
later experiment needs Ant Design menu entries to appear as clickables, enable
`YURA_MICROSERVICES_PLATFORM_MENU_CLICK_PROXY=1` explicitly and document that as
a DOM shim.
