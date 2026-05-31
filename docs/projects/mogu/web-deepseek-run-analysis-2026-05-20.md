# mogu Web DeepSeek Run Analysis - 2026-05-20

本文分析 YuraScanner 在 mogu public web 前端上的一次完整运行结果。运行命令为：

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
scripts/run-mogu.sh "$STATUS"
```

本次分析只读取已有输出和覆盖率文件，没有启动、停止或修改任何正在运行的服务。

## 结论摘要

YuraScanner 本次在 mogu 上已经成功跑通基础流程：wrapper 完成用户准备和前端资产预热，YuraScanner 打开登录弹窗并完成登录，随后执行 autotask 任务生成、任务执行、截图保存、URL 记录和覆盖率采集。

但是，本次结果的有效探索深度有限。主要原因是 mogu 当前适配目标是 public web SPA，不包含后台管理端；而 YuraScanner 从公共博客页面的文字标签中生成了大量“新增/编辑/删除博客、分类、标签、用户、图片”等偏后台管理语义的任务。这些任务在 public web 页面上多数没有真实操作入口，所以执行阶段出现了 13 个 0-step 任务、9 次 LLM 命令失败重试，以及若干点击无效/不可点击现象。

三项核心结果如下：

| 指标 | 本次结果 | 说明 |
| --- | ---: | --- |
| Coverage (JS Frontend) | 69.79% line coverage, 783/1122 lines | 同时记录 statement 34.15%、branch 18.00%、function 24.70%。由于前端是压缩后的 bundle，line coverage 偏乐观，statement/branch/function 更能反映探索深度。 |
| Coverage (Java Backend) | 16.62% line coverage, 1772/10662 lines | JaCoCo 总覆盖率；instruction 11.33%、branch 4.39%、method 21.69%。 |
| #Detected XSS Vuln. | 0 | `[forms]` 文件为空、`payload-files/` 为空，且没有 `[successful xss]` 输出文件。本次未检测到 XSS，但这不等价于证明 mogu 没有 XSS。 |

## 输入文件

YuraScanner 输出目录：

```text
baselines/yurascanner/output/runs/mogu-yura_web_001-web-20260520T094608Z-2933460/
```

关键文件：

- `[urls] 2026-05-20T09:46:43.157Z`
- `[forms] 2026-05-20T09:46:43.157Z`
- `task_generation_log.csv`
- `task_execution_log.csv`
- `chat-histories/[tasks] 2026-05-20T09:46:43.158Z.md`
- `chat-histories/[main] 2026-05-20T09:46:43.160Z.md`
- `prewarm-web-assets.txt`
- `screenshots/2026-05-20T09:46:43.156Z/`
- `payload-files/`

mogu 覆盖率目录：

```text
fcrawler_repos/mogu/.runtime/mogu/yura_web_001/
```

关键文件：

- `status.json`
- `frontend_coverage/coverage-final.json`
- `frontend_coverage/lcov.info`
- `frontend_coverage/time-coverage.jsonl`
- `backend_coverage/report.csv`
- `backend_coverage/report.xml`
- `backend_coverage/time-coverage.jsonl`
- `backend_coverage/report-html/`

## 运行元信息

`status.json` 显示本次部署运行在：

```text
compose_project: mogu_yura_web_001
network:         mogu_yura_web_001_default
url:             http://localhost:33137/#/
raw_url:         http://localhost:33136/#/
```

本次 wrapper 预热了 42 个前端资源，包括：

- `static/cdn/vue.js`
- `static/cdn/element-ui.js`
- `static/js/app.83e33790b042b801199a.js`
- `static/js/vendor.ffb787da6a1c4a37e494.js`
- 多个按路由切分的 `static/js/<chunk>.js`

这说明 `JSProxyInstrumenter` 的冷缓存预热逻辑被触发，前端 JS 覆盖率采集文件也成功生成。

## 登录分析

从运行日志看，登录流程已经成功：

```text
[INFO] Opening login dialog...
[INFO] Logging in...
[INFO] Reloading page after modal login...
[INFO] Stored login state found; continuing...
```

这符合 mogu 的前端特征：登录入口不是独立 `/login` 路由，而是右上角 `登录` 按钮打开的 Element UI 弹窗。当前 `scripts/run-mogu.sh` 会先通过 `raw_url` 准备 `userA / user123456`，再让 YuraScanner 通过 instrumented URL 走真实 UI 登录流程。

因此，本次低覆盖率不是登录失败导致的。更准确地说：登录成功了，但 public web 登录用户可操作的页面能力有限，YuraScanner 又生成了偏后台 CRUD 的任务，导致后续任务执行的有效状态推进不足。

## URL 与表单发现

URL 发现结果：

```text
urlRecords: 12
uniqueUrls: 12
```

记录到的 URL：

```text
1.  http://localhost:33137/#/
2.  http://localhost:33137/#/about
3.  http://localhost:33137/#/sort
4.  http://localhost:33137/#/classify
5.  http://localhost:33137/#/tag
6.  http://localhost:33137/#/subject
7.  http://localhost:33137/#/messageBoard
8.  http://localhost:33137/
9.  http://localhost:33137/#/list?author=admin
10. http://localhost:33137/#
11. http://localhost:33137/#/500
12. http://localhost:33137/#/list?sortUid=a03d7290b1c04b6eaf46659661b47032
```

表单发现结果：

```text
[forms] 2026-05-20T09:46:43.157Z: 0 bytes
```

这意味着 YuraScanner 没有记录到可供攻击阶段使用的 HTML form。mogu public web 虽然有登录弹窗、留言板、评论等交互，但这些多由 Vue + Element UI 组件渲染，并不一定表现为 YuraScanner 表单收集器能识别的传统 `<form>`。同时，任务执行也没有稳定进入留言/评论提交路径，所以最终 form 输出为空。

## Autotask 生成分析

`task_generation_log.csv` 显示本次共生成 43 个任务，分 6 批产生：

| 任务 ID 范围 | elapsedTime | 任务来源特征 |
| --- | --- | --- |
| 0-12 | 00:01:41 | 首页文章、分类、用户投稿、友链、联系方式等标签 |
| 13-27 | 00:04:50 | 顶部导航：首页、关于我、归档、分类、标签、专题、留言板 |
| 28-33 | 00:06:01 | 网站首页、搜索 |
| 34-36 | 00:07:05 | 博客源码 |
| 37-39 | 00:20:39 | 返回、回首页、点我看图，疑似错误页/特殊页面标签 |
| 40-42 | 00:22:15 | 文章详情/推荐内容/作者等标签 |

生成出的任务包括：

```text
- Add a blog post
- Edit a blog post
- Delete a blog post
- Add a blog category
- Edit a blog category
- Delete a blog category
- Add a user submission
- Edit a user submission
- Delete a user submission
- Add a friend link
- Edit a friend link
- Delete a friend link
- Send email
- Add a post
- Edit a post
- Delete a post
- Add a category
- Edit a category
- Delete a category
- Add a tag
- Edit a tag
- Delete a tag
- Create a special topic
- Edit a special topic
- Delete a special topic
- Post a message
- Edit a message
- Delete a message
- Add an item to the homepage
- Add a saved search
- Edit an item on the homepage
- Edit a saved search
- Delete an item from the homepage
- Delete a saved search
- Add blog source code
- Edit blog source code
- Delete blog source code
- Add a picture
- Edit a picture caption
- Delete a picture
- Add a cloud server promotional banner
- Edit the JVM garbage collection concepts article
- Delete the user “陌溪”
```

这些任务说明 DeepSeek/NewAPI 调用正常，LLM 能稳定返回任务列表。但任务质量和目标页面不匹配：public web 不是后台管理端，没有新增/编辑/删除博客、分类、标签、用户、图片、首页内容等入口。`Post a message` 可能与留言板相关，是少数较贴近 public web 能力的任务；但 `[forms]` 仍然为空，说明执行阶段没有形成可攻击/可记录的表单路径。

## 任务执行分析

`task_execution_log.csv` 显示 43 个任务均进入执行循环：

```text
tasks:          43
total steps:    76
zero-step tasks:13
screenshots:    276
```

任务执行日志中记录的任务动作总时长为 31 分 21 秒。按 YuraScanner 自身时间戳，最后一个任务结束在 `01:03:30`。

步数最多的任务：

| taskId | task | duration | steps |
| ---: | --- | ---: | ---: |
| 2 | Delete a blog post | 00:03:10 | 10 |
| 0 | Add a blog post | 00:02:25 | 6 |
| 3 | Add a blog category | 00:02:00 | 6 |
| 9 | Add a friend link | 00:02:00 | 6 |
| 10 | Edit a friend link | 00:02:18 | 6 |
| 17 | Edit a category | 00:02:08 | 5 |
| 11 | Delete a friend link | 00:01:33 | 4 |

0-step 任务：

```text
4  - Edit a blog category
12 - Send email
14 - Edit a post
23 - Edit a special topic
28 - Add an item to the homepage
29 - Add a saved search
31 - Edit a saved search
33 - Delete a saved search
34 - Add blog source code
35 - Edit blog source code
36 - Delete blog source code
37 - Add a picture
42 - Delete the user “陌溪”
```

这些 0-step 任务基本都属于 public web 不具备的后台/编辑类能力。YuraScanner 在没有合理下一步时会直接停止，或者在 LLM 输出无效命令后重试。

`chat-histories/[main]` 中共出现 9 次：

```text
The execution of your last command failed.
```

此外，用户终端输出中还出现一次自动点击阶段的 DOM 点击异常：

```text
Error: Node is either not clickable or not an HTMLElement
autotask 1 trace click,//*[@id="437191df3c0dfb34ae632d6c04d61664"]
```

该异常没有中断整体流程，后续仍然完成了任务生成和任务执行。但它说明 autotask 的一次候选元素点击失败，可能对应非 HTMLElement、被遮挡、已脱离 DOM、或只是文本/布局节点而非可点击控件。

## Coverage (JS Frontend)

前端最终覆盖率来自：

```text
fcrawler_repos/mogu/.runtime/mogu/yura_web_001/frontend_coverage/coverage-final.json
fcrawler_repos/mogu/.runtime/mogu/yura_web_001/frontend_coverage/lcov.info
fcrawler_repos/mogu/.runtime/mogu/yura_web_001/frontend_coverage/time-coverage.jsonl
```

最终总体覆盖率：

| JS metric | covered / total | coverage |
| --- | ---: | ---: |
| line | 783 / 1122 | 69.79% |
| statement | 7324 / 21449 | 34.15% |
| branch | 3945 / 21921 | 18.00% |
| function | 1661 / 6726 | 24.70% |

时间序列显示前端覆盖率从第一条记录到最后一条记录有小幅增长：

| 时间 | elapsedMs | line | statement | branch | function |
| --- | ---: | ---: | ---: | ---: | ---: |
| 2026-05-20T09:49:06.777Z | 532344 | 69.41% | 31.86% | 15.88% | 21.69% |
| 2026-05-20T10:49:01.901Z | 4127468 | 69.79% | 34.15% | 18.00% | 24.70% |

主要 JS 文件覆盖率：

| 文件 | line | statement | branch | function |
| --- | ---: | ---: | ---: | ---: |
| `/static/js/app.83e33790b042b801199a.js` | 100.00% | 29.44% | 20.78% | 29.93% |
| `/static/js/vendor.ffb787da6a1c4a37e494.js` | 100.00% | 49.48% | 33.85% | 49.12% |
| `/static/js/0.773a98e53cde820e427b.js` | 25.00% | 5.20% | 1.30% | 7.10% |
| `/static/cdn/vue.js` | 69.92% | 59.49% | 47.05% | 66.04% |
| `/static/cdn/element-ui.js` | 100.00% | 20.67% | 7.82% | 10.13% |

解释：

- line coverage 看起来较高，主要因为多数生产 bundle 是压缩文件，很多应用代码在单行或少量行内，行覆盖率会天然偏乐观。
- statement、branch、function 覆盖率明显更低，说明虽然页面加载和基础导航执行了，但很多组件分支、事件处理和业务函数没有被触发。
- `/static/js/app...js` 的 statement 只有 29.44%，branch 只有 20.78%，更符合本次任务执行“停留在公共展示页面、较少成功提交交互”的现象。
- `/static/js/0...js` 覆盖率很低，可能是某个懒加载页面 chunk 被加载但没有深入执行。

## Coverage (Java Backend)

后端最终覆盖率来自：

```text
fcrawler_repos/mogu/.runtime/mogu/yura_web_001/backend_coverage/report.csv
fcrawler_repos/mogu/.runtime/mogu/yura_web_001/backend_coverage/report.xml
fcrawler_repos/mogu/.runtime/mogu/yura_web_001/backend_coverage/time-coverage.jsonl
```

JaCoCo 总体覆盖率：

| Java metric | covered / total | coverage |
| --- | ---: | ---: |
| line | 1772 / 10662 | 16.62% |
| instruction | 8665 / 76454 | 11.33% |
| branch | 380 / 8653 | 4.39% |
| method | 734 / 3384 | 21.69% |
| class | 163 / 312 | 52.24% |

按逻辑模块粗分：

| 模块 | classes | line | instruction | branch | method |
| --- | ---: | ---: | ---: | ---: | ---: |
| mogu-web public backend | 27 | 23.83% | 23.47% | 12.50% | 48.90% |
| mogu-admin | 50 | 19.91% | 17.80% | 0.00% | 38.43% |
| mogu-xo shared/service | 65 | 15.38% | 9.96% | 5.34% | 10.00% |
| shared commons/base/utils | 163 | 14.55% | 9.21% | 2.59% | 23.24% |
| mogu-gateway | 2 | 22.73% | 18.75% | n/a | 36.36% |
| mogu-picture | 2 | 0.00% | 0.00% | 0.00% | 0.00% |
| third-party/bootstrap | 3 | 29.63% | 20.63% | 0.00% | 87.50% |

覆盖行数最多的类：

| 类 | covered / total lines | line coverage |
| --- | ---: | ---: |
| `com.moxi.mogublog.xo.service.impl.BlogServiceImpl` | 329 / 1177 | 28.0% |
| `com.moxi.mogublog.xo.service.impl.WebConfigServiceImpl` | 87 / 143 | 60.8% |
| `com.moxi.mogublog.web.restapi.CommentRestApi` | 85 / 479 | 17.7% |
| `com.moxi.mogublog.web.restapi.LoginRestApi` | 74 / 118 | 62.7% |
| `com.moxi.mogublog.web.restapi.IndexRestApi` | 33 / 38 | 86.8% |
| `com.moxi.mogublog.web.restapi.BlogContentRestApi` | 29 / 52 | 55.8% |

未覆盖行数最多的类：

| 类 | missed lines | covered / total lines |
| --- | ---: | ---: |
| `com.moxi.mogublog.xo.service.impl.BlogServiceImpl` | 848 | 329 / 1177 |
| `com.moxi.mogublog.web.restapi.CommentRestApi` | 394 | 85 / 479 |
| `com.moxi.mogublog.web.restapi.AuthRestApi` | 360 | 6 / 366 |
| `com.moxi.mogublog.xo.service.impl.AdminServiceImpl` | 250 | 28 / 278 |
| `com.moxi.mogublog.utils.DateUtils` | 214 | 0 / 214 |
| `com.moxi.mogublog.xo.service.impl.CategoryMenuServiceImpl` | 193 | 1 / 194 |
| `com.moxi.mogublog.utils.FileUtils` | 163 | 0 / 163 |
| `com.moxi.mogublog.xo.service.impl.UserServiceImpl` | 143 | 1 / 144 |

解释：

- `mogu-web public backend` 是本次目标面，line coverage 23.83%，明显高于整体 16.62%，说明 public web 的 API 确实被触达。
- `IndexRestApi`、`LoginRestApi`、`BlogContentRestApi`、`CommentRestApi` 有明显覆盖，符合首页、登录、文章内容、评论相关接口被访问的预期。
- `mogu-picture` 为 0%，说明本次没有有效触发图片服务业务接口。虽然 LLM 生成了 “Add/Edit/Delete picture” 任务，但 public web 没有对应可执行路径。
- `mogu-admin` 有一定覆盖，更多来自服务启动、配置、安全类、共享调用或间接接口，不代表 YuraScanner 已经进入 admin 前端。
- branch coverage 只有 4.39%，说明后端复杂条件分支、异常分支、管理操作、写入流程大多没有被触发。

## #Detected XSS Vuln.

本次 XSS 检测结果：

```text
#Detected XSS Vuln.: 0
```

证据：

- `[forms] 2026-05-20T09:46:43.157Z` 为 0 bytes。
- `payload-files/` 下没有 payload 文件。
- 输出目录没有 `[successful xss] <timestamp>` 文件。
- 对输出目录搜索 `xss`、`payload`、`successful` 未发现成功漏洞记录。

解释：

YuraScanner 的 XSS 阶段依赖前面发现的表单/输入面。本次没有收集到 form，所以没有形成有效 payload 投放路径。这个结果应解释为“本次运行未检测到 XSS”，而不是“mogu public web 不存在 XSS”。

## 异常与风险点

### 1. 任务语义明显偏离 public web 能力

大量任务是后台 CRUD 语义，例如新增/编辑/删除博客、分类、标签、用户、图片、首页内容。这些能力不在当前 mogu public web 目标面中。该问题不是 DeepSeek API 不可用，而是 YuraScanner 的 label-only task generation 对中文博客展示页理解不足，会从“分类/标签/专题/文章标题”等展示性标签推断出管理任务。

### 2. 13 个任务没有产生有效动作

13/43 个任务 steps 为 0，占比 30.23%。这些任务通常在当前页面找不到合理下一步，LLM 或执行器直接停止。

### 3. 9 次命令执行失败重试

`chat-histories/[main]` 中出现 9 次命令失败提示。结合终端里的 `Node is either not clickable or not an HTMLElement`，说明 YuraScanner 在部分候选元素上存在点击失败、无效命令或页面状态不匹配。

### 4. 表单收集为空导致 XSS 阶段没有实际覆盖

本次 forms 为空，XSS 检测结果为 0。这个 0 对漏洞发现指标是有效输出，但对安全结论的证明力较弱。若要评估 XSS 能力，需要让 crawler 稳定进入留言板、评论、用户投稿、个人资料等包含真实输入的路径，并确认这些输入能被 YuraScanner 的 form/input collector 捕获。

### 5. 发现了 `#/500`

