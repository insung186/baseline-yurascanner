# Running YuraScanner on DataEase

## Prerequisites

Use the prepared FCrawler DataEase deployment under:

```bash
/data/fcrawler_repos/dataease
```

The YuraScanner wrapper expects Node 18 at:

```bash
/home/lzn/fcrawler/.tools/node-v18.20.8-linux-x64
```

and Chrome at:

```bash
/usr/bin/google-chrome
```

If running from a temporary YuraScanner worktree that does not have its own `node_modules`, the wrapper can reuse the main workspace dependency directory at `/home/lzn/fcrawler/baselines/yurascanner/node_modules`.

## Start DataEase

Use an existing active run or start a fresh one with the target's existing setup contract:

```bash
cd /data/fcrawler_repos/dataease
./setup.sh yura_smoke_20260531
STATUS=/data/fcrawler_repos/dataease/.runtime/dataease/yura_smoke_20260531/status.json
```

Dynamic host ports change on every run, so always pass the current `status.json`.

## Target Surface

DataEase exposes one authenticated admin SPA surface. `status.json` provides `login_url`, `app_url`, and `url`; the login route is the Vue hash route:

```text
<login_url>#/login
```

Default credentials from the DataEase deployment README:

```text
username: admin
password: DataEase@123456
```

There is no separate public frontend role in this FCrawler deployment.

## Smoke Command

This is the minimal smoke command used for adaptation. It skips attack, avoids screenshots, uses one hand-written task, and feeds `STOP` in manual mode:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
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

The expected early proof point is that YuraScanner logs in, reaches `#/workbranch/index`, prints the dashboard page abstraction, accepts `STOP`, and exits normally without entering the attack phase.

## LLM Provider

For later non-manual runs, use the same NewAPI/DeepSeek settings as the current adapted YuraScanner branch:

```dotenv
YURA_API_KEY=your-api-key
YURA_MODEL=deepseek-v4-pro
YURA_MODEL_ENDPOINT=https://newapi.llzzaa.com/v1
YURA_REASONING_SPLIT=false
```

## Later Formal Candidate

Not executed during smoke:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
YURA_PHASE=formal \
YURA_API_TIMEOUT_MS=180000 \
YURA_SCREENSHOT=0 \
scripts/run-dataease.sh admin "$STATUS"
```

For a later crawl-only debug run without XSS attack:

```bash
YURA_PHASE=debug YURA_SKIP_ATTACK=1 scripts/run-dataease.sh admin "$STATUS"
```

## Outputs

The wrapper creates an isolated YuraScanner output directory per invocation:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/runs/dataease-<run_id>-admin-<phase>-<timestamp>-<pid>/
```

Important YuraScanner files include:

- `[urls] <timestamp>`
- `[forms] <timestamp>`
- `task_generation_log.csv`
- `task_execution_log.csv`
- `autotasklist.txt`
- `chat-histories/`
- `screenshots/` when `YURA_SCREENSHOT` is enabled

DataEase frontend/backend coverage remains under the target runtime directory:

```text
/data/fcrawler_repos/dataease/.runtime/dataease/<run_id>/
```
