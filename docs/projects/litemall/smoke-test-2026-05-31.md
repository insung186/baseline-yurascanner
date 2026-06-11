# litemall YuraScanner Smoke Test - 2026-05-31

## Scope

- Target: `/data/fcrawler_repos/litemall`
- Role: admin
- YuraScanner branch/commit: `mogu-mall-mindskip` / `fa204e7`
- Target status file: `/data/fcrawler_repos/litemall/.runtime/litemall/evo_0531_1/status.json`
- Target run started by this adaptation: attempted `./setup.sh yura_smoke_20260531`, but startup failed before `status.json`; smoke used an already-running target run.
- Start URL field: `status.json.admin_url`
- Wrapper start hash: `#/login`
- Output directory: `/home/lzn/fcrawler/baselines/yurascanner/output/runs/litemall-evo_0531_1-admin-smoke-20260531T151542Z-405587`

## Command

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | YURA_PHASE=smoke YURA_MANUAL=1 YURA_SKIP_ATTACK=1 YURA_SCREENSHOT=0 YURA_SMOKE_TASK=1 YURA_TIMEOUT_MINUTES=3 YURA_CRAWL_TIMEOUT_MINUTES=2 timeout 240 scripts/run-litemall.sh admin /data/fcrawler_repos/litemall/.runtime/litemall/evo_0531_1/status.json
```

## Observed

- URL resolved: `http://localhost:33604/admin/#/login`
- Prewarm: wrapper prewarmed 91 litemall admin JavaScript/CSS assets through `JSProxyInstrumenter`.
- Login: YuraScanner printed `[INFO] Logging in...`, then detected stored login state.
- Business page: reached `http://localhost:33604/admin/#/dashboard` with page title `litemall`.
- Business page signals: page representation included `首页`, `用户管理`, `商场管理`, `商品管理`, `推广管理`, `系统管理`, `配置管理`, `统计报表`, `用户数量 1`, `商品数量 239`, `货品数量 244`, and `订单数量 0`.
- Early YuraScanner flow: one smoke task was loaded, manual prompt opened, `STOP` ended the crawl.
- Early artifacts: `prewarm-assets.txt`, `litemall-admin-smoke-tasks.txt`, `autotasklist.txt`, `task_generation_log.csv`, `task_execution_log.csv`, `[urls] ...`, and `[forms] ...`.
- Fatal errors: none during YuraScanner smoke.

## Result

- Smoke status: passed for the admin surface.
- Ready for later formal run: yes, assuming a fresh litemall target run can be started or an existing run is intentionally reused.
- Remaining blocker: fresh `setup.sh yura_smoke_20260531` failed on host MySQL AIO exhaustion before YuraScanner smoke; retry when host container pressure is lower, or use an already-running valid `status.json`.
- Later formal command candidate, not executed:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
YURA_PHASE=formal scripts/run-litemall.sh admin /data/fcrawler_repos/litemall/.runtime/litemall/<fresh_run_id>/status.json
```

## Direct No-Wrapper Probe

Before adding the wrapper, a direct `node src/main.js` admin manual smoke also completed without touching shared `src/`:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | PATH="/home/lzn/fcrawler/.tools/node-v18.20.8-linux-x64/bin:$PATH" PUPPETEER_EXECUTABLE_PATH=/usr/bin/google-chrome timeout 180 node src/main.js "http://localhost:33604/admin/#/login" --username admin123 --password admin123 --headless --manual --no-attack --timeout 2 --crawl-timeout 1 --output-dir /home/lzn/fcrawler/baselines/yurascanner/output/runs/litemall-evo_0531_1-admin-direct-smoke-20260531T151249Z-360729 --taskfile <(printf 'Open the administrator dashboard and stop.\n')
```

Result: passed early smoke, generated `autotasklist.txt` and `task_generation_log.csv`, and confirmed no source/core change was required.

## Setup Attempt

Fresh setup command attempted:

```bash
cd /data/fcrawler_repos/litemall
./setup.sh yura_smoke_20260531
```

Observed fatal startup log from MySQL:

```text
InnoDB: io_setup() failed with EAGAIN after 5 attempts.
InnoDB: Cannot initialize AIO sub-system
```

Cleanup command run:

```bash
cd /data/fcrawler_repos/litemall
docker compose -p litemall_yura_smoke_20260531 down -v --remove-orphans
```

## Adaptation Result

- YuraScanner shared `src/` changes: none.
- Project-specific core worktree: not created.
- litemall deployment changes: none.
- Wrapper/docs added only in the main YuraScanner worktree.
- No XSS attack, full crawl, coverage analysis, or performance comparison was run.

## Merge Handoff

- Branch/worktree: `/home/lzn/fcrawler/baselines/yurascanner` on `mogu-mall-mindskip`
- Base commit: `fa204e7`
- Changed project files:
  - `scripts/run-litemall.sh`
  - `docs/projects/litemall/runbook.md`
  - `docs/projects/litemall/adaptation-notes.md`
  - `docs/projects/litemall/smoke-test-2026-05-31.md`
- Changed core files: none
- Core diff location: not applicable
- Smoke command/result: wrapper command above; passed in about 30 seconds with output directory listed above
- Wrapper/docs ready to merge: yes
- Known follow-up checks: retry a fresh litemall setup when host MySQL AIO pressure is lower; run a formal admin baseline with an LLM provider; optionally smoke the storefront `app` role in a separate run if app-side behavior is needed
