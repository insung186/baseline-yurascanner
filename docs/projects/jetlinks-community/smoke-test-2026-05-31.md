# jetlinks-community YuraScanner Smoke Test - 2026-05-31

## Scope

- Target: jetlinks-community
- Role: admin
- YuraScanner branch/commit: `yura/jetlinks-community` at `fa204e7 adaptation:mogu,mall,mindskip`
- Target status file: `/data/fcrawler_repos/jetlinks-community/.runtime/jetlinks-community/yura_smoke_20260531/status.json`
- Target run id: `yura_smoke_20260531`
- Start URL field: `status.json.url`
- Start URL: `http://localhost:24715/#/login`
- Output directory: `/home/lzn/fcrawler/baselines/yurascanner-jetlinks-community/output/runs/jetlinks-community-yura_smoke_20260531-admin-smoke-20260531T120343Z-1708292`

## Command

```bash
cd /home/lzn/fcrawler/baselines/yurascanner-jetlinks-community
STATUS=/data/fcrawler_repos/jetlinks-community/.runtime/jetlinks-community/yura_smoke_20260531/status.json
TASKFILE=/tmp/yura-jetlinks-wrapper-task.MGkd4l.txt
printf 'Confirm the JetLinks admin dashboard is reachable and stop.\n' > "$TASKFILE"
printf 'STOP\nSTOP\nSTOP\n' | \
  NO_PROXY=localhost,127.0.0.1,::1 \
  YURA_MANUAL=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_CRAWL_TIMEOUT_MINUTES=3 \
  YURA_TIMEOUT_MINUTES=5 \
  YURA_TASKFILE="$TASKFILE" \
  scripts/run-jetlinks-community.sh admin "$STATUS"
```

## Observed

- URL resolved: yes, wrapper read `http://localhost:24715/#/login` from `status.json.url`.
- Target startup: started fresh with `cd /data/fcrawler_repos/jetlinks-community && ./setup.sh yura_smoke_20260531`.
- Prewarm: disabled (`YURA_PREWARM_ASSETS=0` default).
- Login: yes. YuraScanner printed `[INFO] Logging in...`, then the browser content showed the authenticated JetLinks shell.
- Business page: yes. Current URL was `http://localhost:24715/#/iot/home`; visible page text included `JetLinks FCrawler`, `Administrator`, `Home`, `Notice Management`, and `Device Management`.
- Early YuraScanner flow: yes. One tiny task was loaded from `YURA_TASKFILE`; manual `STOP` ended the task.
- Early artifacts: yes. The output directory contains `[urls]`, `[forms]`, `autotasklist.txt`, `task_execution_log.csv`, and `task_generation_log.csv`.
- URL artifact sample: discovered admin routes included `/#/iot/home`, `/#/iot/notice/Config`, `/#/iot/device/Product`, `/#/iot/device/Instance`, and `/#/iot/rule-engine/Instance`.
- Fatal errors: none observed.
- Attack phase: not run (`YURA_SKIP_ATTACK=1`).

## Result

- Smoke status: passed.
- Ready for later formal run: yes, from a fresh JetLinks runtime.
- YuraScanner adaptation needed: no shared core changes. Wrapper/docs were added for repeatability.
- Remaining blocker: none for smoke. Formal LLM-backed crawl/attack was intentionally not executed.
- Later formal command candidate, not executed:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner-jetlinks-community
STATUS=/data/fcrawler_repos/jetlinks-community/.runtime/jetlinks-community/<fresh_run_id>/status.json
YURA_PHASE=formal \
YURA_API_TIMEOUT_MS=180000 \
NODE_OPTIONS="--max-old-space-size=49152" \
scripts/run-jetlinks-community.sh admin "$STATUS"
```
