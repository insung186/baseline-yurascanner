# Running YuraScanner on pig

## Start pig

Each baseline run should use a fresh pig deployment:

```bash
cd /data/fcrawler_repos/pig
./setup.sh pig_yura_admin_001
STATUS=/data/fcrawler_repos/pig/.runtime/pig/pig_yura_admin_001/status.json
```

Dynamic host ports change on every run, so always pass the current run's `status.json`.

## Target Surface

Use `status.json.url` as the instrumented YuraScanner base URL. The default deployment value already points at:

```text
http://localhost:<dynamic>/#/login
```

`scripts/run-pig.sh` starts from `#/home` by default. If the browser is unauthenticated, pig redirects to `/#/login`; after login, YuraScanner returns to the business home page instead of staying on the login route. Override this with `YURA_START_HASH` when a specific route is needed.

Useful authenticated route surfaces include home, users, roles, departments, dictionaries, logs, Quartz jobs, and code-generation pages. Avoid destructive actions that delete users, roles, menus, dictionaries, jobs, files, logs, OAuth clients, `fcrawler_demo_item`, or generated-code metadata.

## Accounts

Default admin credentials:

```text
username: admin
password: 123456
```

Restricted-role credentials:

```text
username: auditor
password: 123456
```

The frontend artifact is built with captcha disabled for the `test:test` OAuth client, so the password login form only needs username and password.

## LLM Provider

Use the same NewAPI/DeepSeek setup as the other local FCrawler adaptations:

```dotenv
YURA_API_KEY=your-api-key
YURA_MODEL=deepseek-v4-pro
YURA_MODEL_ENDPOINT=https://newapi.llzzaa.com/v1
YURA_REASONING_SPLIT=false
```

`OPENAI_API_KEY` and `MINIMAX_API_KEY` are also accepted by the local compatibility layer.

## Smoke Run

For the cheapest no-attack smoke, run a single manual task and answer `STOP`:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | YURA_MANUAL=1 YURA_SMOKE_TASK=1 YURA_SKIP_ATTACK=1 YURA_SCREENSHOT=0 YURA_TIMEOUT_MINUTES=3 scripts/run-pig.sh admin "$STATUS"
```

This avoids an LLM call and proves that YuraScanner can start, reach pig, attempt login, and create early output artifacts.

## Admin Run Candidate

For a later formal run, start a fresh pig deployment and run:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
YURA_PHASE=formal scripts/run-pig.sh admin "$STATUS"
```

For crawl-only/debug runs without the XSS attack phase:

```bash
YURA_SKIP_ATTACK=1 scripts/run-pig.sh admin "$STATUS"
```

To start from a seeded business route instead of home:

```bash
YURA_START_HASH='#/gen/table/index' YURA_SKIP_ATTACK=1 scripts/run-pig.sh admin "$STATUS"
```

To limit only the crawl phase while keeping the wrapper's total timeout:

```bash
YURA_CRAWL_TIMEOUT_MINUTES=20 YURA_SKIP_ATTACK=1 scripts/run-pig.sh admin "$STATUS"
```

## Restricted-Role Run Candidate

Use a separate fresh deployment if role isolation matters:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
YURA_PHASE=formal scripts/run-pig.sh auditor "$STATUS"
```

## Cold Asset Prewarm

pig's setup script already warms the entry and document assets through `JSProxyInstrumenter`, so the wrapper does not prewarm all frontend chunks by default.

To prewarm built JS/CSS assets before YuraScanner:

```bash
YURA_PREWARM_ASSETS=1 scripts/run-pig.sh admin "$STATUS"
```

## Outputs

Each invocation gets an isolated output directory:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/runs/pig-<run_id>-<admin|auditor>-<phase>-<timestamp>-<pid>/
```

pig coverage remains under the target deployment runtime directory:

```text
/data/fcrawler_repos/pig/.runtime/pig/<run_id>/
```
