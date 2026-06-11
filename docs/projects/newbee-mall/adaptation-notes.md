# newbee-mall YuraScanner Adaptation Notes

## Summary

newbee-mall works with the current YuraScanner core on branch `mogu-mall-mindskip` at `fa204e7`. No shared `src/` files were changed, and no project-specific core worktree was created.

Added project-specific wrapper:

```text
scripts/run-newbee-mall.sh
```

The wrapper reads the current FCrawler `status.json`, chooses the app or admin instrumented URL, sets default seeded credentials, creates an isolated output directory, supports smoke-safe task/manual/no-attack knobs, and optionally prewarms frontend assets.

## App Surface

The storefront app uses `status.json.app_url` and starts from `#/home`. This lets the generic login module click the visible login entry, fill `13700002703 / 123456`, and return to the storefront home page.

A direct no-wrapper probe from `app/#/home` passed with manual `STOP`, reached the storefront home page, and wrote early artifacts. The wrapper app smoke also passed with output:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/runs/newbee-mall-yura_smoke_20260531-app-smoke-20260531T152617Z-569936
```

## Admin Surface

The admin console uses `status.json.admin_url` and starts from `#/dashboard`.

The important project-specific behavior is that admin login success runs:

```text
window.location.href = '/'
```

In this deployment, `/` redirects to `/app/`. Therefore a naive `admin/#/login` start can successfully submit credentials but then land in the storefront. Starting at `admin/#/dashboard` avoids a core change: the first unauthenticated visit reaches admin login, then the second visit to dashboard uses the stored admin token and lands on the admin business page.

This is handled entirely in the wrapper. It does not modify target source, deployment files, or YuraScanner shared core.

## Smoke Result

Wrapper admin smoke passed on 2026-05-31:

- Target run: `/data/fcrawler_repos/newbee-mall/.runtime/newbee-mall/yura_smoke_20260531/status.json`
- Start URL: `http://localhost:33638/admin/#/dashboard`
- Output: `/home/lzn/fcrawler/baselines/yurascanner/output/runs/newbee-mall-yura_smoke_20260531-admin-smoke-20260531T152346Z-530050`
- Login: YuraScanner printed `[INFO] Logging in...` and reached the admin dashboard.
- Business page: page title `大盘数据`; page representation included `Dashboard`, `首页`, `商品管理`, `会员管理`, and `订单管理`.
- Early flow: one smoke task was loaded, manual prompt opened, and `STOP` ended the crawl.
- Fatal errors: none.

App wrapper smoke also passed from `app/#/home` with the same no-core path.

## Not Changed

- No YuraScanner `src/` changes.
- No target deployment changes.
- No XSS attack phase, full crawl, coverage analysis, task quality review, or performance comparison.

## Merge Handoff

- Branch/worktree: `/home/lzn/fcrawler/baselines/yurascanner` on `mogu-mall-mindskip`
- Base commit: `fa204e7`
- Changed project files:
  - `scripts/run-newbee-mall.sh`
  - `docs/projects/newbee-mall/runbook.md`
  - `docs/projects/newbee-mall/adaptation-notes.md`
  - `docs/projects/newbee-mall/smoke-test-2026-05-31.md`
- Changed core files: none
- Project-specific core worktree: not created
- Core diff location: not applicable
- Wrapper/docs ready to merge: yes
- Known follow-up checks: run fresh formal app/admin baselines with an LLM provider; keep admin start hash at `#/dashboard` unless a later core merge task adds a cleaner pre-auth/navigation hook.
