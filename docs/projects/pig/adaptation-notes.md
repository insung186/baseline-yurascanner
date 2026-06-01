# pig YuraScanner Adaptation Notes

## Target Surface

pig's FCrawler deployment exposes the Vue 3 admin frontend through `status.json.url`. The deployment URL is the instrumented login route, `/#/login`; the YuraScanner wrapper intentionally switches the start hash to `/#/home` by default.

The broad admin role is the main baseline surface. The restricted `auditor` user is available for later role-specific checks, but a separate fresh run is recommended when comparing roles.

## Project-Specific Wrapper

`scripts/run-pig.sh` is the only pig-specific runner. It:

- reads the current deployment's `status.json`
- uses `status.url` as the instrumented YuraScanner start URL
- starts from `#/home` unless `YURA_START_HASH` is supplied
- uses `admin / 123456` or `auditor / 123456`
- creates an isolated output directory for every run
- supports a one-task manual smoke mode with `YURA_SMOKE_TASK=1`
- keeps optional frontend asset prewarm behind `YURA_PREWARM_ASSETS=1`

The wrapper does not modify pig source code, pig deployment files, or shared YuraScanner `src/`.

## Login Compatibility

No pig-specific YuraScanner core change was made. The current shared login module already supports the Element Plus password form used by pig:

- it waits longer on login routes
- it detects ordinary forms containing a password field
- it prefers submit buttons with login-like text such as `登录`
- it waits for hash-router navigation or browser token storage after submit

The pig frontend is built with captcha disabled, so the visible login form contains only username and password inputs for the smoke path.

Starting from `#/home` is handled in the wrapper rather than in core. pig redirects unauthenticated browsers to `/#/login`, and after successful login YuraScanner can return to the intended business route. A direct `/#/login` start also reaches the login page and creates artifacts, but the early page representation can remain on the login route after token storage is detected.

## Smoke Scope

The smoke target is intentionally minimal:

```bash
printf 'STOP\n' | YURA_MANUAL=1 YURA_SMOKE_TASK=1 YURA_SKIP_ATTACK=1 YURA_SCREENSHOT=0 YURA_TIMEOUT_MINUTES=3 scripts/run-pig.sh admin "$STATUS"
```

This avoids LLM calls, skips attack, and stops after proving YuraScanner can reach pig and enter the early crawl flow.

## What Was Not Changed

- No shared YuraScanner `src/` files were changed.
- No project-specific core worktree was created.
- No pig deployment files were changed.
- No XSS attack, full crawl, coverage analysis, or performance comparison was run.
