# microservices-platform YuraScanner Smoke Test - 2026-07-02

## Summary

- Project: `microservices-platform`
- Role: `admin`
- Status file:
  `/data/fcrawler_repos/microservices-platform/.runtime/microservices-platform/yura_smoke_20260702/status.json`
- Start URL field: `status.json.url`
- Start URL value: `http://localhost:35666/#/user/login`
- YuraScanner branch:
  `yura/integration(dataease-halo-litemall-mall_swarm-newbee_mall)`
- YuraScanner commit: `22d729f`
- Wrapper command: `scripts/run-microservices-platform.sh admin "$STATUS"`
- Output directory:
  `/home/lzn/fcrawler/baselines/yurascanner/output/runs/microservices-platform-yura_smoke_20260702-admin-smoke-20260702T031305Z-1870188`
- Runtime started for this smoke: yes, with `./setup.sh yura_smoke_20260702`
- Adaptation needed: project wrapper UI prelogin only; no shared core change
- Result: pass for minimal readiness smoke

## Command

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
STATUS=/data/fcrawler_repos/microservices-platform/.runtime/microservices-platform/yura_smoke_20260702/status.json

printf 'STOP\n' | \
  YURA_MANUAL=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_SMOKE_TASK=1 \
  YURA_TIMEOUT_MINUTES=2 \
  YURA_CRAWL_TIMEOUT_MINUTES=1 \
  YURA_MICROSERVICES_PLATFORM_PRELOGIN_TIMEOUT_MS=45000 \
  scripts/run-microservices-platform.sh admin "$STATUS"
```

## Observed

- Target setup completed and wrote `status.json`.
- JS proxy prewarm completed before the scan: 28 scripts total, 28 hit, 0
  failed.
- Manual browser precheck reached the admin welcome page from the instrumented
  URL using `admin` / `admin`.
- Direct generic YuraScanner smoke started but stayed on the login page, so the
  project wrapper was used.
- Wrapper prelogin reached `/#/welcome` with `sessionStorage.access_token`
  present.
- Early Yura flow started on the welcome page and generated one smoke task:
  `Confirm the microservices-platform admin welcome page is reachable, then stop.`
- Manual `STOP` ended the run normally.
- Attack was skipped with `--no-attack`.

Early artifacts in the successful output directory:

```text
[forms] 2026-07-02T03:13:07.484Z
[urls] 2026-07-02T03:13:07.484Z
autotasklist.txt
microservices-platform-prelogin-preload.js
microservices-platform-smoke-task.txt
task_execution_log.csv
task_generation_log.csv
token_summary.json
token_usage.jsonl
```

## Errors And Notes

- Fatal errors: none for the wrapper smoke.
- Nonfatal note: the application rendered request-error text on the welcome
  page, but login, token creation, and early Yura flow still succeeded.
- Not executed: full experiment, XSS attack, performance comparison.

## Later Formal Candidate

Not executed:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
YURA_SKIP_ATTACK=1 scripts/run-microservices-platform.sh admin "$STATUS"
```

Before using the candidate for a formal run, choose explicit model/provider,
timeouts, and task strategy. Do not enable attack behavior unless a later task
explicitly authorizes it.
