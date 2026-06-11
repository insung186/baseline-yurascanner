# newbee-mall YuraScanner Smoke Test - 2026-05-31

## Scope

- Target: `/data/fcrawler_repos/newbee-mall`
- Role: admin
- YuraScanner branch/commit: `mogu-mall-mindskip` / `fa204e7`
- Target status file: `/data/fcrawler_repos/newbee-mall/.runtime/newbee-mall/yura_smoke_20260531/status.json`
- Target run started by this adaptation: yes, `./setup.sh yura_smoke_20260531`
- Start URL field: `status.json.admin_url`
- Wrapper start hash: `#/dashboard`
- Output directory: `/home/lzn/fcrawler/baselines/yurascanner/output/runs/newbee-mall-yura_smoke_20260531-admin-smoke-20260531T152346Z-530050`

## Command

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | \
  YURA_MANUAL=1 \
  YURA_SMOKE_TASK=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_TIMEOUT_MINUTES=4 \
  scripts/run-newbee-mall.sh admin /data/fcrawler_repos/newbee-mall/.runtime/newbee-mall/yura_smoke_20260531/status.json
```

## Observed

- URL resolved: `http://localhost:33638/admin/#/dashboard`
- Prewarm: not needed; wrapper supports `YURA_PREWARM_ASSETS=1` if a cold proxy becomes slow.
- Login: YuraScanner submitted `admin / 123456` after the admin app redirected unauthenticated dashboard access to login.
- Business page: reached `http://localhost:33638/admin/#/dashboard` with page title `大盘数据`.
- Business page signals: page representation included `Dashboard`, `首页`, `添加商品`, `商品管理`, `会员管理`, and `订单管理`.
- Early YuraScanner flow: one smoke task was loaded from `newbee-mall-admin-tasks.txt`; manual prompt appeared; `STOP` ended the crawl.
- Early artifacts: `newbee-mall-admin-tasks.txt`, `autotasklist.txt`, `task_generation_log.csv`, `task_execution_log.csv`, `[urls] ...`, and `[forms] ...`.
- Fatal errors: none.

## Result

- Smoke status: passed.
- Ready for later formal run: yes for both admin and app smoke surfaces.
- Remaining blocker: none for smoke. Later formal runs should use fresh target deployments and an LLM provider.
- YuraScanner shared `src/` changes: none.
- Project-specific core worktree: not created.
- No XSS attack, full crawl, coverage analysis, or performance comparison was run.
- Later formal command candidates, not executed:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
YURA_PHASE=formal scripts/run-newbee-mall.sh admin /data/fcrawler_repos/newbee-mall/.runtime/newbee-mall/<fresh_run_id>/status.json
YURA_PHASE=formal scripts/run-newbee-mall.sh app /data/fcrawler_repos/newbee-mall/.runtime/newbee-mall/<fresh_run_id>/status.json
```

## Additional Probes

- Wrapper app smoke also passed from `http://localhost:33638/app/#/home`, opened the login flow, reached `http://localhost:33638/app/#/home`, and wrote early URL/task artifacts under `/home/lzn/fcrawler/baselines/yurascanner/output/runs/newbee-mall-yura_smoke_20260531-app-smoke-20260531T152617Z-569936`.
- Direct app probe without wrapper passed before adding the wrapper.
- Direct admin probe from `admin/#/login` was intentionally not used as the wrapper default because newbee-mall admin redirects login success to `/`, which this deployment routes to `/app/`.
- Direct admin probe from `admin/#/dashboard` passed, which became the wrapper default.

## Merge Handoff

- Branch/worktree: `/home/lzn/fcrawler/baselines/yurascanner` on `mogu-mall-mindskip`
- Base commit: `fa204e7`
- Changed project files:
  - `scripts/run-newbee-mall.sh`
  - `docs/projects/newbee-mall/runbook.md`
  - `docs/projects/newbee-mall/adaptation-notes.md`
  - `docs/projects/newbee-mall/smoke-test-2026-05-31.md`
- Changed core files: none
- Core diff location: not applicable
- Smoke command/result: command above; passed in 44 seconds with output directory listed above
- Wrapper/docs ready to merge: yes
- Known follow-up checks: run fresh formal app/admin baselines with an LLM provider; keep admin start hash at `#/dashboard` for now.
