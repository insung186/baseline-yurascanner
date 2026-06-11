# Running YuraScanner on Halo

## Target

Halo is a Java/Spring and Vue CMS target. The prepared FCrawler deployment exposes the first-run setup page, admin console, and login page through the JavaScript instrumentation proxy.

Prefer instrumented URL fields for crawler traffic:

```text
setup: status.json setup_url, app_url, or url
admin: status.json admin_url
login: status.json login_url
site:  instrumented origin derived from app_url or url
```

The deployment does not seed a default Halo account. For a fresh run, the cheapest smoke path is the `setup` role. Only use `admin` or `login` after an operator has completed Halo first-run initialization and supplies credentials through environment variables.

## Start Halo

Use the existing FCrawler setup contract:

```bash
cd /data/fcrawler_repos/halo
./setup.sh yura_smoke_20260531
STATUS=/data/fcrawler_repos/halo/.runtime/halo/yura_smoke_20260531/status.json
```

Dynamic ports change on every run, so always pass the current run's `status.json`.

## LLM Provider

Use the same provider environment as the other local YuraScanner adaptations:

```dotenv
YURA_API_KEY=your-api-key
YURA_MODEL=deepseek-v4-pro
YURA_MODEL_ENDPOINT=https://newapi.llzzaa.com/v1
YURA_REASONING_SPLIT=false
```

`OPENAI_API_KEY` and `MINIMAX_API_KEY` are also accepted. Do not write real provider keys into this file.

## Smoke Command

For the cheapest no-LLM smoke, use manual mode, a generated benign task, no screenshots, and no attack phase:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | \
  YURA_PHASE=smoke \
  YURA_MANUAL=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_SMOKE_TASK=1 \
  YURA_TIMEOUT_MINUTES=1 \
  YURA_CRAWL_TIMEOUT_MINUTES=0.01 \
  scripts/run-halo.sh setup "$STATUS"
```

This verifies that YuraScanner starts, resolves the current instrumented setup URL from `status.json`, Chrome can open the Halo setup page, and early artifacts are written.

## Run After Initialization

After Halo first-run setup has created an administrator, pass credentials through the environment:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
YURA_USERNAME=<admin-user> \
YURA_PASSWORD=<admin-password> \
YURA_SKIP_ATTACK=1 \
scripts/run-halo.sh admin "$STATUS"
```

For the local login page:

```bash
YURA_USERNAME=<admin-user> \
YURA_PASSWORD=<admin-password> \
YURA_SKIP_ATTACK=1 \
scripts/run-halo.sh login "$STATUS"
```

For the public site after initialization:

```bash
YURA_SKIP_ATTACK=1 scripts/run-halo.sh site "$STATUS"
```

## Outputs

Each wrapper invocation gets an isolated output directory:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/runs/halo-<run_id>-<role>-<phase>-<timestamp>-<pid>/
```

Halo coverage remains under the target deployment runtime directory:

```text
/data/fcrawler_repos/halo/.runtime/halo/<run_id>/
```

## Actions To Avoid

During smoke, do not complete first-run setup unless that is explicitly part of a separate preparation task. Avoid destructive or noisy workflows such as deleting users, posts, comments, themes, plugins, attachments, or changing global site settings.
