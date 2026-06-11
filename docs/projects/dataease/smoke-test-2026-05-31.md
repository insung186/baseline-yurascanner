# DataEase YuraScanner Smoke Test - 2026-05-31

## Scope

- Target: DataEase (`/data/fcrawler_repos/dataease`)
- Role: admin
- YuraScanner branch/commit: `yura/dataease` at `fa204e7`
- Target status file: `/data/fcrawler_repos/dataease/.runtime/dataease/evo_0531_3/status.json`
- Start URL field: `login_url` plus `#/login`
- Output directory: `/home/lzn/fcrawler/baselines/yurascanner-dataease/output/runs/dataease-evo_0531_3-admin-smoke-20260531T121053Z-1822356`

## Command

Direct no-wrapper smoke run, executed before adding the wrapper:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner-dataease
RUN_ID=evo_0531_3
RUN_TS="$(date -u +%Y%m%dT%H%M%SZ)"
OUTDIR="/home/lzn/fcrawler/baselines/yurascanner-dataease/output/runs/dataease-${RUN_ID}-admin-smoke-${RUN_TS}-$$"
TASKFILE="$OUTDIR/dataease-smoke-task.txt"
mkdir -p "$OUTDIR"
printf 'Confirm the DataEase dashboard is reachable.\n' >"$TASKFILE"
printf 'STOP\n' | \
  NODE_PATH=/home/lzn/fcrawler/baselines/yurascanner/node_modules \
  PUPPETEER_EXECUTABLE_PATH=/usr/bin/google-chrome \
  YURA_LOGIN_FORM_WAIT_MS=60000 \
  YURA_LOGIN_WAIT_MS=90000 \
  YURA_POST_LOGIN_SETTLE_MS=8000 \
  /usr/bin/timeout 180s \
  /home/lzn/fcrawler/.tools/node-v18.20.8-linux-x64/bin/node src/main.js \
    'http://localhost:33606/#/login' \
    --username admin \
    --password 'DataEase@123456' \
    --headless \
    --manual \
    --no-attack \
    --taskfile "$TASKFILE" \
    --crawl-timeout 1 \
    --timeout 2 \
    --output-dir "$OUTDIR"
```

Wrapper smoke run, executed after adding `scripts/run-dataease.sh`:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner-dataease
STATUS=/data/fcrawler_repos/dataease/.runtime/dataease/evo_0531_3/status.json
printf 'Confirm the DataEase dashboard is reachable.\n' >/tmp/dataease-yura-smoke-task.txt
printf 'STOP\n' | \
  YURA_MANUAL=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_TASKFILE=/tmp/dataease-yura-smoke-task.txt \
  YURA_TIMEOUT_MINUTES=2 \
  YURA_CRAWL_TIMEOUT_MINUTES=1 \
  scripts/run-dataease.sh admin "$STATUS"
```

Wrapper output directory:

```text
/home/lzn/fcrawler/baselines/yurascanner-dataease/output/runs/dataease-evo_0531_3-admin-smoke-20260531T121053Z-1822356
```

## Observed

- URL resolved: `http://localhost:33606/#/login`
- Prewarm: not used
- Login: succeeded; browser reached `http://localhost:33606/#/workbranch/index`
- Business page: DataEase workbench/dashboard page rendered with labels including `工作台`, `仪表板`, `数据大屏`, and `数据准备`
- Early YuraScanner flow: generated one supplied task, printed the current browser content abstraction, accepted manual `STOP`, and exited normally
- Early artifacts: `[urls]`, `[forms]`, `autotasklist.txt`, `task_execution_log.csv`, and `task_generation_log.csv`
- Fatal errors: none
- Nonfatal note: YuraScanner aborted one same-host-restricted navigation to `https://maxkb.fit2cloud.com/ui/chat/2ddd8b594ce09dbb?mode=embed`

## Result

- Smoke status: passed
- Ready for later formal run: yes, from YuraScanner startup/login/early-flow perspective
- Remaining blocker: none for smoke; later formal runs need a configured LLM provider key
- Later formal command candidate, not executed:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner-dataease
STATUS=/data/fcrawler_repos/dataease/.runtime/dataease/<run_id>/status.json
YURA_PHASE=formal \
YURA_API_TIMEOUT_MS=180000 \
YURA_SCREENSHOT=0 \
scripts/run-dataease.sh admin "$STATUS"
```
