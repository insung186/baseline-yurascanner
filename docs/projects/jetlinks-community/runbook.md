# Running YuraScanner on jetlinks-community

## Target

jetlinks-community exposes one crawler-facing admin UI.

Use `status.json.url` as the YuraScanner start URL. It points to the JS-instrumented JetLinks UI and already includes the login hash route:

```text
http://localhost:<dynamic-port>/#/login
```

Default admin credentials are read from `status.json.accounts.admin` by the wrapper. The raw URL fields are only for deployment debugging.

JetLinks loads business pages as bundled micro-frontends under `/ui/<module>/index.html` on the same origin. The first instrumented page load can be slow while the JS proxy streams and caches large bundles.

## Start jetlinks-community

Each baseline run should use a fresh JetLinks deployment:

```bash
cd /data/fcrawler_repos/jetlinks-community
./setup.sh yura_admin_001
STATUS=/data/fcrawler_repos/jetlinks-community/.runtime/jetlinks-community/yura_admin_001/status.json
```

Dynamic host ports change on every run, so always pass the current run's `status.json`.

## LLM Provider

Use the local `.env` or shell environment for provider credentials. Do not write API keys into commands, docs, or target files.

The wrapper accepts the same provider settings as the existing FCrawler YuraScanner wrappers:

```dotenv
YURA_API_KEY=your-api-key
YURA_MODEL=deepseek-v4-pro
YURA_MODEL_ENDPOINT=https://newapi.llzzaa.com/v1
YURA_REASONING_SPLIT=false
```

## Smoke Run

For a smoke-only run that avoids the attack phase and stops after confirming the authenticated shell:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
TASKFILE="$(mktemp /tmp/yura-jetlinks-task.XXXXXX.txt)"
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

This smoke path uses manual mode so no LLM call is needed. It should stop once the YuraScanner page abstraction shows the logged-in JetLinks shell.

## Formal Candidate

Not executed during adaptation:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
YURA_PHASE=formal \
YURA_API_TIMEOUT_MS=180000 \
NODE_OPTIONS="--max-old-space-size=49152" \
scripts/run-jetlinks-community.sh admin "$STATUS"
```

The wrapper uses `--autotask` when `YURA_TASKFILE` is not set. By default it leaves screenshots off for JetLinks; set `YURA_SCREENSHOT=1` only when screenshot artifacts are required.

## Outputs

Each wrapper invocation creates an isolated directory:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/runs/jetlinks-community-<run_id>-admin-<phase>-<timestamp>-<pid>/
```

Important early artifacts:

- `[urls] <timestamp>`
- `[forms] <timestamp>`
- `autotasklist.txt`
- `task_execution_log.csv`
- `task_generation_log.csv`
- `chat-histories/` when an LLM-backed run is used
- `screenshots/` when `YURA_SCREENSHOT=1`

JetLinks frontend and backend coverage remain under the target runtime directory:

```text
/data/fcrawler_repos/jetlinks-community/.runtime/jetlinks-community/<run_id>/
```

## Caveats

- Use a fresh `./setup.sh <run_id>` per later formal run.
- `YURA_LOGIN_XHR_TIMEOUT_MS`, `YURA_LOGIN_WAIT_MS`, and `YURA_POST_LOGIN_SETTLE_MS` default to longer JetLinks-friendly values in the wrapper.
- `YURA_PREWARM_ASSETS=0` is the default. Optional entry prewarm can be enabled with `YURA_PREWARM_ASSETS=1`, but the root shell can be slow through the JS proxy.
- Avoid destructive actions such as deleting users, menus, protocols, products, gateways, logs, or forcing sessions offline.
