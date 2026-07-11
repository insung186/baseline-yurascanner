# Running YuraScanner on mall

## Target

Current mall baseline testing supports both the front app and the admin SPA.

The mall deployment writes the instrumented app URL to `status.json` as `app_url` and `url`. The app wrapper starts from the login hash route:

```text
http://.../app/#/pages/public/login
```

Default app credentials:

```text
username: test
password: 123456
```

The admin wrapper uses `admin_url` and starts from:

```text
http://.../admin/#/login
```

Default admin credentials:

```text
username: test
password: 123456
```

## Start mall

Each baseline run should use a fresh mall deployment:

```bash
cd /data/fcrawler_repos/mall
./setup.sh mall_yura_app_001
STATUS=/data/fcrawler_repos/mall/.runtime/mall/mall_yura_app_001/status.json
```

Dynamic host ports change on every run, so always pass the current run's `status.json`.

## LLM Provider

Use NewAPI with DeepSeek, matching the MindSkip baseline setup:

```dotenv
YURA_API_KEY=your-api-key
YURA_MODEL=deepseek-v4-pro
YURA_MODEL_ENDPOINT=https://newapi.llzzaa.com/v1
YURA_REASONING_SPLIT=false
```

`MINIMAX_API_KEY` is accepted for compatibility with the local `.env`, but DeepSeek/NewAPI remains the intended provider.

## Run App Side

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
scripts/run-mall.sh app "$STATUS"
```

The wrapper runs `--autotask` by default so YuraScanner generates the task catalog from mall's UI.

For crawl-only/debug runs without the XSS attack phase:

```bash
YURA_SKIP_ATTACK=1 scripts/run-mall.sh app "$STATUS"
```

To limit only the crawl phase while still keeping the wrapper's total timeout:

```bash
YURA_CRAWL_TIMEOUT_MINUTES=20 YURA_SKIP_ATTACK=1 scripts/run-mall.sh app "$STATUS"
```

For debugging a single route or behavior, a hand-written task file can still be supplied explicitly:

```bash
YURA_TASKFILE=/path/to/tasks.txt YURA_SKIP_ATTACK=1 scripts/run-mall.sh app "$STATUS"
```

## Run Admin Side

Start a separate fresh mall deployment for the admin run, then:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
scripts/run-mall.sh admin "$STATUS"
```

For crawl-only/debug admin runs:

```bash
YURA_SKIP_ATTACK=1 scripts/run-mall.sh admin "$STATUS"
```

Baseline-side admin asset prewarm is disabled by default. The target deployment
must prepare its instrumentation cache before publishing `status.json`.

For legacy diagnostics only, it can be enabled explicitly; this must not be
used as a substitute for target setup or a complete manifest:

```bash
YURA_PREWARM_ASSETS=1 scripts/run-mall.sh admin "$STATUS"
```

If the host is under heavy CPU load, the browser-side login wait can be increased:

```bash
YURA_LOGIN_XHR_TIMEOUT_MS=120000 YURA_LOGIN_WAIT_MS=130000 scripts/run-mall.sh admin "$STATUS"
```

## Outputs

Each invocation gets an isolated output directory:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/runs/mall-<run_id>-<app|admin>-<timestamp>-<pid>/
```

Important files:

- `[urls] <timestamp>`
- `[forms] <timestamp>`
- `task_generation_log.csv`
- `task_execution_log.csv`
- `autotasklist.txt`
- `chat-histories/`
- `screenshots/`
- `[successful xss] <timestamp>` if the attack phase finds a payload

mall coverage remains under the target deployment runtime directory:

```text
/data/fcrawler_repos/mall/.runtime/mall/<run_id>/
```
