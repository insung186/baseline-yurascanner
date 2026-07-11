# Running YuraScanner on Halo

## Target

Halo is a Java/Spring and Vue CMS target. The FCrawler deployment exposes Halo through the JavaScript instrumentation proxy and writes the current dynamic ports to `status.json`.

Use instrumented URL fields for crawler traffic:

```text
admin: status.json admin_url, app_url, or url
login: status.json login_url, admin_url, or url
site:  instrumented origin derived from app_url or url
setup: status.json setup_url, app_url, or url
```

The current `setup.sh` initializes Halo through `/system/setup` with the prepared administrator account:

```text
username: admin
password: admin
email: admin@example.com
```

## Start Halo

Follow the `fcrawler_repos/AGENTS.md` contract by invoking the target setup from the experiment workspace, not from inside the target directory:

```bash
cd /home/lzn/fcrawler
/home/lzn/fcrawler/fcrawler_repos/halo/setup.sh yura_smoke_20260702
STATUS=/home/lzn/fcrawler/.runtime/halo/yura_smoke_20260702/status.json
```

Dynamic ports change on every run, so always pass the current run's `status.json`.

## LLM Provider

The wrapper loads `baselines/yurascanner/.env` when present. For non-manual LLM runs, provide one of these keys in the environment:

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
  YURA_TIMEOUT_MINUTES=2 \
  YURA_CRAWL_TIMEOUT_MINUTES=0.1 \
  scripts/run-halo.sh admin "$STATUS"
```

This verifies that the wrapper reads `admin_url` from `status.json`, YuraScanner starts Chrome, the prepared administrator login is usable, the crawl stops early, and the attack phase is skipped.

## Other Surfaces

Use `login` to start from the login page and let YuraScanner perform the same prepared administrator login:

```bash
YURA_SKIP_ATTACK=1 scripts/run-halo.sh login "$STATUS"
```

Use `site` for the public site origin:

```bash
YURA_SKIP_ATTACK=1 YURA_NO_LOGIN=1 scripts/run-halo.sh site "$STATUS"
```

Use `setup` only for runtimes where the first-run setup page is intentionally still available:

```bash
YURA_SKIP_ATTACK=1 YURA_NO_LOGIN=1 scripts/run-halo.sh setup "$STATUS"
```

## Outputs

Each wrapper invocation gets an isolated output directory:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/runs/halo-<run_id>-<role>-<phase>-<timestamp>-<pid>/
```

Halo coverage and target runtime artifacts remain under the experiment workspace:

```text
/home/lzn/fcrawler/.runtime/halo/<run_id>/
```

## Actions To Avoid

During smoke, avoid destructive or noisy workflows such as deleting users, posts, comments, themes, plugins, attachments, or changing global site settings. Do not run the XSS attack phase, full crawl, coverage analysis, or performance comparison unless a later task explicitly asks for it.

## BlackWidow Compatibility

Halo admin currently needs `YURA_SKIP_BLACKWIDOW_EVENT_WRAPPER=1`, which `scripts/run-halo.sh admin` enables by default. This skips only BlackWidow's `addEventListener` wrapper; the JS proxy coverage path remains the instrumented `status.json` URL.

## Later Formal Candidate

Not executed during smoke:

```bash
cd /home/lzn/fcrawler
/home/lzn/fcrawler/fcrawler_repos/halo/setup.sh yura_admin_001
STATUS=/home/lzn/fcrawler/.runtime/halo/yura_admin_001/status.json

cd /home/lzn/fcrawler/baselines/yurascanner
YURA_PHASE=formal \
YURA_SKIP_ATTACK=1 \
scripts/run-halo.sh admin "$STATUS"
```
