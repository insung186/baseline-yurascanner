# MiniMax Provider Configuration

This is a legacy/optional provider note kept for reproducing earlier MiniMax experiments. Current FCrawler/YuraScanner baseline runs should use NewAPI with `deepseek-v4-pro`; see `docs/providers/newapi.md`.

YuraScanner currently uses the OpenAI SDK in `src/bridge/llm-bridge.js`. For MiniMax M2.7, use MiniMax's OpenAI-compatible endpoint.

## Environment Variables

Temporary shell environment:

```bash
export MINIMAX_API_KEY='your-api-key'
export YURA_MODEL='MiniMax-M2.7'
export YURA_MODEL_ENDPOINT='https://api.minimaxi.com/v1'
```

Or a local file:

```text
/home/lzn/fcrawler/baselines/yurascanner/.env
```

Example:

```dotenv
MINIMAX_API_KEY=your-api-key
YURA_MODEL=MiniMax-M2.7
YURA_MODEL_ENDPOINT=https://api.minimaxi.com/v1
YURA_REASONING_SPLIT=true
```

`.env` is ignored by git and is loaded by `scripts/run-mindskip.sh` before API key checks.

## Reasoning Output

MiniMax-M2.7 supports Interleaved Thinking. In the native OpenAI-compatible response, `content` can contain `<think>...</think>` text. This is not compatible with YuraScanner's parsers because YuraScanner expects `message.content` to be either a plain task line or a browser command such as `CLICK 0` / `STOP`.

MiniMax's official OpenAI SDK guidance recommends passing `reasoning_split=True` so thinking is separated into `reasoning_details` instead of being mixed into `content`:

```js
client.chat.completions.create({
  model: 'MiniMax-M2.7',
  messages,
  reasoning_split: true
})
```

YuraScanner now enables this provider-level response shaping automatically when the selected model name contains `MiniMax`. You can control it with either environment variable:

```bash
export YURA_REASONING_SPLIT=true
# or
export MINIMAX_REASONING_SPLIT=true
```

To disable it for debugging:

```bash
export YURA_REASONING_SPLIT=false
```

This does not turn off the model's internal reasoning. It keeps reasoning out of `message.content`, which is the field YuraScanner uses for parsing.

Validated locally with a short MiniMax call:

```text
content="STOP"
reasoning_details=[...]
```

## Endpoint Note

Use:

```text
https://api.minimaxi.com/v1
```

Do not use `https://api.minimaxi.com/anthropic` with the current YuraScanner bridge. That endpoint is for Anthropic-compatible clients, while this code path is OpenAI SDK based.

Official reference: https://platform.minimaxi.com/docs/guides/text-m2-function-call
