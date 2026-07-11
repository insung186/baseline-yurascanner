# ZFile Merge Handoff - 2026-05-31

## Branch And Base

- Main YuraScanner worktree:
  `/home/lzn/fcrawler/baselines/yurascanner`
- Branch: `mogu-mall-mindskip`
- Base commit: `fa204e7c992db240ebaaa2e770f71b8d6b2cfb4a`
- Project-specific core experiment worktree: not used

## Changed Project Files

```text
scripts/run-zfile.sh
docs/projects/zfile/runbook.md
docs/projects/zfile/adaptation-notes.md
docs/projects/zfile/smoke-tasks.txt
docs/projects/zfile/smoke-test-2026-05-31.md
docs/projects/zfile/merge-handoff-2026-05-31.md
```

## Changed Core Files

None. No files under `src/` were changed.

Core diff location: not applicable.

## Smoke Command And Result

Command:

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

Result: passed.

Output directory:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/runs/zfile-yura_smoke_20260531-admin-smoke-20260531T151954Z-471253
```

Target runtime:

```text
/data/fcrawler_repos/ZFile/.runtime/zfile/yura_smoke_20260531/status.json
```

## Wrapper And Docs Ready To Merge

Yes, subject to normal review. The wrapper is project-specific and does not
require shared core changes.

## Known Follow-Up Checks

- Public and share roles were not smoke-run in this task.
- Later formal runs should use fresh target run IDs per crawler/role.
- If full prewarm is needed later, set `YURA_PREWARM_ENTRY_ONLY=0`, but keep
  `YURA_PREWARM_MAX_ASSETS` bounded unless a formal task explicitly requires
  full static cache warmup.
