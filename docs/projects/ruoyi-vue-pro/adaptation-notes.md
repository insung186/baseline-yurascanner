# ruoyi-vue-pro YuraScanner Adaptation Notes

## Result

ruoyi-vue-pro admin smoke works with the current YuraScanner core on branch `yura/integration(dataease-halo-litemall-mall_swarm-newbee_mall)` at commit `22d729f`. No shared `src/` files were changed for this adaptation.

## Why a wrapper is needed

The target has a tenant-aware Vue admin login. Its login form contains a tenant text input, a username text input, and a password input. YuraScanner's generic login CLI accepts only username and password, so a project wrapper is safer than changing shared login code for this smoke.

`scripts/run-ruoyi-vue-pro.sh` keeps the workaround project-specific:

- reads the current run's `status.json`;
- uses `admin_url` and `admin_api_url`;
- resolves tenant `芋道源码` to tenant id `1`;
- obtains admin tokens with `admin/admin123`;
- writes `tenantId`, `ACCESS_TOKEN`, and `REFRESH_TOKEN` into an isolated Chrome profile using the target's `web-storage-cache` format;
- launches YuraScanner at `admin_url/index` with that profile;
- writes a run-local Puppeteer preload and injects it with `NODE_OPTIONS=--require=<preload>` so Yura's own `page.goto()` calls wait for the Vue admin page to be fully loaded and visibly clickable before autotask sampling.

The wrapper does not modify ruoyi-vue-pro code, deployment files, YuraScanner `src/`, or shared login modules.

## Scope decisions

Only the `admin` role is enabled. The target README says the production MySQL initialization does not include usable member/mall business tables or a default member account, so the H5/app surface is intentionally out of scope for this smoke adaptation.

The smoke command uses `YURA_SKIP_ATTACK=1`, manual mode, one benign task, and short timeouts. It does not run a full crawl, XSS attack, coverage analysis, task-quality review, or performance comparison.

## Smoke validation

Smoke passed on 2026-07-01 with run id `yura_smoke_20260701`.

Evidence:

- target `setup.sh` wrote `/data/fcrawler_repos/ruoyi-vue-pro/.runtime/ruoyi-vue-pro/yura_smoke_20260701/status.json`;
- `admin_url` resolved to `http://localhost:35562/admin/`;
- prelogin reached `http://localhost:35562/admin/index` with title `芋道管理系统 - 首页`;
- YuraScanner started against `http://localhost:35562/admin/index`;
- manual task was stopped with `STOP`;
- early artifacts were written under `/home/lzn/fcrawler/baselines/yurascanner/output/runs/ruoyi-vue-pro-yura_smoke_20260701-admin-smoke-20260701T031932Z-3308840/`.

An additional readiness-only smoke was run on 2026-07-01 against the existing `yura_admin_001` deployment after a formal run had failed with an empty autotask clickable list. The wrapper's preload printed ready states from Yura's real Puppeteer path with `clickableCount: 11`, `loadingMaskCount: 0`, and title `芋道管理系统 - 首页`, then a manual `STOP` completed normally. Output: `/home/lzn/fcrawler/baselines/yurascanner/output/runs/ruoyi-vue-pro-yura_admin_001-admin-smoke-ready-20260701T131603Z-2896648/`.

## Remaining follow-up

Later formal experiments should start a fresh ruoyi-vue-pro deployment for each run. App/member-side crawling remains blocked until the target deployment provides a supported member account and database/module scope.
