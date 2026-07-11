# Running YuraScanner on litemall

## Target

litemall is a Spring Boot + Vue mall target with two instrumented frontend surfaces:

- `status.json.app_url`: mobile storefront
- `status.json.admin_url`: admin console

Use the instrumented URLs for YuraScanner traffic. Use `raw_app_url` and `raw_admin_url` only for deployment debugging.

Default roles:

```text
app:   user123 / user123
admin: admin123 / admin123
```

Optional admin accounts from the target README:

```text
mall123 / mall123
promotion123 / promotion123
```

## Start litemall

Prefer a fresh target deployment for later formal runs:

```bash
cd /data/fcrawler_repos/litemall
./setup.sh litemall_yura_admin_001
STATUS=/data/fcrawler_repos/litemall/.runtime/litemall/litemall_yura_admin_001/status.json
```

Dynamic host ports change on every run, so always pass the current run's `status.json`.

During the 2026-05-31 smoke, a fresh `./setup.sh yura_smoke_20260531` attempt failed before writing `status.json` because the MySQL 5.7 container could not initialize Linux AIO (`InnoDB: io_setup() failed with EAGAIN`). The failed compose project was cleaned up, and the smoke used the already-running `/data/fcrawler_repos/litemall/.runtime/litemall/evo_0531_1/status.json`.

## LLM Provider

Use the same OpenAI-compatible provider setup as the other local adaptations:

```dotenv
YURA_API_KEY=your-api-key
YURA_MODEL=deepseek-v4-pro
YURA_MODEL_ENDPOINT=https://newapi.llzzaa.com/v1
YURA_REASONING_SPLIT=false
```

`OPENAI_API_KEY` and `MINIMAX_API_KEY` are also accepted by the local compatibility layer. Do not write real provider keys into this file.

## Smoke Command

For the cheapest no-LLM admin smoke:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | \
  YURA_PHASE=smoke \
  YURA_MANUAL=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_SMOKE_TASK=1 \
  YURA_TIMEOUT_MINUTES=3 \
  YURA_CRAWL_TIMEOUT_MINUTES=2 \
  scripts/run-litemall.sh admin "$STATUS"
```

This verifies status parsing, login, the authenticated dashboard, and early
YuraScanner artifacts without invoking the attack phase. Baseline-side asset
prewarm is disabled by default.

## Run Admin

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
scripts/run-litemall.sh admin "$STATUS"
```

For crawl-only/debug runs without the XSS attack phase:

```bash
YURA_SKIP_ATTACK=1 scripts/run-litemall.sh admin "$STATUS"
```

For a hand-written task file:

```bash
YURA_TASKFILE=/path/to/tasks.txt YURA_SKIP_ATTACK=1 scripts/run-litemall.sh admin "$STATUS"
```

## Run App

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
scripts/run-litemall.sh app "$STATUS"
```

For a no-LLM storefront smoke:

```bash
printf 'STOP\n' | \
  YURA_PHASE=smoke \
  YURA_MANUAL=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_SMOKE_TASK=1 \
  YURA_TIMEOUT_MINUTES=3 \
  YURA_CRAWL_TIMEOUT_MINUTES=2 \
  scripts/run-litemall.sh app "$STATUS"
```

The app side was not smoked during this adaptation task.

## Outputs

Each wrapper invocation gets an isolated output directory:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/runs/litemall-<run_id>-<app|admin>-<phase>-<timestamp>-<pid>/
```

Important files:

- `[urls] <timestamp>`
- `[forms] <timestamp>`
- `task_generation_log.csv`
- `task_execution_log.csv`
- `autotasklist.txt`
- `prewarm-assets.txt` when prewarm is enabled
- `chat-histories/` for LLM or manual prompts
- `screenshots/` when `YURA_SCREENSHOT=1`

litemall coverage remains under the target deployment runtime directory:

```text
/data/fcrawler_repos/litemall/.runtime/litemall/<run_id>/
```

## Actions To Avoid

Avoid destructive or noisy admin workflows during smoke and early formal checks: deleting users, goods, orders, brands, categories, coupons, topics, ads, roles, storage objects, or logs; changing global config; exporting/importing large data; and forcing order shipment/refund/aftersale state transitions unless a formal experiment explicitly needs them.
