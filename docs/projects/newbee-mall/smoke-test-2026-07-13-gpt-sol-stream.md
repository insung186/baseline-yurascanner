# newbee-mall YuraScanner GPT Stream Compatibility Smoke Test - 2026-07-13

## Scope

- Target: newbee-mall instrumented storefront
- Role: app
- YuraScanner validation branch/base: `yura/newbee-stream-compat`, based on `9491ecd`
- Validation worktree: `/home/lzn/fcrawler/baselines/yurascanner-newbee-stream-core`
- Target status file: `/home/lzn/fcrawler/fcrawler_repos/newbee-mall/.runtime/newbee-mall/yura_app-gpt-sol-07131212/status.json`
- Start URL field: `app_url`, resolved to `http://localhost:36772/app/#/home`
- Model: `gpt-5.6-sol`
- Model endpoint: `https://newapi.llzzaa.com/v1`
- Output directory: `/home/lzn/fcrawler/baselines/yurascanner-newbee-stream-core/output/runs/newbee-mall-gpt-sol-stream-compat-smoke-20260713`

## Compatibility Change

`src/bridge/llm-bridge.js` keeps the existing non-streaming request path by default, except that `gpt-5.6-sol` selects a streaming transport when `YURA_STREAM` is not explicitly configured. `YURA_STREAM=true` enables the same transport for another compatible model, while `YURA_STREAM=false` forces the original path.

The bridge consumes streamed chunks and reconstructs the existing `ChatCompletion` shape before the rest of YuraScanner sees the response. It preserves the first choice's text and finish reason plus response ID, model, creation time, and provider-reported usage. Task generation, prompts, chat history, crawling decisions, action parsing, and form handling are unchanged.

## Command

```bash
cd /home/lzn/fcrawler/baselines/yurascanner-newbee-stream-core
set -a
. /home/lzn/fcrawler/baselines/yurascanner/.env
set +a
YURA_PHASE=smoke \
YURA_TASK='Open the storefront home page and stop.' \
YURA_SKIP_ATTACK=1 \
YURA_SCREENSHOT=0 \
YURA_TIMEOUT_MINUTES=3 \
YURA_CRAWL_TIMEOUT_MINUTES=1 \
YURA_OUTPUT_DIR=/home/lzn/fcrawler/baselines/yurascanner-newbee-stream-core/output/runs/newbee-mall-gpt-sol-stream-compat-smoke-20260713 \
scripts/run-newbee-mall.sh app \
  /home/lzn/fcrawler/fcrawler_repos/newbee-mall/.runtime/newbee-mall/yura_app-gpt-sol-07131212/status.json
```

`YURA_STREAM` was intentionally not set in this command so that the `gpt-5.6-sol` compatibility default was exercised.

## Observed

- URL resolved: yes
- Target runtime had to be started: no; the existing Compose runtime was reused
- Login: completed
- Business page: storefront home page reached through the instrumented URL
- Early YuraScanner flow: one benign task loaded; the `main` bridge received `STOP`
- LLM result: one successful call on the first attempt; no `Stream must be set to true` error
- Response metadata: response ID, model, `finish_reason=stop`, and provider usage were preserved
- Usage: 1441 prompt tokens, 5 completion tokens, 1446 total tokens
- Process result: exit code 0, `exit_reason=completed`, about 41 seconds
- Attack phase: skipped
- Local regression checks: default non-streaming, explicit `YURA_STREAM=false`, explicit `YURA_STREAM=true`, and streamed chunk aggregation all passed with mocked SDK responses
- Fatal errors: none

## Result

- Smoke status: passed
- Ready for later formal run: yes
- Changed core file: `src/bridge/llm-bridge.js`
- Suggested regression check: one additional streaming task-generation call if formal autotask generation is required; the successful `main` bridge smoke already exercises the same shared transport path
- Later formal command candidate: `YURA_PHASE=formal scripts/run-newbee-mall.sh app <fresh-status.json>`; not executed

## Main Worktree Integration Verification

The same benign task was rerun after integrating the compatibility change with the pending action/click reliability changes in `/home/lzn/fcrawler/baselines/yurascanner`.

- Output directory: `/home/lzn/fcrawler/baselines/yurascanner/output/runs/newbee-mall-gpt-sol-stream-main-smoke-20260713`
- Initial page after login: account page
- First reply: `CLICK 5`; YuraScanner successfully navigated to the storefront home page
- Second reply: `STOP`
- LLM calls: 2 successful, 0 failed, both on their first attempt
- Usage: 2578 prompt tokens, 12 completion tokens, 2590 total tokens
- Metadata: both calls preserved response ID, model, `finish_reason=stop`, and provider usage
- Process result: exit code 0, `exit_reason=completed`, about 48 seconds
- Fatal errors: none
