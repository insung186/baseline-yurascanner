# Running YuraScanner on Jeepay

## Target

Jeepay exposes two normal crawler surfaces:

- Manager operations platform: `status.json.url`
- Merchant platform: `status.json.merchant_url`

Do not use `status.json.cashier_url` as a primary seed for ordinary crawler runs. The cashier root normally needs a generated order token.

Default accounts from the Jeepay deployment notes:

- Manager: `jeepay / jeepay123`
- Merchant: `crawler_mch / jeepay666`

Run manager and merchant in separate fresh target setups or separate browser contexts so role sessions do not collide.

## Start Jeepay

Use the prepared FCrawler deployment:

```bash
cd /data/fcrawler_repos/jeepay
./setup.sh jeepay_yura_manager_001
STATUS=/data/fcrawler_repos/jeepay/.runtime/jeepay/jeepay_yura_manager_001/status.json
```

Dynamic host ports change for every run, so always pass the current `status.json`.

## Smoke Command

This smoke command uses manual mode, a one-line safe task, no screenshots, and skips the attack phase. It should stop after YuraScanner reaches the authenticated dashboard and accepts `STOP`.

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | \
YURA_MANUAL=1 \
YURA_SKIP_ATTACK=1 \
YURA_SCREENSHOT=0 \
YURA_TIMEOUT_MINUTES=3 \
YURA_CRAWL_TIMEOUT_MINUTES=1 \
YURA_TASKFILE=docs/projects/jeepay/smoke-tasks.txt \
scripts/run-jeepay.sh manager "$STATUS"
```

The merchant smoke command is the same shape:

```bash
printf 'STOP\n' | \
YURA_MANUAL=1 \
YURA_SKIP_ATTACK=1 \
YURA_SCREENSHOT=0 \
YURA_TIMEOUT_MINUTES=3 \
YURA_CRAWL_TIMEOUT_MINUTES=1 \
YURA_TASKFILE=docs/projects/jeepay/smoke-tasks.txt \
scripts/run-jeepay.sh merchant "$STATUS"
```

## Formal Command Candidate

Not executed during smoke adaptation:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
YURA_PHASE=formal scripts/run-jeepay.sh manager "$STATUS"
YURA_PHASE=formal scripts/run-jeepay.sh merchant "$STATUS"
```

Use separate fresh Jeepay deployments for manager and merchant formal runs unless the runner provides strict browser/session isolation.

## Outputs

Each invocation creates an isolated output directory:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/runs/jeepay-<run_id>-<manager|merchant>-<phase>-<timestamp>-<pid>/
```

Jeepay coverage remains under the target runtime:

```text
/data/fcrawler_repos/jeepay/.runtime/jeepay/<run_id>/
```

## Caveats

- Captcha validation is disabled by the Jeepay FCrawler deployment by default, but the login page still renders the captcha field.
- Baseline-side JS/CSS prewarm is disabled by default. If a cold-cache problem
  must be diagnosed, enable it explicitly with `YURA_PREWARM_ASSETS=1`; do not
  use it as a substitute for target setup or manifest coverage.
- Avoid destructive actions such as deleting merchants, users, apps, payment interfaces, logs, or submitting real-looking refunds/transfers.
