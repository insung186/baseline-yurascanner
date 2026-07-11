# Jeepay YuraScanner Adaptation Notes

## Summary

Jeepay did not require YuraScanner shared `src/` changes for smoke readiness.

The project-specific wrapper exists to make the run repeatable:

- read dynamic manager/merchant URLs from the current `status.json`
- select the documented role credentials
- isolate output under `output/runs/jeepay-<run_id>-<role>-<phase>-<timestamp>-<pid>/`
- optionally prewarm manager/merchant JS and CSS through `JSProxyInstrumenter`
- expose smoke-safe knobs such as `YURA_SKIP_ATTACK`, `YURA_MANUAL`, `YURA_TASKFILE`, `YURA_SCREENSHOT`, and short timeouts

## Surfaces

- `manager`: uses `status.json.url`, default account `jeepay / jeepay123`
- `merchant`: uses `status.json.merchant_url`, default account `crawler_mch / jeepay666`
- `cashier`: intentionally not included in the wrapper because the cashier shell needs a generated `/cashier/index.html#/hub/<token>` URL

## No Core Experiment

No independent YuraScanner core worktree was created.

No files under `/home/lzn/fcrawler/baselines/yurascanner/src/` were modified.

The existing generic login handling was enough for Jeepay's Ant Design login form. It can fill username/password, submit the form while captcha bypass is enabled by the deployment, detect token-like browser storage, and leave the login route.

## Validation

Smoke validation was limited to target startup, no-LLM browser login checks, and a short YuraScanner manual-mode manager run that stopped after the first prompt with `STOP`.

No full experiment, XSS attack phase, coverage analysis, or performance comparison was performed.

## Remaining Risks

- Formal manager and merchant runs should use separate fresh Jeepay deployments or strict session isolation.
- Merchant's first instrumented bundle can be slower than manager's. Treat that
  as a target setup/cache diagnostic; optional wrapper prewarm remains disabled
  by default.
- Formal task generation quality was not evaluated in this smoke adaptation.

## Merge Handoff - 2026-05-31

- Worktree: `/home/lzn/fcrawler/baselines/yurascanner`
- Branch: `mogu-mall-mindskip`
- Base commit: `fa204e7`
- Changed project files:
  - `scripts/run-jeepay.sh`
  - `docs/projects/jeepay/runbook.md`
  - `docs/projects/jeepay/adaptation-notes.md`
  - `docs/projects/jeepay/smoke-test-2026-05-31.md`
  - `docs/projects/jeepay/smoke-tasks.txt`
- Changed core files: none
- Core diff: none; `git diff -- src` is empty
- Smoke command/result: manager wrapper smoke passed with manual `STOP`; output directory `/home/lzn/fcrawler/baselines/yurascanner/output/runs/jeepay-yura_smoke_20260531-manager-smoke-20260531T120733Z-1769756`
- Patch proposal or core experiment record: none
- Follow-up checks for a later merge task: review wrapper defaults against the target branch, run one merchant-specific smoke if merchant formal coverage is required, and keep unrelated project worktrees/files out of the merge.
