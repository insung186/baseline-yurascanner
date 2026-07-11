# Running YuraScanner on mall-swarm

## Target surfaces

mall-swarm exposes two instrumented frontend surfaces in `status.json`:

- `app_url`: customer H5 storefront
- `admin_url`: admin console

Use the instrumented URLs for YuraScanner traffic. Use `raw_app_url` and
`raw_admin_url` only for deployment debugging.

Default accounts from `/data/fcrawler_repos/mall-swarm/README.md`:

```text
app:   test / 123456
admin: admin / macro123
```

The wrapper starts the app from `#/pages/public/login`. It starts admin from
`#/`, which redirects an unauthenticated browser to login and returns the
authenticated browser to `#/home`.

## Start mall-swarm

Use the existing deployment contract and a fresh run ID:

```bash
cd /data/fcrawler_repos/mall-swarm
./setup.sh yura_mall_swarm_001
STATUS=/data/fcrawler_repos/mall-swarm/.runtime/mall-swarm/yura_mall_swarm_001/status.json
```

Dynamic host ports change on every run. Always pass the current run's
`status.json`.

## Wrapper

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
scripts/run-mall-swarm.sh <app|admin> "$STATUS"
```

The wrapper reads the role URL and run ID from `status.json`, applies the
documented credentials, creates an isolated output directory, and passes
smoke/formal settings through environment variables.

Asset prewarm is disabled by default for both roles. Target setup is responsible
for preparing the `JSProxyInstrumenter` cache. For legacy diagnostics only, it
can be enabled explicitly:

```bash
YURA_PREWARM_ASSETS=1 scripts/run-mall-swarm.sh admin "$STATUS"
```

The same explicit diagnostic switch is available for app:

```bash
YURA_PREWARM_ASSETS=1 scripts/run-mall-swarm.sh app "$STATUS"
```

## No-LLM smoke

App:

```bash
printf 'STOP\n' | \
  YURA_MANUAL=1 \
  YURA_SMOKE_TASK=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_TIMEOUT_MINUTES=4 \
  scripts/run-mall-swarm.sh app "$STATUS"
```

Admin:

```bash
printf 'STOP\n' | \
  YURA_MANUAL=1 \
  YURA_SMOKE_TASK=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_TIMEOUT_MINUTES=4 \
  scripts/run-mall-swarm.sh admin "$STATUS"
```

These commands load one benign task, stop at the first manual prompt, and do
not enter the attack phase.

## Formal candidates

These commands were not executed during adaptation:

```bash
YURA_PHASE=formal scripts/run-mall-swarm.sh app \
  /data/fcrawler_repos/mall-swarm/.runtime/mall-swarm/<fresh_run_id>/status.json

YURA_PHASE=formal scripts/run-mall-swarm.sh admin \
  /data/fcrawler_repos/mall-swarm/.runtime/mall-swarm/<fresh_run_id>/status.json
```

Configure the provider through the local YuraScanner `.env`; do not put API
keys in commands or tracked files.

## Outputs

```text
output/runs/mall-swarm-<run_id>-<app|admin>-<phase>-<timestamp>-<pid>/
```

Target coverage remains under:

```text
/data/fcrawler_repos/mall-swarm/.runtime/mall-swarm/<run_id>/
```

## Caveats

- Keep app and admin in separate YuraScanner invocations.
- Do not use `admin/#/login` as the normal start URL. The login API can succeed
  while that fixed route keeps the login component mounted.
- A cold app bundle took about one minute to reach the first prompt during the
  2026-06-11 smoke.
- Avoid destructive admin tasks such as deleting products, orders, users,
  roles, menus, resources, promotions, or changing passwords.
- The 2026-06-11 target runtime showed repeated Logstash restarts and transient
  Nacos gRPC warnings. Gateway health, login APIs, and both business pages
  remained usable; recheck service health before a formal run.
