# Running YuraScanner on ruoyi-vue-pro

## Target

Use the FCrawler deployment at `/data/fcrawler_repos/ruoyi-vue-pro`.

YuraScanner should use the instrumented backend admin surface from `status.json`:

```text
admin: admin_url -> /admin/index
```

Do not use `raw_admin_url` or `raw_url` for crawler traffic except deployment debugging. The H5/app surface is not enabled for YuraScanner by default because the target README says there is no usable seeded member account.

## Start ruoyi-vue-pro

Each baseline run should use a fresh deployment:

```bash
cd /data/fcrawler_repos/ruoyi-vue-pro
./setup.sh ruoyi_vue_pro_yura_admin_001
STATUS=/data/fcrawler_repos/ruoyi-vue-pro/.runtime/ruoyi-vue-pro/ruoyi_vue_pro_yura_admin_001/status.json
```

Dynamic host ports change on every run, so always pass the current run's `status.json`.

## Login

The admin login uses:

```text
tenant: 芋道源码
username: admin
password: admin123
```

`scripts/run-ruoyi-vue-pro.sh` performs a prelogin by calling the admin API, resolving the tenant id, storing `tenantId`, `ACCESS_TOKEN`, and `REFRESH_TOKEN` in an isolated Chrome profile, and then starting YuraScanner at `/admin/index`. This avoids changing shared YuraScanner login code.

The wrapper also enables a ruoyi-vue-pro-only readiness wait by default. It writes a temporary Puppeteer preload into the run output directory and starts YuraScanner with `NODE_OPTIONS=--require=<preload>`. The preload wraps Yura's `page.goto()` calls for the admin URL and waits until the Vue admin shell is fully loaded, visible loading masks are gone, and visible clickable elements exist. This keeps autotask startup from sampling the SPA while it is still on the blank/loading state.

Override knobs:

```bash
YURA_TENANT_NAME='芋道源码'
YURA_USERNAME=admin
YURA_PASSWORD=admin123
YURA_RUOYI_VUE_PRO_PRELOGIN=1
YURA_RUOYI_VUE_PRO_READY_WAIT=1
YURA_RUOYI_VUE_PRO_READY_TIMEOUT_MS=60000
YURA_RUOYI_VUE_PRO_READY_MIN_CLICKABLES=3
YURA_RUOYI_VUE_PRO_READY_REQUIRED=1
```

## Smoke Command

For the cheapest no-LLM smoke, use manual mode, one benign task, no screenshots, and no attack phase:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | \
  YURA_PHASE=smoke \
  YURA_MANUAL=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_TIMEOUT_MINUTES=3 \
  YURA_CRAWL_TIMEOUT_MINUTES=1 \
  YURA_TASK='Open the ruoyi-vue-pro admin home page and stop.' \
  scripts/run-ruoyi-vue-pro.sh admin "$STATUS"
```

This verifies target reachability, admin prelogin, Chrome profile reuse, YuraScanner startup, and early output artifacts.

## Run Admin

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
scripts/run-ruoyi-vue-pro.sh admin "$STATUS"
```

For crawl-only/debug runs without the XSS attack phase:

```bash
YURA_SKIP_ATTACK=1 scripts/run-ruoyi-vue-pro.sh admin "$STATUS"
```

To keep smoke/debug output separate:

```bash
YURA_PHASE=smoke YURA_SKIP_ATTACK=1 scripts/run-ruoyi-vue-pro.sh admin "$STATUS"
```

## Outputs

Each wrapper invocation gets an isolated output directory:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/runs/ruoyi-vue-pro-<run_id>-<role>-<phase>-<timestamp>-<pid>/
```

Important early files:

- `[urls] <timestamp>`
- `[forms] <timestamp>`
- `task_generation_log.csv`
- `task_execution_log.csv`
- `autotasklist.txt`
- `taskfile.txt` when `YURA_TASK` is used

Target coverage remains under:

```text
/data/fcrawler_repos/ruoyi-vue-pro/.runtime/ruoyi-vue-pro/<run_id>/
```

## Actions To Avoid

Avoid destructive or noisy workflows: deleting users, roles, departments, tenants, menus, jobs, OAuth clients, configuration, generated code, WMS/IM records, logs, cache entries, online sessions, or changing passwords/global settings. Avoid unsupported member/mall/pay/crm/erp/iot/mes flows unless the target deployment is explicitly extended.

## Later Formal Candidate

Not executed during smoke:

```bash
cd /data/fcrawler_repos/ruoyi-vue-pro
./setup.sh ruoyi_vue_pro_yura_admin_001
STATUS=/data/fcrawler_repos/ruoyi-vue-pro/.runtime/ruoyi-vue-pro/ruoyi_vue_pro_yura_admin_001/status.json

cd /home/lzn/fcrawler/baselines/yurascanner
scripts/run-ruoyi-vue-pro.sh admin "$STATUS"
```

Run a full attack/formal experiment only when explicitly requested.
