# Jeepay YuraScanner Smoke Test - 2026-05-31

## Scope

- Target: Jeepay
- Role: manager
- YuraScanner branch/commit: `mogu-mall-mindskip` / `fa204e7`
- Target status file: `/data/fcrawler_repos/jeepay/.runtime/jeepay/yura_smoke_20260531/status.json`
- Start URL field: `status.json.url`
- Resolved start URL: `http://localhost:33627/`
- Output directory: `/home/lzn/fcrawler/baselines/yurascanner/output/runs/jeepay-yura_smoke_20260531-manager-smoke-20260531T120733Z-1769756`

## Target Startup

```bash
cd /data/fcrawler_repos/jeepay
./setup.sh yura_smoke_20260531
```

The target was not active from the historical `smoke1` status file, so a fresh runtime was started. `setup.sh` completed and wrote the status file above.

## Command

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | \
YURA_MANUAL=1 \
YURA_SKIP_ATTACK=1 \
YURA_SCREENSHOT=0 \
YURA_TIMEOUT_MINUTES=3 \
YURA_CRAWL_TIMEOUT_MINUTES=1 \
YURA_TASKFILE=docs/projects/jeepay/smoke-tasks.txt \
scripts/run-jeepay.sh manager /data/fcrawler_repos/jeepay/.runtime/jeepay/yura_smoke_20260531/status.json
```

## Observed

- URL resolved: wrapper read `status.json.url` and printed `http://localhost:33627/`.
- Prewarm: wrapper prewarmed 52 manager JS/CSS assets through `JSProxyInstrumenter`.
- Login: YuraScanner logged in with `jeepay / jeepay123` and detected stored auth state.
- Business page: reached `http://localhost:33627/main`, title `运营平台-Jeepay计全支付`, with dashboard/menu labels including manager, merchant, order, pay config, and system management areas.
- Early YuraScanner flow: one smoke task was loaded from `docs/projects/jeepay/smoke-tasks.txt`; manual prompt appeared; `STOP` was accepted.
- Early artifacts: `[urls]`, `[forms]`, `autotasklist.txt`, `task_generation_log.csv`, `task_execution_log.csv`, and `prewarm-manager-assets.txt`.
- Fatal errors: none.

No full experiment, XSS attack phase, coverage analysis, or performance comparison was performed.

## Result

- Smoke status: passed for the manager role.
- Ready for later formal run: manager role is ready for a later formal run. Merchant wrapper is ready, and browser login token smoke passed, but a merchant YuraScanner smoke/formal run should be separate.
- Remaining blocker: none for manager smoke readiness.
- Adaptation needed: project wrapper/docs only; no YuraScanner shared `src/` changes.
- Later formal command candidate, not executed:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
YURA_PHASE=formal scripts/run-jeepay.sh manager "$STATUS"
YURA_PHASE=formal scripts/run-jeepay.sh merchant "$STATUS"
```
