# JeecgBoot YuraScanner Adaptation Notes

## Summary

JeecgBoot required a project wrapper, but did not require YuraScanner core changes. The wrapper is limited to status parsing, output isolation, prelogin, and Chrome profile setup.

## No-Change Attempt

A direct YuraScanner command against `status.json.url` started Chrome, resolved `http://localhost:33633/login`, and created an isolated output directory:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/runs/jeecgboot-yura_smoke_20260531-admin-direct-smoke-20260531T120556Z-1744417
```

It did not complete UI login. Backend logs showed captcha failures such as `Ui checkCode=admin` with no matching Redis captcha value. This is expected for JeecgBoot's graph-captcha login page and is not a YuraScanner startup failure.

## Implemented Wrapper Path

`scripts/run-jeecgboot.sh` handles JeecgBoot by:

- reading current dynamic ports from `status.json`
- using `raw_api_url` for `/sys/mLogin` account preparation
- storing the resulting auth state through the frontend `tokenLogin` route
- launching YuraScanner with a generated Chrome executable wrapper that reuses the prepared profile
- defaulting the crawler start page to the instrumented `/dashboard/analysis`
- keeping output isolated under `output/runs/jeecgboot-<run_id>-admin-<phase>-<timestamp>-<pid>/`

## What Was Not Changed

- No files under YuraScanner `src/` were modified.
- No target deployment files under `/data/fcrawler_repos/JeecgBoot` were modified.
- No shared YuraScanner branch was merged during the project smoke task.
- No attack, XSS validation, coverage analysis, or performance comparison was run.

## Smoke Result

Wrapper smoke on 2026-05-31 reached JeecgBoot's authenticated dashboard route and entered YuraScanner's first manual task flow. The run stopped after the minimal proof point.

Smoke record:

```text
docs/projects/jeecgboot/smoke-test-2026-05-31.md
```

## Remaining Risks

- The wrapper relies on JeecgBoot's `/sys/mLogin` endpoint and frontend `tokenLogin` route. If either route changes, prelogin should be revalidated.
- The detached worktree smoke used `NODE_PATH` pointing at the main worktree's existing `node_modules`; after merge or fresh checkout, run `npm ci` normally.
- The smoke used `YURA_MANUAL=1` and `YURA_SKIP_ATTACK=1`; task quality and long crawl behavior remain for a later formal run.
