# RuoYi YuraScanner Adaptation Notes

## Result

RuoYi works with the current YuraScanner core on branch `mogu-mall-mindskip` at commit `fa204e7`. No shared `src/` files were changed for this adaptation.

The successful smoke path used the instrumented `status.json.url`, the seeded `admin/admin123` account, manual mode, a single benign task, and `--no-attack`.

## Project-specific wrapper

`scripts/run-ruoyi.sh` is the RuoYi-specific runner. It reads the current deployment's `status.json`, chooses the correct instrumented URL for `admin`, `user`, or `druid`, picks default credentials from `status.json` when available, and creates an isolated output directory for every run.

The wrapper does not modify RuoYi code, RuoYi deployment files, or YuraScanner shared core files.

## Login compatibility

RuoYi renders a normal login form on `/login`, and this deployment disables captcha through runtime configuration. The existing YuraScanner login module can fill the username and password fields, submit the form, and reach the authenticated `/index` page.

No RuoYi-specific login-module changes were needed.

## Smoke scope

The smoke validation intentionally stopped after proving startup, browser navigation, login, and early artifact creation. It did not run a full experiment, XSS attack phase, coverage analysis, task-quality review, or performance comparison.

## Remaining follow-up

Later formal experiments should decide whether to run only `admin` or both `admin` and `ry`, and should use separate fresh RuoYi deployments for role comparison.
