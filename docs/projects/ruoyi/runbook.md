# Running YuraScanner on RuoYi

## Target

RuoYi is a Spring Boot, Shiro, Thymeleaf, MyBatis, Druid, Quartz, and MySQL target.

Use `status.json.url` for normal baseline traffic. It points to the instrumented `/login` page and preserves frontend JavaScript coverage. Do not use `raw_url` for crawler runs except deployment debugging.

Normal roles:

```text
admin: admin / admin123
user:  ry / admin123
```

The Druid monitor is debug-only:

```text
druid: ruoyi / 123456
```

## Start RuoYi

Each baseline run should use a fresh RuoYi deployment:

```bash
cd /data/fcrawler_repos/RuoYi
./setup.sh ruoyi_yura_admin_001
STATUS=/data/fcrawler_repos/RuoYi/.runtime/ruoyi/ruoyi_yura_admin_001/status.json
```

Dynamic host ports change on every run, so always pass the current run's `status.json`.

## LLM Provider

Use the same NewAPI/DeepSeek setup as the other local YuraScanner adaptations:

```dotenv
YURA_API_KEY=your-api-key
YURA_MODEL=deepseek-v4-pro
YURA_MODEL_ENDPOINT=https://newapi.llzzaa.com/v1
YURA_REASONING_SPLIT=false
```

`OPENAI_API_KEY` and `MINIMAX_API_KEY` are also accepted by the local compatibility layer. Do not write real provider keys into this file.

## Smoke Command

For the cheapest no-LLM smoke, use manual mode, one benign task, no screenshots, and no attack phase:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | \
  YURA_PHASE=smoke \
  YURA_MANUAL=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_TASK='Review the administrator dashboard.' \
  YURA_TIMEOUT_MINUTES=2 \
  YURA_CRAWL_TIMEOUT_MINUTES=1 \
  scripts/run-ruoyi.sh admin "$STATUS"
```

This should be enough to verify that YuraScanner starts, Chrome opens the instrumented URL, the login form accepts `admin/admin123`, and early output artifacts are written.

## Run Admin

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
scripts/run-ruoyi.sh admin "$STATUS"
```

For crawl-only/debug runs without the XSS attack phase:

```bash
YURA_SKIP_ATTACK=1 scripts/run-ruoyi.sh admin "$STATUS"
```

To limit only the crawl phase while keeping the wrapper's total timeout:

```bash
YURA_CRAWL_TIMEOUT_MINUTES=20 YURA_SKIP_ATTACK=1 scripts/run-ruoyi.sh admin "$STATUS"
```

For a hand-written task file:

```bash
YURA_TASKFILE=/path/to/tasks.txt YURA_SKIP_ATTACK=1 scripts/run-ruoyi.sh admin "$STATUS"
```

For a one-line smoke/debug task without creating a separate task file:

```bash
YURA_TASK='Review the administrator dashboard.' YURA_SKIP_ATTACK=1 scripts/run-ruoyi.sh admin "$STATUS"
```

## Run User

Run the lower-privilege user as a separate fresh setup when possible:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
scripts/run-ruoyi.sh user "$STATUS"
```

Do not switch between `admin` and `ry` in the same browser profile unless cookies, local storage, and session storage are cleared first.

## Druid Monitor

The wrapper supports the debug monitor when explicitly needed:

```bash
scripts/run-ruoyi.sh druid "$STATUS"
```

Do not treat the Druid monitor as a normal RuoYi application session.

## Outputs

Each wrapper invocation gets an isolated output directory:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/runs/ruoyi-<run_id>-<role>-<phase>-<timestamp>-<pid>/
```

For smoke, set `YURA_PHASE=smoke` so the output is clearly separate from later formal runs.

Important files:

- `[urls] <timestamp>`
- `[forms] <timestamp>`
- `task_generation_log.csv`
- `task_execution_log.csv`
- `autotasklist.txt`
- `chat-histories/`
- `screenshots/` when `YURA_SCREENSHOT=1`

RuoYi coverage remains under the target deployment runtime directory:

```text
/data/fcrawler_repos/RuoYi/.runtime/ruoyi/<run_id>/
```

## Actions To Avoid

Avoid destructive or noisy workflows: deleting users, roles, departments, menus, notices, jobs, generated tables, logs, cache, or online sessions; forcing sessions offline; changing passwords or global config; and running large export/import or code generation operations.
