# mall-swarm YuraScanner Smoke Test - 2026-06-11

## Scope

- Target: `/data/fcrawler_repos/mall-swarm`
- Roles: admin and app
- YuraScanner branch/worktree: `yura/mall-swarm` /
  `/home/lzn/fcrawler/baselines/yurascanner-mall-swarm`
- YuraScanner base commit: `fa204e7c992db240ebaaa2e770f71b8d6b2cfb4a`
- Target status file:
  `/data/fcrawler_repos/mall-swarm/.runtime/mall-swarm/yura_smoke_20260611/status.json`
- Target run started by this adaptation: yes,
  `./setup.sh yura_smoke_20260611`
- Target run stopped after evidence collection: yes,
  `/data/fcrawler_repos/stop_run.py mall-swarm yura_smoke_20260611`
- Instrumented app URL: `http://localhost:33818/app/`
- Instrumented admin URL: `http://localhost:33818/admin/`
- Shared YuraScanner `src/` changes: none

## Admin command

`NODE_PATH` was used only because this independent worktree reused the installed
dependencies from the main YuraScanner worktree.

```bash
cd /home/lzn/fcrawler/baselines/yurascanner-mall-swarm
printf 'STOP\n' | \
  NODE_PATH=/home/lzn/fcrawler/baselines/yurascanner/node_modules \
  YURA_MANUAL=1 \
  YURA_SMOKE_TASK=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_TIMEOUT_MINUTES=4 \
  YURA_OUTPUT_DIR=/home/lzn/fcrawler/baselines/yurascanner-mall-swarm/output/runs/mall-swarm-yura_smoke_20260611-admin-smoke-20260611T020900Z \
  scripts/run-mall-swarm.sh admin \
  /data/fcrawler_repos/mall-swarm/.runtime/mall-swarm/yura_smoke_20260611/status.json
```

## App command

```bash
cd /home/lzn/fcrawler/baselines/yurascanner-mall-swarm
printf 'STOP\n' | \
  NODE_PATH=/home/lzn/fcrawler/baselines/yurascanner/node_modules \
  YURA_MANUAL=1 \
  YURA_SMOKE_TASK=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_TIMEOUT_MINUTES=4 \
  YURA_OUTPUT_DIR=/home/lzn/fcrawler/baselines/yurascanner-mall-swarm/output/runs/mall-swarm-yura_smoke_20260611-app-smoke-20260611T021000Z \
  scripts/run-mall-swarm.sh app \
  /data/fcrawler_repos/mall-swarm/.runtime/mall-swarm/yura_smoke_20260611/status.json
```

## Observed

### Admin

- URL resolved: `http://localhost:33818/admin/#/`
- Prewarm: 180 admin JS/CSS assets were requested through the instrumented
  proxy.
- Login: `admin / macro123` was submitted and token-like state was detected.
- Business page: reached `http://localhost:33818/admin/#/home`.
- Page signals: Home, Product, Order, Marketing, and Permissions navigation.
- Early flow: one task loaded; manual prompt appeared; `STOP` ended the crawl.
- Runtime: 24 seconds.
- Output:
  `/home/lzn/fcrawler/baselines/yurascanner-mall-swarm/output/runs/mall-swarm-yura_smoke_20260611-admin-smoke-20260611T020900Z`
- Early artifacts: task file, `autotasklist.txt`, task logs, URL/form files, and
  `prewarm-assets.txt`.
- Fatal errors: none.

### App

- URL resolved:
  `http://localhost:33818/app/#/pages/public/login`
- Login: YuraScanner used the formless SPA path with `test / 123456`.
- Business page: reached `http://localhost:33818/app/#/`, title `Mall`.
- Page signals: storefront Home, Category, Cart, Account, seeded brands, and
  seeded product counts.
- Early flow: one task loaded; manual prompt appeared; `STOP` ended the crawl.
- Runtime: 57 seconds.
- Output:
  `/home/lzn/fcrawler/baselines/yurascanner-mall-swarm/output/runs/mall-swarm-yura_smoke_20260611-app-smoke-20260611T021000Z`
- Early artifacts: task file, `autotasklist.txt`, task logs, and URL/form files.
- Fatal errors: none.

## Direct probe finding

Before adding the project wrapper, the existing core was probed without source
changes:

- app passed by reusing the existing mall wrapper
- admin credentials produced stored login state from `#/login`
- starting admin from `#/` then reached `#/home`

This proved the required change was project wrapper configuration, not a core
login patch.

## Result

- Smoke status: passed for admin and app.
- Ready for later formal run: yes, with a fresh runtime and provider settings.
- Remaining YuraScanner blocker: none.
- Project-specific core worktree: not created.
- Core diff: empty (`git diff -- src`).
- Attack/XSS: not run.
- Full experiment, coverage analysis, and performance comparison: not run.
- Runtime caveat: Logstash restarted repeatedly and Nacos clients emitted
  transient gRPC warnings. Gateway health, login APIs, and both tested pages
  remained available.
- The recorded dynamic ports are historical because the smoke runtime was
  stopped after validation. Start a fresh run and read its new `status.json`.
- Later formal candidates, not executed:

```bash
YURA_PHASE=formal scripts/run-mall-swarm.sh admin \
  /data/fcrawler_repos/mall-swarm/.runtime/mall-swarm/<fresh_run_id>/status.json
YURA_PHASE=formal scripts/run-mall-swarm.sh app \
  /data/fcrawler_repos/mall-swarm/.runtime/mall-swarm/<fresh_run_id>/status.json
```
