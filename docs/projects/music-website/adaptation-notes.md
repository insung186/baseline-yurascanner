# music-website YuraScanner Adaptation Notes

## Summary

No shared YuraScanner `src/` change was needed for the music-website smoke adaptation.

A direct no-wrapper smoke command reached the public `/sign-in` page, invoked the generic login module with `Yin / 123`, skipped attack, and exited cleanly with early output artifacts. The project wrapper was added for repeatability rather than because core behavior was blocked.

## Added Wrapper

`scripts/run-music-website.sh` provides:

- `public` and `admin` role selection.
- URL resolution from the current `status.json` dynamic ports.
- public start path `/sign-in` and admin start at `admin_url`.
- default credentials from the target README.
- isolated output directories named `music-website-<run_id>-<role>-<phase>-<timestamp>-<pid>`.
- optional JS/CSS asset prewarm through the instrumented proxy.
- smoke-safe `YURA_SMOKE_TASK`, `YURA_MANUAL`, `YURA_SKIP_ATTACK`, `YURA_SCREENSHOT`, and timeout knobs.

## Not Changed

- No files under shared YuraScanner `src/` were modified.
- No project deployment files under `/data/fcrawler_repos/music-website` were modified.
- No XSS attack phase, full crawl, coverage analysis, or performance comparison was run.

## Caveats

- Public and admin should be scanned in separate fresh target runs.
- The public SPA stores login state in its Pinia/session cache; the existing generic login module still works for smoke but may log in again when revisiting `/sign-in`.
- Admin formal runs should avoid delete/upload flows unless a later task explicitly scopes destructive-action controls.
