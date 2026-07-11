# Halo YuraScanner Adaptation Notes

## Result

Halo works with the current YuraScanner core on branch `yura/integration(dataease-halo-litemall-mall_swarm-newbee_mall)` at commit `22d729f`. No shared `src/` files were changed for this adaptation, and the authorized project-specific core experiment mode was not used.

The no-wrapper probe used the instrumented `admin_url`, the prepared `admin/admin` account, manual mode, one benign task, `--no-attack`, and a short crawl timeout. It started YuraScanner, opened Chrome, entered the early scan flow, wrote artifacts, and exited without a fatal error.

After the wrapper was added, the same smoke-safe path passed through `scripts/run-halo.sh admin` with output isolated under `output/runs/halo-yura_smoke_20260702-admin-smoke-20260702T063743Z-3881045/`.

## Project-specific Wrapper

`scripts/run-halo.sh` is a convenience runner for repeatability. It reads the current deployment's `status.json`, supports `setup`, `admin`, `login`, and `site` surfaces, creates an isolated output directory for every run, and exposes smoke-safe knobs such as `YURA_SKIP_ATTACK`, `YURA_MANUAL`, `YURA_SMOKE_TASK`, `YURA_TIMEOUT_MINUTES`, and `YURA_CRAWL_TIMEOUT_MINUTES`.

The wrapper defaults `admin` and `login` to the prepared `admin/admin` account created by the current Halo `setup.sh`. Set `YURA_USERNAME` and `YURA_PASSWORD` to override those values, or set `YURA_NO_LOGIN=1` to suppress credential passing for a surface.

The wrapper does not modify Halo code, Halo deployment files, or YuraScanner shared core files.

## Target Runtime Handling

`fcrawler_repos/AGENTS.md` requires baseline runs to invoke `setup.sh <run_id>` for a fresh Docker environment and to use `status.json.url` or another instrumented URL field. For this adaptation, Halo was started from `/home/lzn/fcrawler`, which wrote:

```text
/home/lzn/fcrawler/.runtime/halo/yura_smoke_20260702/status.json
```

The first setup attempt failed before app startup because Docker Hub timed out while resolving `node:20-alpine`. A separate `docker pull node:20-alpine` succeeded, and rerunning the same setup command completed without editing target deployment files.

## Login Handling

The current Halo setup initializes the site through `/system/setup` and creates the prepared administrator. A no-LLM Puppeteer check confirmed that the instrumented `/login` page accepts `admin/admin` and reaches `/uc/profile` with title `我的 - FCrawler Halo`.

The direct Yura smoke used `admin_url` and let YuraScanner's existing generic login module handle the login path. No Halo-specific login core change was needed.

## Smoke Scope

The smoke validation intentionally stopped after proving target startup, URL resolution, browser login readiness, early YuraScanner flow, isolated artifacts, and attack-phase suppression. It did not run a full crawl, launch an XSS attack, analyze coverage, compare performance, or evaluate task quality.

## Remaining Follow-up

Later formal experiments should use a new `setup.sh` run id, decide whether the public site needs seed content, and choose whether the attack phase remains disabled for baseline-only crawler comparisons.

## 2026-07-02 Admin Compatibility Follow-up

The Halo admin console becomes blank when BlackWidow's `addeventlistener_wrapper.js` is injected. A short-term compatibility switch, `YURA_SKIP_BLACKWIDOW_EVENT_WRAPPER=1`, was added to YuraScanner and is enabled by default for `scripts/run-halo.sh admin`. This avoids the event-listener wrapper while keeping the instrumented JS proxy entry for frontend coverage.
