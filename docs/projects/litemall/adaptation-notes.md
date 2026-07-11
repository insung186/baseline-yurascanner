# litemall YuraScanner Adaptation Notes

## Target Surface

litemall exposes two Vue frontends through one instrumented proxy:

- storefront: `status.json.app_url`, default hash `#/login`
- admin console: `status.json.admin_url`, default hash `#/login`

The admin console was selected for smoke validation because it has a deterministic seeded administrator account and reaches a dense business dashboard after login.

## Project-Specific Wrapper

`scripts/run-litemall.sh` is the only litemall-specific runner. It:

- reads the current deployment's `status.json`
- supports `app` and `admin` roles
- uses instrumented `app_url` or `admin_url`
- appends `#/login` unless `YURA_START_HASH` is supplied
- uses `user123 / user123` for the storefront and `admin123 / admin123` for admin by default
- creates an isolated output directory for every invocation
- supports one-task manual smoke mode with `YURA_SMOKE_TASK=1`
- supports `YURA_TASK` and `YURA_TASKFILE`
- leaves role-specific `dist/static` prewarm disabled by default; explicit
  prewarm is retained only as a legacy diagnostic
- keeps screenshots, crawl timeout, total timeout, output root, output dir, and attack skipping configurable through environment variables

The wrapper does not modify litemall source code, litemall deployment files, or shared YuraScanner `src/`.

## Login Compatibility

No litemall-specific YuraScanner core change was needed. The current shared login module already handled the admin Element UI login form:

- it found username and password inputs
- it clicked a login-like submit button
- it detected stored login state after submit
- it reached the authenticated `#/dashboard` business page

The target deployment has admin captcha disabled, matching `/data/fcrawler_repos/litemall/README.md`.

## Startup Note

A fresh isolated target run was attempted:

```bash
cd /data/fcrawler_repos/litemall
./setup.sh yura_smoke_20260531
```

It failed before writing `status.json` because the MySQL 5.7 container could not initialize Linux AIO:

```text
InnoDB: io_setup() failed with EAGAIN
InnoDB: Cannot initialize AIO sub-system
```

The failed compose project `litemall_yura_smoke_20260531` was removed with `docker compose -p litemall_yura_smoke_20260531 down -v --remove-orphans`. The actual YuraScanner smoke reused the already-running litemall run:

```text
/data/fcrawler_repos/litemall/.runtime/litemall/evo_0531_1/status.json
```

This was a host/runtime resource issue, not a YuraScanner adaptation blocker.

## Smoke Scope

The validated smoke was intentionally minimal:

```bash
printf 'STOP\n' | YURA_PHASE=smoke YURA_MANUAL=1 YURA_SKIP_ATTACK=1 YURA_SCREENSHOT=0 YURA_SMOKE_TASK=1 YURA_TIMEOUT_MINUTES=3 YURA_CRAWL_TIMEOUT_MINUTES=2 scripts/run-litemall.sh admin "$STATUS"
```

It avoided LLM calls, skipped attack, and stopped after proving that YuraScanner can parse the current target status file, open the instrumented admin URL, log in, reach the dashboard, and create early artifacts.

## What Was Not Changed

- No shared YuraScanner `src/` files were changed.
- No project-specific core worktree was created.
- No litemall deployment files were changed.
- No XSS attack, full crawl, coverage analysis, or performance comparison was run.
- The storefront `app` role was documented in the wrapper but not smoke-tested in this task.
