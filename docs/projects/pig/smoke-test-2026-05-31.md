# pig YuraScanner Smoke Test - 2026-05-31

## Scope

- Target: `/data/fcrawler_repos/pig`
- Role: admin
- YuraScanner branch/commit: `mogu-mall-mindskip` / `fa204e7`
- Target status file: `/data/fcrawler_repos/pig/.runtime/pig/yura-smoke-20260531/status.json`
- Target run started by this adaptation: yes, `./setup.sh yura-smoke-20260531`
- Start URL field: `status.json.url`
- Wrapper start hash: `#/home`
- Output directory: `/home/lzn/fcrawler/baselines/yurascanner/output/runs/pig-yura-smoke-20260531-admin-smoke-20260531T120556Z-1744399`

## Command

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | YURA_MANUAL=1 YURA_SMOKE_TASK=1 YURA_SKIP_ATTACK=1 YURA_SCREENSHOT=0 YURA_TIMEOUT_MINUTES=3 scripts/run-pig.sh admin /data/fcrawler_repos/pig/.runtime/pig/yura-smoke-20260531/status.json
```

## Observed

- URL resolved: `http://localhost:33619/#/home`
- Prewarm: pig `setup.sh` completed its built-in proxy warmup before smoke; wrapper-wide prewarm was not needed.
- Login: YuraScanner printed `[INFO] Logging in...`, then detected stored login state.
- Business page: reached `http://localhost:33619/#/home` with title `首页 - PIG ADMIN`.
- Business page signals: page representation included `PIG ADMIN`, `admin`, `权限管理`, `系统管理`, `系统监控`, and `开发平台`.
- Early YuraScanner flow: one smoke task was loaded, manual prompt opened, `STOP` ended the crawl.
- Early artifacts: `pig-smoke-tasks.txt`, `autotasklist.txt`, `task_generation_log.csv`, `task_execution_log.csv`, `[urls] ...`, and `[forms] ...`.
- Fatal errors: none.

## Result

- Smoke status: passed.
- Ready for later formal run: yes for the admin surface.
- Remaining blocker: none for admin smoke. The `auditor` role was not smoked in this task.
- Later formal command candidate, not executed:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
YURA_PHASE=formal scripts/run-pig.sh admin /data/fcrawler_repos/pig/.runtime/pig/<fresh_run_id>/status.json
```

## Adaptation Result

- YuraScanner shared `src/` changes: none.
- Project-specific core worktree: not created.
- pig deployment changes: none.
- Wrapper/docs added only in the main YuraScanner worktree.
- No XSS attack, full crawl, coverage analysis, or performance comparison was run.

## Notes

A first smoke attempt using the deployment login route, `/#/login`, also started YuraScanner and created early artifacts, but the early page representation stayed on the login page after token storage was detected. The wrapper now defaults to `#/home`, letting pig redirect unauthenticated browsers to login and then return to the authenticated business page after successful login.

## Merge Handoff

- Branch/worktree: `/home/lzn/fcrawler/baselines/yurascanner` on `mogu-mall-mindskip`
- Base commit: `fa204e7`
- Changed project files:
  - `scripts/run-pig.sh`
  - `docs/projects/pig/runbook.md`
  - `docs/projects/pig/adaptation-notes.md`
  - `docs/projects/pig/smoke-test-2026-05-31.md`
- Changed core files: none
- Core diff location: not applicable
- Smoke command/result: command above; passed in 25 seconds with output directory listed above
- Wrapper/docs ready to merge: yes
- Known follow-up checks: run a fresh formal admin baseline with an LLM provider; optionally smoke `auditor` in a separate fresh run if restricted-role behavior is needed
