# Halo YuraScanner Smoke Test - 2026-07-02

## Scope

- Target: Halo
- Role: admin
- YuraScanner branch/commit: `yura/integration(dataease-halo-litemall-mall_swarm-newbee_mall)` / `22d729f`
- Target status file: `/home/lzn/fcrawler/.runtime/halo/yura_smoke_20260702/status.json`
- Start URL field: `admin_url`
- Start URL: `http://localhost:35700/console/`
- Output directory: `/home/lzn/fcrawler/baselines/yurascanner/output/runs/halo-yura_smoke_20260702-admin-direct-smoke-20260702T063304Z-3837966`
- Wrapper output directory: `/home/lzn/fcrawler/baselines/yurascanner/output/runs/halo-yura_smoke_20260702-admin-smoke-20260702T063743Z-3881045`

## Command

Target startup:

```bash
cd /home/lzn/fcrawler
/home/lzn/fcrawler/fcrawler_repos/halo/setup.sh yura_smoke_20260702
```

Direct no-wrapper Yura smoke:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
RUN_TS="$(date -u +%Y%m%dT%H%M%SZ)"
OUTDIR="/home/lzn/fcrawler/baselines/yurascanner/output/runs/halo-yura_smoke_20260702-admin-direct-smoke-${RUN_TS}-$$"
TASKFILE="$OUTDIR/smoke-task.txt"
mkdir -p "$OUTDIR"
printf 'Open the Halo admin console dashboard and stop.\n' >"$TASKFILE"
printf 'STOP\n' | \
  PATH="/home/lzn/fcrawler/.tools/node-v18.20.8-linux-x64/bin:$PATH" \
  PUPPETEER_EXECUTABLE_PATH=/usr/bin/google-chrome \
  timeout 180 node src/main.js "http://localhost:35700/console/" \
    --username admin \
    --password admin \
    --headless \
    --manual \
    --no-attack \
    --timeout 2 \
    --crawl-timeout 0.1 \
    --output-dir "$OUTDIR" \
    --taskfile "$TASKFILE"
```

Wrapper smoke after adding `scripts/run-halo.sh`:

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
  scripts/run-halo.sh admin /home/lzn/fcrawler/.runtime/halo/yura_smoke_20260702/status.json
```

## Observed

- Target startup: the first setup attempt stopped before app startup because Docker Hub timed out resolving `node:20-alpine`. A separate `docker pull node:20-alpine` succeeded, and rerunning the same setup command completed.
- Status file: `setup.sh` wrote `/home/lzn/fcrawler/.runtime/halo/yura_smoke_20260702/status.json`.
- URL resolved: `admin_url` was `http://localhost:35700/console/`; `login_url` was `http://localhost:35700/login`.
- Prewarm: target `setup.sh` ran JSProxy preinstrumentation; wrapper-level `YURA_PREWARM_ASSETS` was not used.
- Login: a lightweight Puppeteer check reached `http://localhost:35700/uc/profile` with title `我的 - FCrawler Halo` after submitting `admin/admin` on the instrumented login page.
- Business page: the authenticated page text included `Administrator`, `admin@example.com`, and the administrator role.
- Early YuraScanner flow: direct `node src/main.js` started, entered login handling, loaded one benign task, hit the short crawl timeout, skipped the attack phase with `--no-attack`, and exited normally. The wrapper smoke repeated the same early flow through `scripts/run-halo.sh admin`.
- Early artifacts: both direct and wrapper smoke wrote `smoke-task.txt`, `autotasklist.txt`, `task_generation_log.csv`, `token_usage.jsonl`, `token_summary.json`, and empty `chat-histories/` and `payload-files/` directories.
- Cleanup: `/home/lzn/fcrawler/fcrawler_repos/stop_run.py halo yura_smoke_20260702` removed the remaining JSProxy and coverage observer containers and the run network. The web and MySQL containers had already exited.
- Fatal errors: none in the Yura smoke.

## Result

- Smoke status: passed for the admin surface.
- Ready for later formal run: yes, with a fresh `setup.sh` run id and the current instrumented `status.json`.
- Remaining blocker: none for smoke readiness. The transient Docker Hub timeout can recur if the base image cache is cold.
- Core changes: none.
- Project-specific core experiment mode: not used.
- No-wrapper probe: passed before adding the convenience wrapper.
- Later formal command candidate, not executed:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
YURA_PHASE=formal \
YURA_SKIP_ATTACK=1 \
scripts/run-halo.sh admin /home/lzn/fcrawler/.runtime/halo/<run_id>/status.json
```
