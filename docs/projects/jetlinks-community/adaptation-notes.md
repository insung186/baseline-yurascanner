# jetlinks-community YuraScanner Adaptation Notes

## Summary

The existing YuraScanner adaptation baseline could run jetlinks-community without shared `src/` changes. A project wrapper was added only to make the status parsing, default admin account, JetLinks-friendly waits, output isolation, and smoke/formal command hygiene repeatable.

## What Changed

- Added `scripts/run-jetlinks-community.sh`.
- Added project docs under `docs/projects/jetlinks-community/`.
- Installed local worktree dependencies with `PUPPETEER_SKIP_DOWNLOAD=true npm ci` for smoke validation.

No target deployment files were changed.

No shared YuraScanner core files were changed.

## Why A Wrapper Is Useful

jetlinks-community has one admin UI entry, dynamic ports, and a default admin account written into the FCrawler `status.json`. The wrapper reads the current `status.json.url`, reads the account from `status.json.accounts.admin`, applies longer login waits for the large instrumented UI bundle, and creates isolated output directories with the project/run/role/phase in the path.

The wrapper keeps smoke controls explicit:

- `YURA_MANUAL=1`
- `YURA_SKIP_ATTACK=1`
- `YURA_CRAWL_TIMEOUT_MINUTES=<small value>`
- `YURA_TIMEOUT_MINUTES=<small value>`
- `YURA_TASKFILE=<tiny task file>`
- `YURA_SCREENSHOT=0`

## Core Decision

The no-core-change hypothesis held.

Evidence:

- Direct YuraScanner invocation reached the JetLinks URL and completed a smoke run without modifying `src/`.
- Wrapper smoke reached the authenticated JetLinks admin shell at `/#/iot/home`.
- YuraScanner's existing login module handled the SPA login sufficiently for smoke.

No project-specific core worktree was created.

Changed core files: none.

## Smoke Validation

Recorded in `docs/projects/jetlinks-community/smoke-test-2026-05-31.md`.

Key evidence from the wrapper smoke:

- Start URL resolved from `status.json.url`.
- YuraScanner logged in as admin through the instrumented UI.
- The current page abstraction included `JetLinks FCrawler`, `Administrator`, `Home`, `Notice Management`, `Device Management`, and other admin menu entries.
- Current URL was `http://localhost:24715/#/iot/home`.
- YuraScanner wrote early artifacts under the isolated smoke output directory.
- The run used `YURA_SKIP_ATTACK=1` and stopped after the first `STOP`.

## Remaining Work

- Run a later formal experiment from a fresh JetLinks runtime and a reviewed baseline commit.
- If shared core changes are proposed in a later task, regression-smoke at least MindSkip admin/student, mall admin/app, mogu web, and jetlinks-community admin.
- Consider whether formal JetLinks runs should keep screenshots disabled or enable them only after a screenshot-specific smoke.

## Original Merge Handoff

- Project branch/worktree: `yura/jetlinks-community` at `/home/lzn/fcrawler/baselines/yurascanner-jetlinks-community`
- Base commit: `fa204e7 adaptation:mogu,mall,mindskip`
- Changed wrapper/docs files:
  - `scripts/run-jetlinks-community.sh`
  - `docs/projects/jetlinks-community/runbook.md`
  - `docs/projects/jetlinks-community/adaptation-notes.md`
  - `docs/projects/jetlinks-community/smoke-test-2026-05-31.md`
- Changed core files: none
- Patch proposal/core experiment record: none needed
- Merged later by the integration task; no shared core files were required.
