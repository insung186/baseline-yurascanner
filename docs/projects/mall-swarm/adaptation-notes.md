# mall-swarm YuraScanner Adaptation Notes

## Decision

mall-swarm does not require YuraScanner core changes.

The existing `mogu-mall-mindskip` baseline at `fa204e7` already supports:

- formless uni-app login used by the H5 storefront
- Element Plus admin login
- token-like browser storage detection
- SPA login-route recovery
- isolated output directories
- `--no-attack`, manual mode, task files, and short smoke timeouts

The authorized project-specific core experiment mode was not entered. No
project core worktree, patch proposal, or `src/` diff was needed.

## Project wrapper

`scripts/run-mall-swarm.sh` adds only project-level handling:

- selects `app_url` or `admin_url` from the current `status.json`
- uses `test / 123456` for app and `admin / macro123` for admin
- starts app from `#/pages/public/login`
- starts admin from the business root `#/`
- optionally prewarms role-specific JS/CSS through `JSProxyInstrumenter`
- creates phase- and role-isolated output directories
- provides a one-task no-LLM smoke mode

The wrapper does not modify mall-swarm source, deployment files, runtime state,
or YuraScanner `src/`.

## Admin route finding

A direct probe that reused `scripts/run-mall.sh` from `admin/#/login` submitted
valid credentials and found stored login state, but the fixed login route kept
the login component visible.

A second direct probe started from `admin/#/`. The router redirected the
unauthenticated browser to login, YuraScanner submitted the same credentials,
and the second visit reached `admin/#/home`. This wrapper-only route choice is
the mall-swarm admin default.

## Smoke result

Both role wrappers passed on 2026-06-11:

- admin reached `admin/#/home` and exposed Home, Product, Order, Marketing, and
  Permissions navigation
- app reached `app/#/` and exposed storefront navigation and seeded products
- both created early URL/form/task artifacts
- both stopped at the first manual prompt
- neither entered attack, full crawl, coverage analysis, or performance testing

See `smoke-test-2026-06-11.md` for commands and evidence.

## Remaining risks

- Optional admin prewarm enumerates 180 built JS/CSS files. It is disabled by
  default and retained only for legacy diagnostics; it must not compensate for
  target setup or manifest gaps.
- The app's first instrumented load is slower than admin.
- The target runtime had non-blocking Logstash restart churn and transient
  Nacos gRPC warnings during smoke.
- Formal LLM behavior and provider connectivity were intentionally not tested.
