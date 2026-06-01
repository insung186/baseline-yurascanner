# ZFile YuraScanner Smoke Test - 2026-05-31

## Scope

- Target: ZFile
- Role: admin
- YuraScanner branch/commit: `mogu-mall-mindskip` / `fa204e7c992db240ebaaa2e770f71b8d6b2cfb4a`
- Target status file: `/data/fcrawler_repos/ZFile/.runtime/zfile/yura_smoke_20260531/status.json`
- Start URL field: `login_url`
- Output directory: `/home/lzn/fcrawler/baselines/yurascanner/output/runs/zfile-yura_smoke_20260531-admin-smoke-20260531T151954Z-471253`

## Command

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | \
  YURA_PHASE=smoke \
  YURA_MANUAL=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_TIMEOUT_MINUTES=4 \
  YURA_CRAWL_TIMEOUT_MINUTES=2 \
  YURA_TASKFILE=docs/projects/zfile/smoke-tasks.txt \
  YURA_LOGIN_WAIT_MS=15000 \
  scripts/run-zfile.sh admin /data/fcrawler_repos/ZFile/.runtime/zfile/yura_smoke_20260531/status.json
```

## Observed

- URL resolved: `http://localhost:33639/login`
- Target startup: existing `codex-smoke` status was stale, so a fresh target was
  started with `cd /data/fcrawler_repos/ZFile && ./setup.sh yura_smoke_20260531`
- Prewarm: wrapper prewarmed 5 entry JS/CSS assets through JSProxyInstrumenter
- Login: YuraScanner submitted `admin / zfile123`, detected stored login state,
  and reached `http://localhost:33639/admin/site-setting`
- Business page: page title was `基本设置 | 后台管理`
- Early YuraScanner flow: one manual task loaded and stopped with `STOP`
- Early artifacts: `[urls]`, `[forms]`, `autotasklist.txt`,
  `task_generation_log.csv`, `task_execution_log.csv`, and
  `prewarm-admin-assets.txt`
- Fatal errors: none

## Result

- Smoke status: passed
- Ready for later formal run: yes, for the admin role
- Remaining blocker: none for admin smoke
- Core changes: none
- Project-specific adaptation: `scripts/run-zfile.sh`,
  `docs/projects/zfile/runbook.md`, `docs/projects/zfile/adaptation-notes.md`,
  `docs/projects/zfile/smoke-tasks.txt`, and this smoke note
- Later formal command candidate, not executed:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
scripts/run-zfile.sh admin /data/fcrawler_repos/ZFile/.runtime/zfile/<run_id>/status.json
```
