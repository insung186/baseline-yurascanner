# Running YuraScanner on music-website

## Target

music-website exposes two SPA surfaces from the same prepared FCrawler deployment:

- public music site: `status.json.url`
- admin console: `status.json.admin_url`

Run the two surfaces separately so browser session state and admin-side destructive actions do not interfere.

Default credentials:

```text
public user: Yin / 123
admin: admin / 123
```

Avoid destructive admin actions such as deleting users, songs, singers, playlists, banners, comments, or collections. Avoid upload flows that replace media resources.

## Start music-website

Each baseline run should use a fresh deployment:

```bash
cd /data/fcrawler_repos/music-website
./setup.sh yura_public_001
STATUS=/data/fcrawler_repos/music-website/.runtime/music-website/yura_public_001/status.json
```

Dynamic host ports change on every run, so always pass the current run's `status.json`.

## Smoke Run

For a minimal no-LLM public smoke that skips attack and stops after the first task prompt:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | \
YURA_MANUAL=1 \
YURA_SMOKE_TASK=1 \
YURA_SKIP_ATTACK=1 \
YURA_SCREENSHOT=0 \
YURA_PREWARM_ASSETS=0 \
YURA_TIMEOUT_MINUTES=3 \
scripts/run-music-website.sh public "$STATUS"
```

The wrapper starts the public role at `/sign-in` so YuraScanner can exercise the ordinary login form. It writes an isolated output directory under:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/runs/music-website-<run_id>-public-smoke-<timestamp>-<pid>/
```

For an admin smoke, use a fresh target run and switch the role:

```bash
printf 'STOP\n' | \
YURA_MANUAL=1 \
YURA_SMOKE_TASK=1 \
YURA_SKIP_ATTACK=1 \
YURA_SCREENSHOT=0 \
YURA_PREWARM_ASSETS=0 \
YURA_TIMEOUT_MINUTES=3 \
scripts/run-music-website.sh admin "$STATUS"
```

## Formal Command Candidate

Not executed during smoke adaptation:

```bash
YURA_PHASE=formal scripts/run-music-website.sh public "$STATUS"
```

Use a separate fresh deployment for admin:

```bash
YURA_PHASE=formal scripts/run-music-website.sh admin "$STATUS"
```

The wrapper uses `--autotask` by default when `YURA_TASKFILE` is not set. To run crawl-only/debug mode without the attack phase:

```bash
YURA_SKIP_ATTACK=1 scripts/run-music-website.sh public "$STATUS"
```

## Knobs

- `YURA_START_PATH`: override the role's start path. Use `-` to use the raw status URL without appending a path.
- `YURA_USERNAME` / `YURA_PASSWORD`: override default credentials.
- `YURA_SCREENSHOT=0`: skip YuraScanner debug screenshots.
- `YURA_PREWARM_ASSETS=0`: keep baseline-side JS/CSS prewarm disabled (the default).
- `YURA_PREWARM_ASSETS=1`: enable legacy diagnostic prewarm; do not use it to
  compensate for target setup or manifest gaps.
- `YURA_OUTPUT_ROOT` / `YURA_OUTPUT_DIR`: control output isolation.
- `YURA_SMOKE_TASK=1`: create a tiny task file in the output directory for manual smoke runs.

music-website coverage remains under the target runtime directory:

```text
/data/fcrawler_repos/music-website/.runtime/music-website/<run_id>/
```
