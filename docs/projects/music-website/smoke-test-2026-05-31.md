# music-website YuraScanner Smoke Test - 2026-05-31

## Scope

- Target: music-website
- Role: public music site
- YuraScanner branch/commit: `mogu-mall-mindskip` / `fa204e7c992db240ebaaa2e770f71b8d6b2cfb4a`
- Target status file: `/data/fcrawler_repos/music-website/.runtime/music-website/yura_smoke_20260531/status.json`
- Start URL field: `status.json.url` plus `/sign-in`
- Start URL resolved: `http://localhost:33631/sign-in`
- Output directory: `/home/lzn/fcrawler/baselines/yurascanner/output/runs/music-website-yura_smoke_20260531-public-smoke-20260531T120708Z-1763051`

## Command

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
printf 'STOP\n' | \
YURA_MANUAL=1 \
YURA_SMOKE_TASK=1 \
YURA_SKIP_ATTACK=1 \
YURA_SCREENSHOT=0 \
YURA_PREWARM_ASSETS=0 \
YURA_TIMEOUT_MINUTES=3 \
YURA_LOGIN_WAIT_MS=30000 \
YURA_LOGIN_FORM_WAIT_MS=15000 \
timeout 180s scripts/run-music-website.sh public \
  /data/fcrawler_repos/music-website/.runtime/music-website/yura_smoke_20260531/status.json
```

## Observed

- Target runtime: no active previous runtime was available; started `./setup.sh yura_smoke_20260531`.
- HTTP precheck: `status.json.url`, `status.json.admin_url`, and `status.json.api_url/banner/getAllBanner` returned HTTP 200.
- Login precheck: public API login `Yin / 123` and admin API login `admin / 123` returned success.
- Wrapper: resolved the intended public URL from the current `status.json`.
- Prewarm: skipped with `YURA_PREWARM_ASSETS=0`.
- Login: YuraScanner's generic login module logged in from `/sign-in`; the browser reached `http://localhost:33631/`.
- Business page: YuraScanner page abstraction saw public navigation labels including home, playlists, and singers.
- Early YuraScanner flow: manual `STOP` completed one smoke task without invoking an LLM.
- Early artifacts: `[urls]`, `[forms]`, `autotasklist.txt`, `smoke-task.txt`, `task_execution_log.csv`, and `task_generation_log.csv`.
- Fatal errors: none.

## Result

- Smoke status: passed.
- Ready for later formal run: yes, for a later public-side formal run with a fresh target runtime.
- Remaining blocker: none for public smoke. Admin YuraScanner smoke was not executed to keep this task minimal; HTTP and API prechecks passed.
- YuraScanner adaptation needed: no shared core change. A project wrapper was added for repeatable status parsing and output isolation.
- Later formal command candidate, not executed:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
YURA_PHASE=formal scripts/run-music-website.sh public "$STATUS"
```

Use a separate fresh target runtime for admin:

```bash
YURA_PHASE=formal scripts/run-music-website.sh admin "$STATUS"
```
