# Running YuraScanner on mogu

## Start mogu

Each baseline run should use a fresh mogu deployment:

```bash
cd /data/fcrawler_repos/mogu
./setup.sh mogu_yura_web_001
STATUS=/data/fcrawler_repos/mogu/.runtime/mogu/mogu_yura_web_001/status.json
```

Dynamic host ports change on every run, so always pass the current run's `status.json`.

## LLM Provider

Use the same NewAPI/DeepSeek setup as the MindSkip and mall adaptations:

```dotenv
YURA_API_KEY=your-api-key
YURA_MODEL=deepseek-v4-pro
YURA_MODEL_ENDPOINT=https://newapi.llzzaa.com/v1
YURA_REASONING_SPLIT=false
```

`MINIMAX_API_KEY` is still accepted by the local YuraScanner compatibility layer, but DeepSeek/NewAPI remains the intended provider.

## Run Web Frontend

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
scripts/run-mogu.sh "$STATUS"
```

The wrapper runs `--autotask` by default, so YuraScanner generates the task catalog from mogu's UI.

For crawl-only/debug runs without the XSS attack phase:

```bash
YURA_SKIP_ATTACK=1 scripts/run-mogu.sh "$STATUS"
```

To limit only the crawl phase while still keeping the wrapper's total timeout:

```bash
YURA_CRAWL_TIMEOUT_MINUTES=20 YURA_SKIP_ATTACK=1 scripts/run-mogu.sh "$STATUS"
```

For debugging a specific path, a hand-written task file can be supplied explicitly:

```bash
YURA_TASKFILE=/path/to/tasks.txt YURA_SKIP_ATTACK=1 scripts/run-mogu.sh "$STATUS"
```

## Login Requirement

mogu requires a front-end user account for comment, profile, feedback, and reply workflows. The project README's manual flow is:

```text
click 登录 -> 注册 -> userA/userA/user123456/user123456 -> 注册
then login with userA/user123456
```

`scripts/run-mogu.sh` performs the registration step automatically through `raw_url` and then lets YuraScanner log in through the UI using:

```text
username: userA
password: user123456
```

To do the README flow manually, disable auto-registration:

```bash
YURA_REGISTER_USER=0 scripts/run-mogu.sh "$STATUS"
```

## Cold Asset Prewarm

Baseline-side asset prewarm is disabled by default. The target deployment's
manifest and `setup.sh` are responsible for preparing the instrumentation cache.

For legacy diagnostics only, prewarm can be enabled explicitly. It must not be
used to hide a manifest gap or an unprepared setup:

```bash
YURA_PREWARM_ASSETS=1 scripts/run-mogu.sh "$STATUS"
```

If the host is under heavy CPU load or the JS proxy is cold, the login trigger and post-login settle waits can be increased:

```bash
YURA_LOGIN_TRIGGER_WAIT_MS=45000 YURA_POST_LOGIN_SETTLE_MS=12000 scripts/run-mogu.sh "$STATUS"
```

## Outputs

Each invocation gets an isolated output directory:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/runs/mogu-<run_id>-web-<timestamp>-<pid>/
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

mogu coverage remains under the target deployment runtime directory:

```text
/data/fcrawler_repos/mogu/.runtime/mogu/<run_id>/
```
