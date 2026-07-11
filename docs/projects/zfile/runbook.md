# Running YuraScanner on ZFile

## Target

ZFile 4.5.0 is a Spring Boot and Vue SPA target with public file browsing,
share links, and an administrator console.

Use instrumented URLs from the current `status.json` for crawler traffic:

```text
public: status.json.url
share:  status.json.share_url
admin:  status.json.login_url
```

The admin account seeded by the FCrawler deployment is:

```text
admin / zfile123
```

## Start ZFile

Each baseline run should use a fresh ZFile deployment:

```bash
cd /data/fcrawler_repos/ZFile
./setup.sh zfile_yura_admin_001
STATUS=/data/fcrawler_repos/ZFile/.runtime/zfile/zfile_yura_admin_001/status.json
```

Dynamic host ports change on every run, so always pass the current run's
`status.json`.

## LLM Provider

Use the same OpenAI-compatible provider environment as other local YuraScanner
adaptations:

```dotenv
YURA_API_KEY=your-api-key
YURA_MODEL=deepseek-v4-pro
YURA_MODEL_ENDPOINT=https://newapi.llzzaa.com/v1
YURA_REASONING_SPLIT=false
```

`OPENAI_API_KEY` and `MINIMAX_API_KEY` are also accepted by the local
compatibility layer. Do not write real provider keys into this file.

## Smoke Command

For the cheapest no-LLM smoke, use manual mode, one benign task, no screenshots,
and no attack phase:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | \
  YURA_PHASE=smoke \
  YURA_MANUAL=1 \
  YURA_SKIP_ATTACK=1 \
  YURA_SCREENSHOT=0 \
  YURA_TIMEOUT_MINUTES=4 \
  YURA_CRAWL_TIMEOUT_MINUTES=2 \
  YURA_TASKFILE=docs/projects/zfile/smoke-tasks.txt \
  YURA_LOGIN_WAIT_MS=15000 \
  scripts/run-zfile.sh admin "$STATUS"
```

This verifies that YuraScanner reads the instrumented URL from `status.json`,
prewarms the SPA entry assets, opens Chrome, logs in as `admin`, reaches the
administrator console, writes early artifacts, and exits without the attack
phase.

## Wrapper Roles

```bash
scripts/run-zfile.sh public "$STATUS"
scripts/run-zfile.sh share "$STATUS"
scripts/run-zfile.sh admin "$STATUS"
```

The wrapper creates isolated output directories:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/runs/zfile-<run_id>-<role>-<phase>-<timestamp>-<pid>/
```

For smoke, set `YURA_PHASE=smoke`.

## Asset Prewarm

Baseline-side asset prewarm is disabled by default. Target setup is responsible
for preparing the proxy cache. A legacy diagnostic mode can explicitly prewarm
only the JS/CSS assets referenced directly by `index.html`:

Useful knobs:

```text
YURA_PREWARM_ASSETS=1
YURA_PREWARM_ENTRY_ONLY=0
YURA_PREWARM_MAX_ASSETS=80
YURA_PREWARM_CONCURRENCY=4
YURA_PREWARM_CURL_TIMEOUT=120
```

Full static-asset prewarm is usually too expensive for smoke because the ZFile
release contains hundreds of chunks. Diagnostic prewarm must not replace a
complete target manifest or successful setup preinstrument step.

## Later Formal Command Candidate

Not executed during smoke:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
scripts/run-zfile.sh admin "$STATUS"
```

For crawl-only/debug runs without the XSS attack phase:

```bash
YURA_SKIP_ATTACK=1 scripts/run-zfile.sh admin "$STATUS"
```

For public or share-only comparisons, use a fresh target run and the `public`
or `share` role.

## Actions To Avoid

Avoid destructive or noisy admin workflows unless each crawler gets a fresh run:
deleting files, changing storage sources, changing site/security settings,
creating or deleting users, uploading large files, clearing logs, changing SSO,
or invalidating access controls.
