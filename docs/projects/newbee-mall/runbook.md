# Running YuraScanner on newbee-mall

## Target

newbee-mall exposes two instrumented frontend surfaces in `status.json`:

- `app_url`: storefront Vue 3 app
- `admin_url`: Vue 3 admin console

Use the instrumented URLs for crawler traffic. Use `raw_app_url` and `raw_admin_url` only for deployment debugging.

Default accounts from the FCrawler deployment:

```text
app:   13700002703 / 123456
admin: admin / 123456
```

## Start newbee-mall

Each formal baseline run should use a fresh target deployment:

```bash
cd /data/fcrawler_repos/newbee-mall
./setup.sh yura_newbee_001
STATUS=/data/fcrawler_repos/newbee-mall/.runtime/newbee-mall/yura_newbee_001/status.json
```

Dynamic host ports change on every run, so always pass the current run's `status.json`.

## Wrapper

The project wrapper is:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
scripts/run-newbee-mall.sh <app|admin> "$STATUS"
```

The app role starts from `#/home`. YuraScanner can open the visible login entry when the browser is unauthenticated, then returns to the storefront home page.

The admin role starts from `#/dashboard`, not `#/login`. newbee-mall admin redirects unauthenticated browsers to login; after login, its frontend hard-jumps to `/`, which Nginx routes to `/app/`. Starting from dashboard lets YuraScanner's second visit return to the admin business page with the stored token.

Override the start hash only for debugging:

```bash
YURA_START_HASH='#/login' scripts/run-newbee-mall.sh app "$STATUS"
YURA_START_HASH='#/dashboard' scripts/run-newbee-mall.sh admin "$STATUS"
```

## Smoke Commands

No-LLM app smoke:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | \
  YURA_MANUAL=1 \
  YURA_SMOKE_TASK=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_TIMEOUT_MINUTES=4 \
  scripts/run-newbee-mall.sh app "$STATUS"
```

No-LLM admin smoke:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | \
  YURA_MANUAL=1 \
  YURA_SMOKE_TASK=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_TIMEOUT_MINUTES=4 \
  scripts/run-newbee-mall.sh admin "$STATUS"
```

Both commands use one benign task and stop at the first manual prompt. They do not run the XSS attack phase.

## Formal Candidates

Later formal app run, not executed during adaptation:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
YURA_PHASE=formal scripts/run-newbee-mall.sh app /data/fcrawler_repos/newbee-mall/.runtime/newbee-mall/<fresh_run_id>/status.json
```

Later formal admin run, not executed during adaptation:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
YURA_PHASE=formal scripts/run-newbee-mall.sh admin /data/fcrawler_repos/newbee-mall/.runtime/newbee-mall/<fresh_run_id>/status.json
```

## Outputs

Each invocation writes an isolated output directory:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/runs/newbee-mall-<run_id>-<app|admin>-<phase>-<timestamp>-<pid>/
```

Target coverage remains under:

```text
/data/fcrawler_repos/newbee-mall/.runtime/newbee-mall/<run_id>/
```

## Caveats

- Do not start admin formal runs from `#/login` unless debugging the login redirect itself; use the wrapper default `#/dashboard`.
- Avoid destructive admin workflows during later task selection: deleting goods, users, orders, categories, carousel records, index config records, or changing admin passwords.
- Set `YURA_PREWARM_ASSETS=1` if a cold JS proxy makes first-page loading slow. The wrapper can prewarm role-specific built JS/CSS assets through the instrumented URL.
