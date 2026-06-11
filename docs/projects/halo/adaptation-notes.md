# Halo YuraScanner Adaptation Notes

## Result

Halo works with the current YuraScanner core on branch `mogu-mall-mindskip` at commit `fa204e7`. No shared `src/` files were changed for this adaptation, and the authorized project-specific core experiment mode was not needed.

The no-wrapper probe used the instrumented setup URL, manual mode, a single benign task, `--no-attack`, and a very short crawl timeout. It reached the first-run setup page and wrote early artifacts without touching YuraScanner core code.

## Project-specific wrapper

`scripts/run-halo.sh` is the Halo-specific runner. It reads the current deployment's `status.json`, supports `setup`, `admin`, `login`, and `site` surfaces, creates an isolated output directory for every run, and only passes login credentials when both `YURA_USERNAME` and `YURA_PASSWORD` are provided.

The wrapper does not modify Halo code, Halo deployment files, or YuraScanner shared core files.

## Login and setup handling

Fresh Halo deployments do not contain default users. The smoke-safe entry is therefore `setup`, which proves that YuraScanner and Chrome can reach the instrumented first-run page.

`admin` and `login` are supported for later runs after first-run initialization. Credentials must come from the caller's environment, not from tracked files.

## Runtime note

The first `./setup.sh yura_smoke_20260531` invocation exited early because MySQL briefly failed health checks while the host AIO counter was close to `/proc/sys/fs/aio-max-nr`. The MySQL container later became healthy; the same compose project was continued manually with the original environment variables, and `status.json` was reconstructed from compose ports and container IDs. No deployment files were edited.

If this repeats during formal preparation, use the deployment workflow to decide whether Halo's MySQL service should disable native AIO or whether host AIO capacity should be adjusted.

## Smoke scope

The smoke validation intentionally stopped after proving startup, browser navigation to the setup page, and early artifact creation. It did not initialize Halo, log in, run a full crawl, launch the XSS attack phase, analyze coverage, compare performance, or evaluate task quality.

## Remaining follow-up

Later formal experiments should decide whether to prepare a deterministic initialized Halo account and seed public content before running the `admin`, `login`, or `site` surfaces.
