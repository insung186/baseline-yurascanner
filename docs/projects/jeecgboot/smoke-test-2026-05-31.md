# JeecgBoot YuraScanner Smoke Test - 2026-05-31

## Scope

- Target: `/data/fcrawler_repos/JeecgBoot`
- Role: `admin`
- YuraScanner branch/commit: `yura/jeecgboot` at base `fa204e7`, with uncommitted JeecgBoot wrapper/docs
- Target status file: `/data/fcrawler_repos/JeecgBoot/.runtime/jeecgboot/yura_smoke_20260531/status.json`
- Start URL field: `url`, defaulting to `http://localhost:33633/dashboard/analysis`
- Raw API field: `raw_api_url` for `/sys/mLogin` prelogin only
- Output directory: `/home/lzn/fcrawler/baselines/yurascanner-jeecgboot/output/runs/jeecgboot-yura_smoke_20260531-admin-smoke-20260531T121800Z-1931674`

## Command

```bash
cd /home/lzn/fcrawler/baselines/yurascanner-jeecgboot
printf 'STOP\n' | \
  NODE_PATH=/home/lzn/fcrawler/baselines/yurascanner/node_modules \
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

## Observed

- Target runtime: existing `codex-smoke` status was stale, so a new run was started with `./setup.sh yura_smoke_20260531`.
- URL resolved: `http://localhost:33633/dashboard/analysis`
- Prewarm/prelogin: wrapper called raw `/sys/mLogin`, opened frontend `tokenLogin`, and reached `http://localhost:33633/dashboard/analysis`.
- Login: authenticated admin browser state was prepared without changing target or YuraScanner core.
- Business page: prelogin title was `首页 - JeecgBoot 企业级低代码平台`.
- Early YuraScanner flow: Yura opened the dashboard URL, generated one task from `YURA_TASK`, prompted for manual action, consumed `STOP`, and exited normally.
- Early artifacts:
  - `[urls] 2026-05-31T12:18:20.589Z` containing `http://localhost:33633/dashboard/analysis`
  - `[forms] 2026-05-31T12:18:20.589Z`
  - `autotasklist.txt`
  - `task_execution_log.csv`
  - `task_generation_log.csv`
  - `taskfile.txt`
- Fatal errors: none in wrapper smoke.

## Result

- Smoke status: passed.
- Ready for later formal run: yes, for crawl-only evaluation with the JeecgBoot wrapper.
- Remaining blocker: none for smoke; longer formal runs still need normal budget/model selection and regression checks.
- Later formal command candidate: see `docs/projects/jeecgboot/runbook.md`; not executed in this task.

## Core Experiment Record

No project-specific core experiment was needed. No YuraScanner `src/` files were changed.
