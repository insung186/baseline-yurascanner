# DataEase YuraScanner Adaptation Notes

## Target Surface

The FCrawler DataEase deployment exposes a single authenticated Vue SPA through `status.json`. The YuraScanner role is `admin`, using `login_url` with the appended hash route `#/login`.

The deployment README records the default administrator account:

```text
username: admin
password: DataEase@123456
```

DataEase does not expose a public registration flow or a separate frontend role in this deployment.

## YuraScanner Changes

No YuraScanner shared `src/` changes were needed for DataEase.

The current `mogu-mall-mindskip` adaptation baseline already has generic SPA login handling that is sufficient for DataEase:

- visible username/password input detection
- post-login storage/token detection
- leaving a hash login route after authentication
- longer login waits controlled by environment variables

The no-wrapper direct smoke succeeded first, so the adaptation stayed out of project-specific core experiment mode.

## Project-Specific Wrapper

`scripts/run-dataease.sh` was added only to make future runs repeatable. It:

- reads the active target `status.json`
- resolves `login_url`, falling back to `app_url` and `url`
- appends `#/login` when the status URL has no hash route
- uses the default admin credentials unless overridden by `YURA_USERNAME` and `YURA_PASSWORD`
- creates isolated output directories with project, run id, role, phase, timestamp, and pid
- exposes smoke-safe toggles such as `YURA_MANUAL`, `YURA_SKIP_ATTACK`, `YURA_SCREENSHOT`, `YURA_TASKFILE`, `YURA_TIMEOUT_MINUTES`, and `YURA_CRAWL_TIMEOUT_MINUTES`

The wrapper does not modify DataEase source/deployment files and does not change YuraScanner crawler, login, LLM, or attack logic.

## Smoke Result

Smoke validation on `2026-05-31` passed against the active DataEase run `evo_0531_3`.

Observed proof:

- `login_url` resolved to `http://localhost:33606/#/login`
- browser login reached `http://localhost:33606/#/workbranch/index`
- YuraScanner generated the one supplied task
- the page abstraction included DataEase dashboard/workbench UI labels
- manual `STOP` ended the crawl normally
- attack phase was skipped

One nonfatal message appeared during the direct smoke:

```text
Abort cross-host navigation request to https://maxkb.fit2cloud.com/ui/chat/2ddd8b594ce09dbb?mode=embed
```

This came from YuraScanner's same-host navigation restriction and did not block the smoke.

## Not Changed

- No DataEase deployment files were edited.
- No shared YuraScanner `src/` files were edited.
- No XSS attack or performance comparison was run.
- No formal crawl or coverage analysis was run.
