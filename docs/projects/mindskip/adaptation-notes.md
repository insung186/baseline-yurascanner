# MindSkip 上运行 YuraScanner 的适配说明

本文记录为了让 YuraScanner 在 FCrawler 工作区中的 MindSkip 部署上稳定运行而做的本地改动。

## 为什么需要改动

上游 YuraScanner 是一个通用的 Node.js/Puppeteer 爬虫。MindSkip 是一个 Vue + Spring Boot 的打包应用，有 student/admin 两个独立 SPA 入口，登录页使用 Element UI，并且测试时需要经过 `JSProxyInstrumenter` 前端插桩代理。为了不修改 MindSkip 本身，同时让 baseline 能稳定登录、加载、执行任务，需要对 YuraScanner 做少量兼容性修补。

## 修改的源码文件

### `src/bridge/llm-bridge.js`

原逻辑只有当模型名包含 `gpt` 时才读取 `OPENAI_API_KEY`，否则会传入假 key `na`。NewAPI/DeepSeek、GLM、MiniMax 等 OpenAI-compatible 模型名通常都不包含 `gpt`，所以即使设置了真实 API key，也不会被使用。

现在改为依次读取：

```js
process.env.OPENAI_API_KEY || process.env.YURA_API_KEY || process.env.MINIMAX_API_KEY || 'na'
```

这样可以继续兼容 OpenAI，也可以用 MiniMax 或其他 OpenAI-compatible API。

当前正式 baseline 推荐使用 `https://newapi.llzzaa.com/v1` 上的 `deepseek-v4-pro`。该网关会拦截 OpenAI Node SDK 默认的 `User-Agent`，所以 YuraScanner 覆盖为 `YuraScanner`，也可以通过 `YURA_API_USER_AGENT` 调整。这是 provider 传输层兼容设置，用于避免网关拦截 SDK 默认请求头，不改变爬虫策略。

MiniMax 适配仍然保留用于复现实验：当模型名包含 `MiniMax` 时，YuraScanner 会在请求体中加入 `reasoning_split: true`。这属于 provider 级输出格式配置，用于让 MiniMax 把 reasoning 放到 `reasoning_details`，避免 `<think>...</think>` 混入 YuraScanner 用来解析任务/命令的 `message.content`。DeepSeek/GLM 不会自动发送这个参数，正式 DeepSeek 运行建议设置 `YURA_REASONING_SPLIT=false`。

### `src/config.js`

新增：

```js
YURA_API_TIMEOUT_MS
```

用于覆盖单次 LLM API 请求的超时时间。默认值仍为上游风格的 `90000` ms；只有显式设置环境变量时才改变行为。

这项修改的原因是 NewAPI/DeepSeek 在长 prompt 或服务端排队时偶尔会超过 90 秒。原逻辑会打印：

```text
[!] API error during attempt N (Error: API call timed out.).
```

然后进入下一次重试。把 timeout 做成环境变量后，可以在不改源码的情况下按实验环境调整，例如：

```bash
YURA_API_TIMEOUT_MS=180000 scripts/run-mindskip.sh admin "$STATUS"
```

这只影响“等待 LLM 响应多久”，不改变任务生成 prompt、页面动作决策、爬取策略或 XSS attack phase。

### `src/common-utils/login-module.js`

YuraScanner 原本只把 `input[type=submit]` 当作登录提交按钮。MindSkip 的 Element UI 登录按钮是普通 `button`，所以原逻辑会填好账号密码后走原生 form submit，结果变成类似：

```text
?userName=student&password=123456#/login
```

而不是触发 Vue 的登录请求。

现在登录模块也会识别：

- `type="button"`
- `BUTTON` 元素

这样 student/admin 登录都可以自动完成。

### `src/common-utils/page-wrapper.js`

导航改为：

```js
waitUntil: 'domcontentloaded'
timeout: 120000
```

原因是第一次访问 MindSkip 的插桩 URL 时，`JSProxyInstrumenter` 需要对前端 JS 做插桩和缓存，可能超过 Puppeteer 默认 30 秒导航超时。

另外，页面因超时被关闭并重建后，现在会重新注入 BlackWidow 辅助脚本和 alert handler。否则会出现 `getXPath is not defined` 这类错误。

### `src/common-utils/util.js`

新增 `YURA_OUTPUT_DIR` / `--output-dir` 支持，用于把 YuraScanner 的输出写入独立目录。默认仍保持上游风格，写到 `baselines/yurascanner/output/`；只有显式设置输出目录或使用 `scripts/run-mindskip.sh` 时才改变输出位置。

这项改动只影响日志、截图、URL/form 结果等文件保存路径，不改变任务生成、页面探索、点击、表单填写或 attack phase 逻辑。它的目的是支持并行运行多个 YuraScanner 实例，避免共享的 `output/task_generation_log.csv`、`output/task_execution_log.csv`、`output/autotasklist.txt` 等文件互相覆盖。

### `src/debug/statistics-module.js`、`src/debug/screenshot-module.js`、`src/modules/tasks-module.js`、`src/bridge/llm-bridge.js`

这些文件原本分别硬编码写入 `output/` 下的 task 日志、截图、`autotasklist.txt` 和 chat history。现在统一通过 `util.getOutputDir()` / `util.getOutputPath()` 取输出路径。

### `src/modules/attack-module.js`

