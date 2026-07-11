# ruoyi-vue-pro YuraScanner Smoke Test - 2026-07-01

## Scope

- Target: ruoyi-vue-pro
- Role: admin
- YuraScanner branch/commit: `yura/integration(dataease-halo-litemall-mall_swarm-newbee_mall)` / `22d729f`
- Target status file: `/data/fcrawler_repos/ruoyi-vue-pro/.runtime/ruoyi-vue-pro/yura_smoke_20260701/status.json`
- Start URL field: `admin_url`
- Output directory: `/home/lzn/fcrawler/baselines/yurascanner/output/runs/ruoyi-vue-pro-yura_smoke_20260701-admin-smoke-20260701T031932Z-3308840`

## Command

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
  scripts/run-ruoyi-vue-pro.sh admin /data/fcrawler_repos/ruoyi-vue-pro/.runtime/ruoyi-vue-pro/yura_smoke_20260701/status.json
```

## Observed

- URL resolved: `http://localhost:35562/admin/index`
- Target startup: no active status was available, so a fresh target was started with `cd /data/fcrawler_repos/ruoyi-vue-pro && ./setup.sh yura_smoke_20260701`
- Prewarm: handled by existing target `setup.sh` JS proxy preinstrument; no Yura asset prewarm was needed
- Login: wrapper prelogin resolved tenant `芋道源码` to tenant id `1`, obtained admin tokens, and reused an isolated Chrome profile
- Business page: prelogin reached `http://localhost:35562/admin/index`, title `芋道管理系统 - 首页`
- Early YuraScanner flow: YuraScanner started, loaded one manual task, accepted `STOP`, and completed the crawl phase
- Early artifacts: `[urls]`, `[forms]`, `autotasklist.txt`, `task_generation_log.csv`, `task_execution_log.csv`, `taskfile.txt`, `chat-histories/`, `payload-files/`
- Cleanup: stopped `yura_smoke_20260701` with `/data/fcrawler_repos/stop_run.py ruoyi-vue-pro yura_smoke_20260701`
- Fatal errors: none

## Result

- Smoke status: passed
- Ready for later formal run: yes, for admin role
- Remaining blocker: app/member role is not ready because the target README says no default member account and required mall/member production tables are unavailable
- Core changes: none
- YuraScanner adaptation needed: project wrapper and docs only; no shared `src/` changes
- Later formal command candidate, not executed:

```bash
cd /data/fcrawler_repos/ruoyi-vue-pro
./setup.sh ruoyi_vue_pro_yura_admin_001
STATUS=/data/fcrawler_repos/ruoyi-vue-pro/.runtime/ruoyi-vue-pro/ruoyi_vue_pro_yura_admin_001/status.json

cd /home/lzn/fcrawler/baselines/yurascanner
scripts/run-ruoyi-vue-pro.sh admin "$STATUS"
```

## Readiness Wrapper Smoke

After the `yura_admin_001` formal attempt exited early with `getting ready to click through []`, the wrapper was updated without changing YuraScanner `src/` so Yura's own Puppeteer `page.goto()` waits for the ruoyi admin SPA to become visibly clickable.

Command:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | \
  YURA_PHASE=smoke-ready \
  YURA_MANUAL=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_TIMEOUT_MINUTES=3 \
  YURA_CRAWL_TIMEOUT_MINUTES=1 \
  YURA_TASK='Open the ruoyi-vue-pro admin home page and stop.' \
  scripts/run-ruoyi-vue-pro.sh admin /data/fcrawler_repos/ruoyi-vue-pro/.runtime/ruoyi-vue-pro/yura_admin_001/status.json
```

Observed:

- Output directory: `/home/lzn/fcrawler/baselines/yurascanner/output/runs/ruoyi-vue-pro-yura_admin_001-admin-smoke-ready-20260701T131603Z-2896648`
- Yura readiness preload: `ruoyi-vue-pro-yura-ready-preload.js`
- Yura's real navigation path reported `clickableCount: 11`, `loadingMaskCount: 0`, and title `芋道管理系统 - 首页`
- Manual `STOP` completed normally in about 30 seconds
- Core changes: none
