# microservices-platform YuraScanner Runbook

This runbook covers the FCrawler-prepared `microservices-platform` target only.
Use the instrumented `status.json.url` entry, not `raw_url`, for YuraScanner runs.

## Scope

- Target repo: `/data/fcrawler_repos/microservices-platform`
- YuraScanner wrapper: `scripts/run-microservices-platform.sh`
- Supported role: `admin`
- Default credentials: `admin` / `admin`
- Default start URL: `status.json.url`, normalized to `/#/user/login`
- Shared YuraScanner core changes: none required

The prepared target is a React/Ant Design Pro/Umi admin SPA. Login stores its
session in `sessionStorage.access_token`, so a plain browser profile handoff is
not enough. The wrapper performs a small UI prelogin inside the same Puppeteer
page before YuraScanner starts its normal page abstraction flow.

After login, the wrapper also stabilizes the admin shell. It reloads the page at
most once after `sessionStorage.access_token` is present, waits briefly for the
left Ant Design menu to replace skeleton placeholders, and then lets
YuraScanner's normal clickable extraction run unchanged.

## Start Target Runtime

If no verified runtime is active, start one from the target repo:

```bash
cd /data/fcrawler_repos/microservices-platform
./setup.sh yura_smoke_20260702
```

Use the generated status file:

```bash
STATUS=/data/fcrawler_repos/microservices-platform/.runtime/microservices-platform/yura_smoke_20260702/status.json
```

For the smoke run on 2026-07-02, the relevant fields were:

```text
url:     http://localhost:35666/#/user/login
raw_url: http://localhost:35665/#/user/login
api_url: http://localhost:35666/api-uaa
```

Only `url` is the black-box instrumented browser entry.

## Minimal Smoke Command

This is the bounded readiness command used for adaptation validation. It uses a
manual stop, one explicit smoke task, a short crawl timeout, and skips attack.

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
  scripts/run-microservices-platform.sh admin "$STATUS"
```

The wrapper reads `.env` if present. For non-manual LLM runs, provide
`OPENAI_API_KEY`, `YURA_API_KEY`, or `MINIMAX_API_KEY`.

## Useful Knobs

- `YURA_OUTPUT_DIR`: fixed output directory. Relative paths are resolved under
  the YuraScanner repo.
- `YURA_OUTPUT_ROOT`: output root, default `output/runs`.
- `YURA_PHASE`: output directory phase segment, default `smoke`.
- `YURA_START_URL`: override the start URL if a run needs a specific admin page.
- `YURA_TASKFILE` or `YURA_TASK`: supply a task instead of `--autotask`.
- `YURA_MICROSERVICES_PLATFORM_PRELOGIN=0`: disable wrapper prelogin and pass
  credentials to YuraScanner's generic login flow.
- `YURA_MICROSERVICES_PLATFORM_PRELOGIN_TIMEOUT_MS`: prelogin wait budget.
- `YURA_MICROSERVICES_PLATFORM_MENU_READY_TIMEOUT_MS`: bounded wait for the
  admin menu after login, default 15000 ms.
- `YURA_MICROSERVICES_PLATFORM_MENU_READY_MIN_ITEMS`: minimum visible menu
  entries for shell readiness, default 3.
- `YURA_MICROSERVICES_PLATFORM_RELOAD_AFTER_LOGIN=0`: disable the one-time hard
  reload after token creation.
- `YURA_MICROSERVICES_PLATFORM_MENU_CLICK_PROXY=1`: opt in to transparent menu
  button proxies for Ant Design menu entries. This is disabled by default
  because it changes the observed DOM surface.
- `YURA_SKIP_ATTACK=1`: pass `--no-attack`.

## Later Formal Candidate

Not executed during this adaptation:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
YURA_SKIP_ATTACK=1 scripts/run-microservices-platform.sh admin "$STATUS"
```

Choose provider, timeout, and task mode explicitly before any formal experiment.
Do not enable attack behavior unless a later task explicitly authorizes it. This
adaptation only proved that the admin surface can be entered through the
instrumented URL and that early YuraScanner flow can begin.

## Notes

- The wrapper does not edit the target deployment or YuraScanner shared `src/`.
- The setup prewarm completed for the smoke runtime before scanning.
- Some application text may include a nonfatal request-error banner on the
  welcome page. It did not block login, token creation, or YuraScanner startup.
- If the admin menu stays as skeleton placeholders, check
  `/api-user/menus/current`. A first request can return 401 during the login
  transition. The wrapper's one-time reload retries the app initialization after
  the token exists.
