# ZFile YuraScanner Adaptation Notes

## Scope

- Target: `/data/fcrawler_repos/ZFile`
- YuraScanner main worktree: `/home/lzn/fcrawler/baselines/yurascanner`
- Branch/commit: `mogu-mall-mindskip` / `fa204e7c992db240ebaaa2e770f71b8d6b2cfb4a`
- Date: 2026-05-31

This was a smoke-only adaptation. No full experiment, XSS attack, coverage
analysis, or performance comparison was run.

## No Core Changes

No shared YuraScanner `src/` files were modified, and no project-specific core
experiment worktree was needed.

The existing login support can handle ZFile's formless Element Plus login page.
A Puppeteer probe confirmed that `admin / zfile123` reaches
`/admin/site-setting` and stores `zfile-token` in cookie/localStorage.

## Why A Wrapper Was Added

`scripts/run-zfile.sh` was added for repeatable project hygiene:

- read dynamic URLs and credentials from the current ZFile `status.json`
- expose `public`, `share`, and `admin` roles
- use isolated output directories under `output/runs/`
- keep smoke knobs explicit (`YURA_MANUAL`, `YURA_SKIP_ATTACK`, short timeouts)
- leaves SPA entry JS/CSS prewarm disabled by default; explicit prewarm is
  retained only as a legacy diagnostic

A direct no-wrapper admin smoke opened the instrumented login assets but did not
complete inside an intentionally tiny 2 minute total timeout. That was treated
as an insufficient smoke, not as a core blocker. The wrapper smoke passed with
entry-asset prewarm and a 4 minute total timeout.

## Prewarm Adjustment

The first wrapper draft prewarmed every ZFile JS/CSS chunk. ZFile 4.5.0 ships
hundreds of chunks, so that run was aborted before YuraScanner started. Asset
prewarm is now disabled by default. If explicitly enabled for diagnostics,
`YURA_PREWARM_ENTRY_ONLY=1` limits it to assets referenced by `index.html`.

## Smoke Result

Passed for the `admin` role:

- status file:
  `/data/fcrawler_repos/ZFile/.runtime/zfile/yura_smoke_20260531/status.json`
- start URL: `status.json.login_url`
- output:
  `/home/lzn/fcrawler/baselines/yurascanner/output/runs/zfile-yura_smoke_20260531-admin-smoke-20260531T151954Z-471253`
- login reached: `http://localhost:33639/admin/site-setting`
- early artifacts: `[urls]`, `[forms]`, `autotasklist.txt`,
  `task_generation_log.csv`, `task_execution_log.csv`, and
  `prewarm-admin-assets.txt`
- attack phase: skipped

## Remaining Checks

- Public and share roles were documented but not smoke-run in this task because
  admin smoke already proved the wrapper, URL resolution, login, and early flow.
- Later formal runs should use fresh ZFile run IDs per crawler/role to avoid
  mutated admin or file state.
