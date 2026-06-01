# RuoYi YuraScanner Smoke Test - 2026-05-31

## Scope

- Target: RuoYi
- Role: admin
- YuraScanner branch/commit: `mogu-mall-mindskip` / `fa204e7`
- Target status file: `/data/fcrawler_repos/RuoYi/.runtime/ruoyi/yura_smoke_20260531/status.json`
- Start URL field: `url`
- Output directory: `/home/lzn/fcrawler/baselines/yurascanner/output/runs/ruoyi-yura_smoke_20260531-admin-smoke-20260531T120137Z-1676754`

## Command

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | \
  YURA_PHASE=smoke \
  YURA_MANUAL=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_TIMEOUT_MINUTES=2 \
  YURA_CRAWL_TIMEOUT_MINUTES=1 \
  YURA_TASK='Review the administrator dashboard.' \
  scripts/run-ruoyi.sh admin /data/fcrawler_repos/RuoYi/.runtime/ruoyi/yura_smoke_20260531/status.json
```

## Observed

- URL resolved: `http://localhost:33617/login`
- Target startup: existing `codex-smoke` status was stale, so a fresh target was started with `cd /data/fcrawler_repos/RuoYi && ./setup.sh yura_smoke_20260531`
- Prewarm: not needed
- Login: YuraScanner submitted `admin/admin123` and reached `http://localhost:33617/index`
- Business page: authenticated page title was `若依系统首页`
- Early YuraScanner flow: one manual task was loaded and stopped with `STOP`
- Early artifacts: `[urls]`, `[forms]`, `autotasklist.txt`, `task_generation_log.csv`, `task_execution_log.csv`, and `taskfile.txt`
- Fatal errors: none

## Result

- Smoke status: passed
- Ready for later formal run: yes
- Remaining blocker: none for admin smoke
- Core changes: none
- No-wrapper probe: a direct `node src/main.js ... --manual --no-attack` smoke also passed before adding the wrapper
- Later formal command candidate, not executed:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
scripts/run-ruoyi.sh admin /data/fcrawler_repos/RuoYi/.runtime/ruoyi/<run_id>/status.json
```
