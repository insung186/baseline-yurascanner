# Running YuraScanner on MindSkip

## Prerequisites

See `docs/setup.md` for the local Node 18, Puppeteer, and `yurascanner` CLI setup.

This workspace uses a local Node 18 runtime at:

```bash
/home/lzn/fcrawler/.tools/node-v18.20.8-linux-x64
```

YuraScanner dependencies are installed with:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
PATH=/home/lzn/fcrawler/.tools/node-v18.20.8-linux-x64/bin:$PATH \
PUPPETEER_SKIP_DOWNLOAD=true \
npm ci
```

The wrapper uses the system Chrome executable at `/usr/bin/google-chrome`.

## Recommended Runtime Settings

MindSkip admin-side runs are heavier than student-side runs because the admin SPA exposes more menus, forms, and long task prompts. For formal coverage runs, use a fresh MindSkip deployment and start YuraScanner with:

```bash
YURA_API_TIMEOUT_MS=180000 \
YURA_SCREENSHOT=0 \
NODE_OPTIONS="--max-old-space-size=49152" \
scripts/run-mindskip.sh admin "$STATUS"
```

For the student side, screenshots usually do not trigger the same failure pattern, but keeping the same setting makes the experiment less dependent on Puppeteer's screenshot/debug path:

```bash
YURA_API_TIMEOUT_MS=180000 \
YURA_SCREENSHOT=0 \
scripts/run-mindskip.sh student "$STATUS"
```

Notes:

- `YURA_API_TIMEOUT_MS` is the timeout for one LLM API request. The default is 90000 ms; 180000 ms is recommended for NewAPI/DeepSeek stability testing.
- `YURA_SCREENSHOT=0` tells the MindSkip wrapper not to pass YuraScanner's `--screenshot` flag. This avoids a known admin-side loop where Puppeteer screenshot calls fail with `TargetCloseError` after a page/session is recreated.
- `NODE_OPTIONS="--max-old-space-size=49152"` raises the Node.js heap limit for YuraScanner. It can help long admin attack-phase runs, but it does not fix provider API errors or screenshot-session errors by itself.
- `YURA_TIMEOUT_MINUTES` controls the whole scan duration. The wrapper default is 240 minutes.

## Start MindSkip

Each baseline run should use a fresh MindSkip deployment:

```bash
cd /data/fcrawler_repos/MindSkip
./setup.sh yura_student_001
STATUS=/data/fcrawler_repos/MindSkip/.runtime/mindskip/yura_student_001/status.json
```

Use a separate fresh run for the admin side.

## LLM Provider

Current baseline runs should use NewAPI with `deepseek-v4-pro`:

```text
docs/providers/newapi.md
```

Example local `.env`:

```dotenv
YURA_API_KEY=your-api-key
YURA_MODEL=deepseek-v4-pro
YURA_MODEL_ENDPOINT=https://newapi.llzzaa.com/v1
YURA_REASONING_SPLIT=false
YURA_API_TIMEOUT_MS=180000
```

`scripts/run-mindskip.sh` uses those same DeepSeek/NewAPI values by default if the model variables are omitted. The wrapper's default total scan timeout is 240 minutes. Override it when needed with:

```bash
YURA_TIMEOUT_MINUTES=240 scripts/run-mindskip.sh student "$STATUS"
```

`YURA_API_TIMEOUT_MS` is the timeout for each individual LLM API request. The default is 90000 ms; use a larger value when NewAPI/DeepSeek replies slowly:

```bash
YURA_API_TIMEOUT_MS=180000 scripts/run-mindskip.sh admin "$STATUS"
```

For reproducing older MiniMax runs, see `docs/providers/minimax.md`. That provider note explains the MiniMax-only `reasoning_split` setting used to keep MiniMax thinking text out of YuraScanner's command parser.

## Run Student Side

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
scripts/run-mindskip.sh student "$STATUS"
```

The wrapper runs YuraScanner with `--autotask` by default, so YuraScanner generates the task catalog itself.

To run crawl-only/debug mode and skip the XSS attack phase, set:

```bash
YURA_SKIP_ATTACK=1 scripts/run-mindskip.sh student "$STATUS"
```

To disable YuraScanner debug screenshots for a student run:

```bash
YURA_SCREENSHOT=0 scripts/run-mindskip.sh student "$STATUS"
```

## Run Admin Side

Start a fresh MindSkip run first, then:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
scripts/run-mindskip.sh admin "$STATUS"
```

The currently recommended admin command is:

```bash
YURA_API_TIMEOUT_MS=180000 YURA_SCREENSHOT=0 NODE_OPTIONS="--max-old-space-size=49152" scripts/run-mindskip.sh admin "$STATUS"
```

For debugging only, a hand-written task file can be supplied explicitly:

```bash
YURA_TASKFILE=/path/to/tasks.txt scripts/run-mindskip.sh student "$STATUS"
```

MindSkip uses one backend session for both frontends. Do not scan the student and admin sides in the same browser session.

## Outputs

`scripts/run-mindskip.sh` creates a separate YuraScanner output directory for every invocation, so parallel student/admin or multi-instance runs do not overwrite each other. The wrapper prints the exact path at startup:

```text
[INFO] YuraScanner output dir: /home/lzn/fcrawler/baselines/yurascanner/output/runs/mindskip-<run_id>-<role>-<timestamp>-<pid>/
```

Important files include:

- `[urls] <timestamp>`
- `[forms] <timestamp>`
- `task_generation_log.csv`
- `task_execution_log.csv`
- `autotasklist.txt`
- `[successful xss] <timestamp>` when the attack phase finds a payload
- `chat-histories/`
- `screenshots/` when screenshot capture is enabled
- `payload-files/` during the attack phase

To force a specific output directory:

```bash
YURA_OUTPUT_DIR=/tmp/yura-mindskip-admin-001 scripts/run-mindskip.sh admin "$STATUS"
```

To change only the parent directory while keeping the automatic per-run naming:

```bash
YURA_OUTPUT_ROOT=/data/yurascanner-results scripts/run-mindskip.sh admin "$STATUS"
```

The active MindSkip frontend and backend coverage remain under the target run directory, for example:

```text
/data/fcrawler_repos/MindSkip/.runtime/mindskip/yura_student_001/
```
