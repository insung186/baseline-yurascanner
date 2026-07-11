# microservices-platform Adaptation Notes

## Decision

Use a project-specific wrapper and leave shared YuraScanner core code unchanged.

`microservices-platform` can be reached through the FCrawler `status.json.url`
entry, but the generic YuraScanner login path was not enough for the prepared
admin SPA during smoke validation. A direct no-wrapper run started Chrome and
created early Yura artifacts, yet the page abstraction still showed the browser
on `/#/user/login`.

The wrapper performs a narrow UI prelogin by monkey-patching Puppeteer at
runtime via `NODE_OPTIONS=--require=<generated-preload>`. It fills only visible
username/password inputs, clicks the visible login button, waits for
`sessionStorage.access_token`, and then allows YuraScanner to continue normally
on the same page.

After the 2026-07-02 `yura_admin_001` formal run review, the wrapper also
stabilizes the Ant Design admin shell. It reloads once after token creation if
the left menu is still skeleton placeholders, waits with a bounded timeout for
visible menu entries, and then continues without changing YuraScanner's shared
clickable extraction code. A transparent menu button proxy shim remains
available as an explicit opt-in for debugging Ant Design menu discoverability,
but it is disabled by default because it changes the observed DOM surface.

## What Changed

- Added `scripts/run-microservices-platform.sh`.
- Added this project documentation under `docs/projects/microservices-platform/`.
- No shared `src/` files were changed for this adaptation.
- No target project files were changed.

## Why Prelogin Is Needed

- The login form is React/Ant Design based and includes hidden form fields.
- The authenticated session is stored in `sessionStorage`, so it must be created
  inside the same browser page used by the scan.
- The prepared FCrawler setup disables captcha for repeatability, but the
  rendered form still benefits from a visible-input UI login rather than a
  generic selector flow.

## Smoke Evidence

- Runtime status:
  `/data/fcrawler_repos/microservices-platform/.runtime/microservices-platform/yura_smoke_20260702/status.json`
- Instrumented start URL:
  `http://localhost:35666/#/user/login`
- Successful wrapper smoke output:
  `/home/lzn/fcrawler/baselines/yurascanner/output/runs/microservices-platform-yura_smoke_20260702-admin-smoke-20260702T031305Z-1870188`
- Direct no-wrapper exploratory output:
  `/home/lzn/fcrawler/baselines/yurascanner/output/runs/microservices-platform-yura_smoke_20260702-admin-smoke-20260702T030234Z-1717391`

The successful wrapper run reached the admin welcome page, generated the single
smoke task, accepted `STOP` in manual mode, completed crawl shutdown, and skipped
attack.

The first follow-up shell-readiness smoke against the existing `yura_admin_001`
runtime with the optional menu proxy enabled produced:

`/home/lzn/fcrawler/baselines/yurascanner/output/runs/microservices-platform-yura_admin_001-admin-smoke-20260702T045337Z-2851466`

That run reached `/#/welcome` with `skeletons=0`, `menuItems=6`, and the prompt
included six menu buttons plus the two top links. A later conservative smoke
with the default proxy-off setting produced:

`/home/lzn/fcrawler/baselines/yurascanner/output/runs/microservices-platform-yura_admin_001-admin-smoke-20260702T051621Z-3081057`

That run reached `/#/welcome` with `skeletons=0`, `menuItems=6`, and
`menuProxy={"ok":true,"disabled":true}`. The prompt intentionally stayed at the
two top links because YuraScanner's original clickable extraction does not
recognize Ant Design React menu entries as clickable elements without the
explicit proxy shim.

## Boundaries

This adaptation did not run a full experiment, XSS attack, or performance
comparison. It is a readiness smoke only.