上游默认使用共享的 `payload-files/` 目录生成 XSS 文件 payload。并行运行时，一个实例进入 attack phase 会清空该目录，可能影响另一个实例。现在 payload 临时文件改为写入当前输出目录下的 `payload-files/` 子目录。

### `src/main.js`

新增命令行参数：

```bash
--output-dir <dir>
```

该参数和 `YURA_OUTPUT_DIR` 等价，优先级更高，主要用于直接调用 `node src/main.js` 或本地 `yurascanner` wrapper 时隔离输出。

### `src/modules/tasks-module.js`

从 taskfile 读取任务时，原逻辑把任务队列项写成：

```js
[this.startUrl, task]
```

但后续 trace replay 期望第一个元素是动作数组，不是 URL 字符串。结果会把 URL 逐字符当作 trace 回放。

现在改为：

```js
[[], task]
```

同时跳过空行，避免产生空任务。

### `src/modules/main-module.js`

URL/form 收集失败时，增加空数组兜底：

```js
... || []
```

原因是 SPA 页面跳转时可能触发 `Execution context was destroyed`，原本恢复失败后会返回空值，随后 `for ... of` 直接崩溃。

## 新增的文件

### `scripts/run-mindskip.sh`

MindSkip 专用运行包装脚本。它会：

- 从 MindSkip `status.json` 读取 student 的 `url` 或 admin 的 `admin_url`
- 设置默认账号密码
- 使用本地 Node 18
- 使用 `/usr/bin/google-chrome`
- 默认启用 YuraScanner 的 `--autotask`，让工具自行生成任务
- 传入 NewAPI/DeepSeek/OpenAI-compatible 模型配置
- 默认总运行时长为 240 分钟，可通过 `YURA_TIMEOUT_MINUTES` 覆盖
- 默认传入 `--screenshot`，但当 `YURA_SCREENSHOT=0` 时不传该参数
- 默认为每次执行创建独立输出目录：`output/runs/mindskip-<run_id>-<role>-<timestamp>-<pid>/`
- 默认保留 YuraScanner 的 XSS attack phase；只调试爬取时可设 `YURA_SKIP_ATTACK=1`
- 启动前加载本地 `.env`

`YURA_SCREENSHOT=0` 是为了绕开 MindSkip admin 端长跑中观察到的 Puppeteer screenshot debug 路径问题。典型现象是：

```text
TargetCloseError: Protocol error (Target.activateTarget): Session closed.
```

该错误发生在 YuraScanner 截图阶段，而不是 MindSkip 页面点击本身。由于 YuraScanner 在 `CLICK` 和 `STOP` 前都会尝试截图，截图失败会让动作无法真正执行，LLM 会反复看到相同页面并重复输出 `CLICK` 或 `STOP`，直到达到单任务最大步数。

关闭截图只影响调试截图文件，不改变页面表示、LLM prompt、动作选择、点击、表单填写、URL/form 收集或 attack phase 原理。正式统计 coverage 时推荐：

```bash
YURA_API_TIMEOUT_MS=180000 YURA_SCREENSHOT=0 NODE_OPTIONS="--max-old-space-size=49152" scripts/run-mindskip.sh admin "$STATUS"
```

手写 MindSkip 任务文件已删除。正式评估 YuraScanner 时不提供人工任务列表，避免把测试变成“人工提示增强版”。如果后续只是调试某个路径，仍可显式设置 `YURA_TASKFILE=/path/to/tasks.txt`，包装脚本会切换到 `--taskfile` 模式。

### `docs/projects/mindskip/runbook.md`

具体运行说明，包括依赖安装、启动 MindSkip、配置 NewAPI/DeepSeek、运行 student/admin 端扫描、查看输出等。

### `docs/providers/newapi.md`

NewAPI/DeepSeek/GLM 配置说明。该文件是当前推荐 provider 的共享文档，后续其他项目如 mogu、mall 也可以复用。

### `docs/providers/minimax.md`

MiniMax API 配置说明。该文件保留为历史/可选 provider 文档，主要用于复现早期 MiniMax 测试。

### `.gitignore`

新增忽略：

```text
node_modules/
output/
payload-files/
.env
```

原因是依赖、扫描输出、攻击 payload 临时文件和本地 API key 都不应该提交。

## 已完成验证

已在本机完成以下验证：

- 使用本地 Node 18 执行 `node src/main.js --help`
- Puppeteer 使用 `/usr/bin/google-chrome` 成功启动
- 启动了 MindSkip fresh run：`yura_student_codex`
- student smoke run 曾用临时任务文件验证登录并到达 `#/index`
- admin smoke run 曾用临时任务文件验证登录并到达 `#/dashboard`
- YuraScanner 默认在 `baselines/yurascanner/output/` 下生成输出；MindSkip wrapper 会为每次运行生成独立子目录
- MindSkip 在 `.runtime/mindskip/<run_id>/` 下生成 backend/frontend coverage

## LLM Provider 配置方式

当前推荐的 NewAPI/DeepSeek 配置已单独放到：

```text
docs/providers/newapi.md
```

历史 MiniMax 配置保留在：

```text
docs/providers/minimax.md
```

不要把真实 API key 写入会被 git 跟踪的文件。推荐使用 `baselines/yurascanner/.env` 或临时 shell 环境变量。