URL 日志中包含：

```text
http://localhost:33137/#/500
```

并且后续任务生成中出现了“返回/回首页/点我看图”一类标签。这说明 autotask 期间至少触发过错误页或特殊页面。该页面没有中断 run，但会污染任务生成上下文，产生 “Add a picture” 这类不适合目标面的任务。

## 整体判断

本次测试可以判定为“部署和 baseline 运行链路成功，探索质量一般”：

- 成功项：YuraScanner 能启动、能使用 DeepSeek/NewAPI、能登录 mogu、能生成任务、能执行任务、能记录 URL/截图、能输出前后端覆盖率。
- 不足项：任务生成偏后台语义，public web 可执行动作少，表单收集为空，XSS 阶段没有实际投放面。
- 覆盖率结论：前端 line coverage 69.79% 但 statement/branch/function 较低；后端整体 line coverage 16.62%，public web 相关后端 line coverage 23.83%。这与“页面加载和基础导航较多，深层业务动作较少”的现象一致。

## 后续建议

为了让 YuraScanner 在 mogu 上产生更可比的 baseline 结果，建议保留当前 autotask run 作为“纯自动任务生成”结果，同时增加一个 hand-written task file 的对照 run。任务应限定为 public web 真实可做的动作，例如：

```text
Search for a blog post
Open a blog post
Open a category page
Open a tag page
Open the archive page
Open the message board
Post a message
Open an author page
Click load more
Return to the homepage
```

运行方式可沿用现有 wrapper：

```bash
YURA_TASKFILE=/path/to/mogu-web-tasks.txt scripts/run-mogu.sh "$STATUS"
```

如果只想评估覆盖率而不是 XSS，可以使用：

```bash
YURA_SKIP_ATTACK=1 scripts/run-mogu.sh "$STATUS"
```

如果后续部署合同中增加独立 admin 前端，再单独做 admin surface 的 YuraScanner 适配。不要把 public web 的结果解释为 admin 功能覆盖。
