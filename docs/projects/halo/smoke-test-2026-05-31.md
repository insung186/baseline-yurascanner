# Halo YuraScanner Smoke Test - 2026-05-31

## Scope

- Target: Halo
- Role: setup
- YuraScanner branch/commit: `mogu-mall-mindskip` / `fa204e7`
- Target status file: `/data/fcrawler_repos/halo/.runtime/halo/yura_smoke_20260531/status.json`
- Start URL field: `setup_url`
- Start URL: `http://localhost:33645/system/setup`
- Output directory: `/home/lzn/fcrawler/baselines/yurascanner/output/runs/halo-yura_smoke_20260531-setup-smoke-20260531T151703Z-427700`

## Command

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
  scripts/run-halo.sh setup /data/fcrawler_repos/halo/.runtime/halo/yura_smoke_20260531/status.json
```

## Observed

- URL resolved: `http://localhost:33645/system/setup`
- Target startup: no active `codexcheck` containers were present, so `cd /data/fcrawler_repos/halo && ./setup.sh yura_smoke_20260531` was attempted.
- Startup caveat: `setup.sh` exited early after transient MySQL health failure. MySQL logs showed `io_setup() failed with EAGAIN` while host AIO usage was close to its limit. The same compose project later became healthy and was continued manually without editing deployment files.
- Status file: reconstructed at `/data/fcrawler_repos/halo/.runtime/halo/yura_smoke_20260531/status.json` from compose ports and container IDs after the runtime became reachable.
- Prewarm: not used (`YURA_PREWARM_ASSETS=0` default).
- Login: disabled; fresh Halo has no default account and the setup surface does not require credentials.
- Business page: the instrumented setup page returned HTML title `Setup - Halo`.
- Early YuraScanner flow: wrapper started YuraScanner, Chrome opened the setup URL, one benign smoke task was loaded, crawl timeout stopped the crawl before attack.
- Early artifacts: `smoke-task.txt`, `autotasklist.txt`, `task_generation_log.csv`, plus empty `chat-histories/` and `payload-files/` directories.
- Fatal errors: none in the YuraScanner smoke. The startup caveat above remains a deployment/runtime reliability issue for future formal preparation.

## Result

- Smoke status: passed for the setup surface
- Ready for later formal run: yes for setup-page reachability; admin/login/site formal runs still need deterministic first-run initialization, credentials, and optional seed content.
- Core changes: none
- Project-specific core experiment mode: not used
- No-wrapper probe: direct `node src/main.js http://localhost:33645/system/setup ... --manual --no-attack` also passed before adding the wrapper; output directory was `/home/lzn/fcrawler/baselines/yurascanner/output/runs/halo-yura_smoke_20260531-setup-direct-smoke-20260531T151413Z-384030`.
- Later formal command candidate, not executed:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
YURA_USERNAME=<admin-user> \
YURA_PASSWORD=<admin-password> \
YURA_SKIP_ATTACK=1 \
scripts/run-halo.sh admin /data/fcrawler_repos/halo/.runtime/halo/<run_id>/status.json
```
