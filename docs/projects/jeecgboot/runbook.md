# JeecgBoot YuraScanner Runbook

## Scope

- Target: `/data/fcrawler_repos/JeecgBoot`
- Role: `admin`
- YuraScanner branch: current integration checkout containing this file
- Adaptation source branch/worktree: `yura/jeecgboot`
- Base adaptation commit: `fa204e7` (`mogu-mall-mindskip`)
- Wrapper: `scripts/run-jeecgboot.sh`

## Target Runtime

Start a fresh prepared FCrawler runtime only through the existing target contract:

```bash
cd /data/fcrawler_repos/JeecgBoot
./setup.sh yura_smoke_20260531
```

Read the current status file before each run:

```text
/data/fcrawler_repos/JeecgBoot/.runtime/jeecgboot/<run_id>/status.json
```

Important fields:

- `url`: instrumented frontend URL; default wrapper start route is `<url base>/dashboard/analysis`
- `raw_api_url`: raw backend API used only for wrapper prelogin
- `api_url`: instrumented API fallback if `raw_api_url` is absent

Default account from target docs:

```text
username: admin
password: 123456
```

## Wrapper Behavior

JeecgBoot's normal UI login uses a graph captcha. The wrapper avoids project source or YuraScanner core changes by:

1. Calling raw `/sys/mLogin` with the default admin account to obtain an ephemeral token.
2. Opening the instrumented frontend `tokenLogin` route in an isolated Chrome profile.
3. Waiting until frontend auth state is stored and `/dashboard/analysis` is reachable.
4. Running YuraScanner with that isolated profile and no UI credential fill.

The wrapper does not print or document the token. Runtime browser profile data is created under the Yura output directory and removed after normal wrapper exit unless `YURA_JEECGBOOT_KEEP_PROFILE=1` is set.

## Smoke Command

When running from a fresh checkout, run `npm ci` first so the local Node dependencies are available.

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | \
  YURA_MANUAL=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_PHASE=smoke \
  YURA_CRAWL_TIMEOUT_MINUTES=2 \
  YURA_TIMEOUT_MINUTES=6 \
  YURA_TASK='Open the dashboard.' \
  ./scripts/run-jeecgboot.sh admin \
  /data/fcrawler_repos/JeecgBoot/.runtime/jeecgboot/yura_smoke_20260531/status.json
```

## Later Command Candidate

Not executed in this adaptation task:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
YURA_PHASE=formal \
YURA_SKIP_ATTACK=1 \
YURA_CRAWL_TIMEOUT_MINUTES=<chosen crawl budget> \
YURA_TIMEOUT_MINUTES=<chosen total budget> \
./scripts/run-jeecgboot.sh admin \
/data/fcrawler_repos/JeecgBoot/.runtime/jeecgboot/<run_id>/status.json
```

Run any attack/XSS phase only if a later task explicitly requests it.
