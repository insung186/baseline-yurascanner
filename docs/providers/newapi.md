# NewAPI / DeepSeek / GLM Provider Configuration

`https://newapi.llzzaa.com/v1` is OpenAI-compatible and can be used by the current YuraScanner OpenAI SDK bridge.

This is the recommended provider configuration for the current FCrawler/YuraScanner baseline runs. Use `deepseek-v4-pro` for formal runs unless the experiment explicitly says otherwise.

`scripts/run-mindskip.sh` now defaults to this provider when `YURA_MODEL` and `YURA_MODEL_ENDPOINT` are not set.

## Environment Variables

Use a local `.env` file:

```dotenv
YURA_API_KEY=your-api-key
YURA_MODEL=deepseek-v4-pro
YURA_MODEL_ENDPOINT=https://newapi.llzzaa.com/v1
YURA_REASONING_SPLIT=false
YURA_API_TIMEOUT_MS=180000
```

For a quick connectivity smoke test, switch only the model name:

```dotenv
YURA_API_KEY=your-api-key
YURA_MODEL=glm-5.1
YURA_MODEL_ENDPOINT=https://newapi.llzzaa.com/v1
YURA_REASONING_SPLIT=false
```

The current model list exposed by this endpoint includes `glm-5.1` and `deepseek-v4-pro`.

`MINIMAX_API_KEY` is still accepted by the wrapper for backward compatibility with earlier local experiments, but `YURA_API_KEY` is preferred for NewAPI/DeepSeek so the provider choice is clear in experiment notes.

`YURA_API_TIMEOUT_MS` controls the per-request LLM API timeout used by YuraScanner. The default is 90000 ms. DeepSeek/NewAPI runs can occasionally exceed that during task generation or long browser prompts, so 180000 ms is a practical starting value for stability testing.

This timeout is different from YuraScanner's total scan timeout:

- `YURA_API_TIMEOUT_MS`: one LLM request, in milliseconds
- `YURA_TIMEOUT_MINUTES`: whole YuraScanner process, in minutes
- `YURA_CRAWL_TIMEOUT_MINUTES`: crawl phase only, in minutes

For long admin-side runs, a typical command-level override is:

```bash
YURA_API_TIMEOUT_MS=180000 YURA_TIMEOUT_MINUTES=240 scripts/run-mindskip.sh admin "$STATUS"
```

## Connectivity Smoke Test

Before running a multi-hour scan, test the API endpoint with a minimal OpenAI-compatible request:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner

set -a
source .env
set +a

API_KEY="${OPENAI_API_KEY:-${YURA_API_KEY:-${MINIMAX_API_KEY:-}}}"

curl -sS -o /tmp/yura_api_test.json -w "\nHTTP=%{http_code} TIME=%{time_total}s\n" \
  --connect-timeout 10 --max-time 180 \
  "${YURA_MODEL_ENDPOINT:-https://newapi.llzzaa.com/v1}/chat/completions" \
  -H "Authorization: Bearer ${API_KEY}" \
  -H "Content-Type: application/json" \
  -d "$(node -e 'console.log(JSON.stringify({
    model: process.env.YURA_MODEL || "deepseek-v4-pro",
    messages: [{ role: "user", content: "只回复 OK" }],
    temperature: 0,
    max_tokens: 16
  }))')"

cat /tmp/yura_api_test.json
```

A healthy response should have `HTTP=200` and a short `choices[0].message.content`, typically `OK`.

Common failures:

- `401`: API key is missing or invalid.
- `403`: API key has no permission, the model is blocked, or the gateway rejected the request.
- `404`: endpoint path or model name is not accepted by the gateway.
- `429`: rate limit, quota, or too many concurrent runs.
- `500`: NewAPI or the upstream model service failed.
- curl timeout: network problem, queueing delay, or model response time longer than the timeout.

If this minimal request often returns `500` or takes close to the configured `YURA_API_TIMEOUT_MS`, the instability is on the provider/gateway side rather than MindSkip or YuraScanner's browser automation.

## 403 Request Blocked

The NewAPI gateway blocks the default OpenAI Node SDK `User-Agent` used by `openai@4.19.0`. YuraScanner overrides that header in `src/bridge/llm-bridge.js`:

```js
defaultHeaders: {
  'User-Agent': process.env.YURA_API_USER_AGENT || 'YuraScanner'
}
```

This is a provider transport compatibility setting only. It does not change task generation, crawling strategy, action selection, or form handling.

To override the value for debugging:

```bash
export YURA_API_USER_AGENT=YuraScanner
```

## Reasoning Output

For DeepSeek and GLM through NewAPI, keep:

```dotenv
YURA_REASONING_SPLIT=false
```

The MiniMax-only `reasoning_split` request parameter is not sent unless `YURA_REASONING_SPLIT=true` is explicitly set or the model name contains `MiniMax`.
