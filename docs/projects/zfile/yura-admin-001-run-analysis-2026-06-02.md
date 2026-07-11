# ZFile YuraScanner Admin Run Analysis - 2026-06-02

## 结论摘要

本报告分析 `zfile-yura_admin_001-admin-formal-20260602T075519Z-861889` 这一轮 YuraScanner admin 模式运行，以及对应 ZFile 运行目录 `fcrawler_repos/ZFile/.runtime/zfile/yura_admin_001` 中的前后端 coverage 结果。

核心结论：

- 本次运行没有完整结束。YuraScanner 在后续 aggressive XSS attack 阶段发生 Node/V8 heap out of memory，并以 `Aborted (core dumped)` 退出。
- YuraScanner 已完成一轮较长的 admin 导航/任务执行阶段：记录 81 条 task execution、127 条 form 观测、28 个唯一 URL、148 个 payload 文件。
- 未发现可确认的 XSS 漏洞报告文件；本报告将 `#Detected XSS Vuln.` 计为 `0 confirmed`，但由于进程崩溃，该数值只能代表“本次已落盘输出中没有确认漏洞”，不能代表 ZFile 没有 XSS。
- 前端 JS 覆盖主要集中在 ZFile SPA 主 bundle 与若干 admin 路由 chunk；statement 覆盖约 `50.89%`，function 覆盖约 `40.07%`，branch 覆盖约 `31.28%`。
- Java 后端覆盖以登录、站点配置、短链、分享、下载日志、用户管理、本地存储等 admin/API 路径为主；line 覆盖约 `22.90%`，method 覆盖约 `29.91%`，branch 覆盖仅 `3.17%`。
- 该 run 使用的是 `yura_admin_001` 现有 runtime。如果该 runtime 在后续 seed patch 之前已经启动，那么后来补充的短链/下载日志 seed 不会体现在这次运行中。

## 运行元信息

| 项目 | 值 |
| --- | --- |
| Target | ZFile |
| Tool | YuraScanner |
| Role | `admin` |
| 用户命令 | `./scripts/run-zfile.sh admin "/data/fcrawler_repos/ZFile/.runtime/zfile/yura_admin_001/status.json"` |
| YuraScanner 输出目录 | `baselines/yurascanner/output/runs/zfile-yura_admin_001-admin-formal-20260602T075519Z-861889/` |
| Coverage 目录 | `fcrawler_repos/ZFile/.runtime/zfile/yura_admin_001/` |
| ZFile instrumented URL | `http://localhost:33693/` |
| ZFile raw URL | `http://localhost:33692/` |
| Login URL | `http://localhost:33693/login` |
| Admin account | `admin / zfile123` |
| Run ID | `yura_admin_001` |
| Compose project | `zfile_yura_admin_001` |

本报告使用以下文件作为数据来源：

- `baselines/yurascanner/output/runs/zfile-yura_admin_001-admin-formal-20260602T075519Z-861889/task_execution_log.csv`
- `baselines/yurascanner/output/runs/zfile-yura_admin_001-admin-formal-20260602T075519Z-861889/task_generation_log.csv`
- `baselines/yurascanner/output/runs/zfile-yura_admin_001-admin-formal-20260602T075519Z-861889/[forms] 2026-06-02T07:56:13.806Z`
- `baselines/yurascanner/output/runs/zfile-yura_admin_001-admin-formal-20260602T075519Z-861889/[urls] 2026-06-02T07:56:13.806Z`
- `baselines/yurascanner/output/runs/zfile-yura_admin_001-admin-formal-20260602T075519Z-861889/chat-histories/`
- `baselines/yurascanner/output/runs/zfile-yura_admin_001-admin-formal-20260602T075519Z-861889/payload-files/`
- `fcrawler_repos/ZFile/.runtime/zfile/yura_admin_001/frontend_coverage/`
- `fcrawler_repos/ZFile/.runtime/zfile/yura_admin_001/backend_coverage/`
- `/home/lzn/.codex/attachments/937050e3-6e94-4b45-9ff9-450191260dbd/pasted-text.txt`

## YuraScanner 输出总览

| 指标 | 数值 | 说明 |
| --- | ---: | --- |
| Output size | `1.2M` | 不含 coverage，仅 YuraScanner 输出目录 |
| Top-level non-payload files | `5` | forms、urls、task logs、prewarm assets |
| Chat histories | `3` | main / form / tasks |
| Payload files | `148` | 文件名形如 `<img src=x onerror=xss(...)>` |
| Task execution rows | `81` | taskId `0` 到 `80` |
| Tasks with steps > 0 | `60` | 有实际浏览器动作记录 |
| Tasks with 0 steps | `21` | 生成了任务但未执行动作或无法执行 |
| Total recorded steps | `83` | task log 中的 steps 总和 |
| Form observations | `127` | `[forms]` 文件行数 |
| Unique form URLs | `11` | 表单所在页面去重 |
| URL observations | `28` | `[urls]` 文件行数 |
| Unique URLs | `28` | URL 文件中每行唯一 |
| Confirmed vulnerability files | `0` | 未发现 `vuln` / `finding` / `report` 类输出 |

### 任务执行情况

`task_generation_log.csv` 记录了 81 个任务，主要来自按钮标签和已访问页面的语义推断。任务覆盖了以下后台功能簇：

- 用户管理：add/edit/delete user、virtual user、password/log 相关任务。
- 短链管理：add/edit/delete/search/reset/batch delete/export short links。
- 分享管理：add/edit/delete share item、view share list。
- 下载日志：download log、edit/filter download type/link/path/IP/UserAgent/Referer/time、delete logs。
- 站点与安全配置：site-setting、storage-list、view-setting、download-link setting、SSO、安全设置、访问控制。
- 登录页：logout 后又生成了 login credential / saved password / stored account 等任务。

`task_execution_log.csv` 显示任务执行阶段从 `00:07:29` 持续到 `00:53:57`，累计约 `1973s`。最长单个任务是 `Configure single sign-on`，耗时 `00:01:33`，记录 `4` 个 steps。最后一条任务是 `Delete a stored account`，耗时 `00:00:08`，但 `steps=0`。

需要注意，YuraScanner 生成的一些任务与 ZFile 页面真实能力并不完全一致。例如下载日志页面主要是查询/删除记录，并不存在真正的“Add a download record”业务表单；因此部分 task 为 `0` steps 是合理现象。

### URL 覆盖情况

URL 文件记录了 28 个唯一 URL，主要集中在 admin 后台：

| 页面类别 | URL 示例 |
| --- | --- |
| 站点配置 | `/admin/site-setting`, `/admin/site-setting#` |
| 存储源配置 | `/admin/storage-list`, `/admin/storage-list#` |
| 视图设置 | `/admin/view-setting`, `/admin/view-setting#` |
| 直链/短链设置 | `/admin/download-link/setting`, `/admin/download-link/setting#` |
| 短链管理 | `/admin/download-link`, `/admin/download-link#` |
| 分享管理 | `/admin/share-link`, `/admin/share-link#` |
| 下载日志 | `/admin/download-link/log`, `/admin/download-link/log#` |
| 用户管理 | `/admin/user-list`, `/admin/user-list#`, `/admin/user-edit/0`, `/admin/user-edit/undefined` |
| SSO | `/admin/sso`, `/admin/sso#` |
| 安全/访问控制 | `/admin/security-setting`, `/admin/access` |
| 登录日志 | `/admin/login-log`, `/admin/login-log#` |
| 登录页 | `/login` |

覆盖范围说明：

- admin 菜单中的主要配置页、列表页和日志页都被访问到。
- 短链、分享、下载日志、用户管理等页面不仅被访问，而且在 forms 和 task logs 中反复出现。
- `user-edit/undefined` 是一个异常/边缘 URL，可能来自对表格编辑按钮或动态路由参数的错误推断，建议后续 run 中关注该路径是否造成无效导航。

### Form 覆盖情况

forms 文件共 127 行，按 `containingUrl` 去重后涉及 11 个 URL。分布如下：

| containingUrl | 记录数 | 说明 |
| --- | ---: | --- |
| `/admin/site-setting` | `32` | 站点配置表单，包含文件 input，后续 XSS 注入阶段反复遇到 |
| `/admin/download-link` | `31` | 短链管理查询/操作表单 |
| `/admin/share-link` | `16` | 分享管理表单 |
| `/admin/user-list` | `13` | 用户列表查询/操作 |
| `/admin/download-link/log` | `11` | 下载日志查询/操作 |
| `/admin/login-log` | `11` | 登录日志查询/操作 |
| `/login` | `6` | 登出后登录页表单 |
| `/admin/sso` | `3` | SSO 配置表单 |
| `/admin/user-edit/0` | `2` | 虚拟用户/用户编辑表单 |
| `/admin/site-setting#` | `1` | hash 变体 |
| `/admin/download-link/log#` | `1` | hash 变体 |

`/admin/site-setting` 的表单里包含 `file` 类型字段；这与后续异常中的 `HTMLInputElement accepts a filename` 报错直接相关。

### 预热资源

`prewarm-admin-assets.txt` 只包含 5 个基础静态资源：

- `assets/index-25eb6331.js`
- `assets/index-db71f7b4.css`
- `assets/index-legacy-b5b2d9a0.js`
- `assets/polyfills-20bf1a0a.js`
- `assets/polyfills-legacy-508e5a68.js`

这说明 wrapper 预热的是 SPA 基础入口资源；后续 admin 路由 chunk 是通过实际导航逐步加载并进入 coverage 的。

## Coverage (JS Frontend)

前端 coverage 位于：

- `fcrawler_repos/ZFile/.runtime/zfile/yura_admin_001/frontend_coverage/coverage-final.json`
- `fcrawler_repos/ZFile/.runtime/zfile/yura_admin_001/frontend_coverage/lcov.info`
- `fcrawler_repos/ZFile/.runtime/zfile/yura_admin_001/frontend_coverage/report-html/index.html`
- `fcrawler_repos/ZFile/.runtime/zfile/yura_admin_001/frontend_coverage/time-coverage.jsonl`

### 汇总指标

| 指标 | Covered | Total | Coverage |
| --- | ---: | ---: | ---: |
| Statements | `13,676` | `26,873` | `50.89%` |
| Functions | `3,327` | `8,304` | `40.07%` |
| Branches | `7,421` | `23,722` | `31.28%` |
| LCOV lines | `89` | `89` | `100.00%` |
| LCOV files | `85` | - | - |

解释：

- `LCOV lines = 100%` 不应被单独当作前端覆盖结论。ZFile 前端是 Vite/Vue 构建后的压缩 bundle，很多 chunk 在 LCOV 中只对应 1 行或极少行；line 覆盖会被“单行 bundle”放大。
- 更有解释力的是 Istanbul statement/function/branch：本次 admin run 覆盖了一半左右的语句，但函数和分支覆盖仍明显偏低，说明大量 UI 分支、异常分支、外部服务配置分支、未访问路由 chunk 没有执行。

### 时间序列变化

`time-coverage.jsonl` 中前端 coverage 的关键点：

| 时间 | Statements | Branches | Functions |
| --- | ---: | ---: | ---: |
| `2026-06-02T08:16:19.477Z` | `10,603 / 21,591` | `5,749 / 19,081` | `2,390 / 6,414` |
| `2026-06-02T08:18:55.504Z` | `13,214 / 26,418` | `7,180 / 23,526` | `3,154 / 8,073` |
| `2026-06-02T08:20:58.321Z` | `13,676 / 26,873` | `7,421 / 23,722` | `3,327 / 8,304` |
| `2026-06-02T11:24:54.034Z` | `13,676 / 26,873` | `7,421 / 23,722` | `3,327 / 8,304` |

前端覆盖在 `08:20:58Z` 之后基本稳定。后续 aggressive attack 阶段虽然持续了很久，但没有明显增加新的 JS coverage；这通常说明攻击阶段主要反复作用于已访问过的表单/页面，而不是继续扩展新路由。

### 主要覆盖文件

按 LCOV line covered 排名前几项：

| 文件 | Lines | Functions | Branches |
| --- | ---: | ---: | ---: |
| `../assets/index-25eb6331.js` | `4 / 4` | `1426 / 3525` | `4224 / 11827` |
| `../assets/index-96a4e1cd.js` | `2 / 2` | `244 / 529` | `521 / 1768` |
| `../assets/vue3-clipboard.esm-f774ce6a.js` | `2 / 2` | `28 / 99` | `44 / 257` |
| `../assets/site-setting-7624107e.js` | `1 / 1` | route chunk loaded | route chunk loaded |
| `../assets/log-3893c289.js` | `1 / 1` | route chunk loaded | route chunk loaded |
| `../assets/login-f84bfe45.js` | `1 / 1` | route chunk loaded | route chunk loaded |
| `../assets/basic-setting-a6203811.js` | `1 / 1` | route chunk loaded | route chunk loaded |

覆盖含义：

- 主 bundle `index-25eb6331.js` 覆盖较深，是所有 admin 页面共享逻辑、Pinia store、Element Plus 组件、路由、请求封装等的集中位置。
- `site-setting`、`log`、`login`、`basic-setting` 等 route chunk 已加载，说明后台配置页、日志页和登录页确实被访问。
- 由于 run 在 aggressive attack 阶段 OOM，无法确认后续 XSS 检测阶段是否会进一步触发更多前端分支。

## Coverage (Java Backend)

后端 coverage 位于：

- `fcrawler_repos/ZFile/.runtime/zfile/yura_admin_001/backend_coverage/report.csv`
- `fcrawler_repos/ZFile/.runtime/zfile/yura_admin_001/backend_coverage/report.xml`
- `fcrawler_repos/ZFile/.runtime/zfile/yura_admin_001/backend_coverage/report-html/index.html`
- `fcrawler_repos/ZFile/.runtime/zfile/yura_admin_001/backend_coverage/time-coverage.jsonl`

### 汇总指标

| 指标 | Covered | Total | Coverage |
| --- | ---: | ---: | ---: |
| Instructions | `10,222` | `76,476` | `13.37%` |
| Branches | `322` | `10,150` | `3.17%` |
| Lines | `2,126` | `9,283` | `22.90%` |
| Complexity | `1,278` | `9,148` | `13.97%` |
| Methods | `1,217` | `4,069` | `29.91%` |
| Classes with line coverage | `218` | `415` | `52.53%` |
| Packages | `139` | - | - |

### 时间序列变化

后端 coverage 从启动后基础探活和登录阶段开始增长：

| 时间 | Instructions | Lines | Methods | Classes |
| --- | ---: | ---: | ---: | ---: |
| `2026-06-02T07:50:10.000Z` | `4,288 / 76,476` | `930 / 9,283` | `488 / 4,069` | `181 / 415` |
| `2026-06-02T07:50:27.000Z` | `4,988 / 76,476` | `1,072 / 9,283` | `641 / 4,069` | `182 / 415` |
| `2026-06-02T11:24:58.000Z` | `10,222 / 76,476` | `2,126 / 9,283` | `1,217 / 4,069` | `218 / 415` |

后端最终快照与前端一样，在 YuraScanner 崩溃后仍由 sidecar 记录。因此最终 coverage 是“该 runtime 截至 sidecar 最后一次采样”的覆盖，而不等价于一次完整成功结束的 YuraScanner run。

### 覆盖较高或与本次路径直接相关的类

| 类 | Lines | Coverage | 说明 |
| --- | ---: | ---: | --- |
| `im.zhaojun.zfile.module.link.controller.ShortLinkManagerController` | `54 / 59` | `91.53%` | 短链管理页频繁访问，导出/查询/删除相关路径被触达 |
| `im.zhaojun.zfile.module.log.controller.DownloadLogManagerController` | `30 / 46` | `65.22%` | 下载日志页被访问并产生查询/删除相关覆盖 |
| `im.zhaojun.zfile.module.user.controller.UserController` | `43 / 54` | `79.63%` | 登录、当前用户状态、用户侧接口被触达 |
| `im.zhaojun.zfile.module.config.service.SystemConfigService` | `76 / 128` | `59.38%` | 全局配置、站点配置、后端地址推断等路径被触达 |
| `im.zhaojun.zfile.module.share.service.ShareLinkService` | `73 / 226` | `32.30%` | 分享列表/分享链接相关路径有部分覆盖 |
| `im.zhaojun.zfile.module.storage.service.impl.LocalServiceImpl` | `33 / 123` | `26.83%` | 本地存储源列表/文件访问有部分覆盖 |
| `im.zhaojun.zfile.module.storage.context.StorageSourceContext` | `61 / 109` | `55.96%` | 存储源上下文解析在多页面访问中反复使用 |

### 包级覆盖观察

覆盖较明显的包包括：

- `im.zhaojun.zfile.module.link.controller`：`63 / 99` lines，`63.64%`。
- `im.zhaojun.zfile.module.log.controller`：`46 / 62` lines，`74.19%`。
- `im.zhaojun.zfile.module.user.controller`：`52 / 76` lines，`68.42%`。
- `im.zhaojun.zfile.module.config.service`：`76 / 128` lines，`59.38%`。
- `im.zhaojun.zfile.core.util`：`192 / 800` lines，`24.00%`，因为请求工具类、字符串处理、地址推断等公共逻辑被频繁调用。

覆盖不足的主要原因：

- ZFile 支持大量存储后端和外部服务集成；本部署只使用 local storage，因此 S3、WebDAV、FTP、OneDrive、Google Drive、Open115 等 provider 分支基本不会被触发。
- YuraScanner 主要走 admin UI 的正常流程；后端异常分支、参数校验失败分支、权限拒绝分支、过期链接/密码目录/复杂文件操作等路径覆盖有限。
- 本次 run 未完整结束，且 aggressive attack 反复集中在少数表单，未继续扩展后端业务路径。

## #Detected XSS Vuln.

| 项 | 结果 |
| --- | --- |
| Confirmed XSS vulnerabilities | `0` |
| Payload files generated | `148` |
| Explicit vulnerability/finding/report files | `0` |
| 本次结论可信度 | 不完整运行下的保守计数 |

解释：

- `payload-files/` 中的 148 个 `<img src=x onerror=xss(...)>` 文件代表 YuraScanner 生成/准备的 payload 文件，不代表漏洞确认。
- 粘贴的 stdout 中能看到大量 `<script>xss(...)</script>` 和文件 payload 注入记录，但没有看到“payload 执行成功”“confirmed XSS”“finding created”一类确认输出。
- 输出目录中没有发现 `vuln`、`finding`、`report`、`issue` 等漏洞结果文件。
- 因为进程在 aggressive attack 阶段崩溃，本次 `0 confirmed` 只能表示“已落盘结果中没有确认漏洞”，不能用于证明目标不存在 XSS。

因此，本次 `#Detected XSS Vuln.` 应记录为：

```text
#Detected XSS Vuln.: 0 confirmed
Run status: incomplete / crashed during aggressive attack
```

如果后续修复 OOM 并完成完整 run，才适合把该数字作为可比实验指标。

## 异常与失败分析

### 1. Node/V8 heap out of memory

用户粘贴的终端输出显示，YuraScanner 在 aggressive attack 阶段最终崩溃：

```text
FATAL ERROR: Reached heap limit Allocation failed - JavaScript heap out of memory
Aborted (core dumped)
```

GC 日志显示 heap 已达到约 `65GB` 量级，栈顶包含 `JsonParser` / `JSON.parse`。这说明进程在解析或持有极大的 JSON 对象时耗尽内存。结合本次 run 的行为，可能与以下因素叠加有关：

- aggressive attack 对同一表单反复恢复、重试、注入 payload。
- 浏览器状态、DOM 快照、表单历史或 payload 元数据不断累积。
- coverage 或代理侧产生的大型 JSON 数据被 YuraScanner 或 wrapper 加载。

报告无法仅凭现有输出确认具体是哪一个 JSON 对象导致 OOM，但可以确认本次不是正常结束。

### 2. file input 注入异常

stdout 多次出现：

```text
InvalidStateError: Failed to set the 'value' property on 'HTMLInputElement'
```

原因是 `/admin/site-setting` 表单包含 `file` input。浏览器安全模型禁止脚本把非空字符串直接赋给文件上传 input 的 `value`。YuraScanner 试图像普通文本框一样注入 payload，因此抛出异常。

影响：

- 单个 payload 注入失败后，YuraScanner 会继续尝试后续 payload。
- 这类异常本身不代表目标漏洞，只代表 scanner 对文件 input 的处理策略不兼容。
- 反复触发该异常可能增加恢复和重试成本，间接加剧内存增长。

### 3. execution context destroyed

stdout 多次出现：

```text
Execution context was destroyed, most likely because of a navigation. Attempt recovery...
```

这通常发生在表单提交、路由跳转、页面刷新或 SPA 重新挂载时。YuraScanner 有恢复逻辑，并且多次显示 `Stored login state found; continuing...`，说明登录态复用整体有效。

但是这也暴露出一个问题：在 aggressive attack 阶段，scanner 很可能在同一个站点配置表单上反复经历提交/跳转/恢复，再继续注入。这会降低 run 的探索效率，并可能造成状态和内存堆积。

### 4. 本次 run 对 seed data 的影响

该命令使用的是：

```text
/data/fcrawler_repos/ZFile/.runtime/zfile/yura_admin_001/status.json
```

如果 `yura_admin_001` runtime 是在最新 seed patch 之前启动的，那么后来新增的短链/下载日志 seed 不会出现在这次运行中。ZFile 的 seed SQL 只有 fresh `./setup.sh <run_id>` 时才会进入新容器数据库。

这对结果的影响是：

- 短链管理和下载日志页面即使被访问，表格数据可能较少或为空。
- YuraScanner 仍能发现查询/筛选/删除/导出等表单，但表格行级操作、复制链接、打开链接等覆盖可能不足。
- 若要评价补充 seed 后的效果，应使用新的 runtime，例如 `yura_admin_003`。

## 与 baseline 评价相关的解释

### 可比性

本次 run 不适合作为“完整 YuraScanner 结果”纳入最终横向对比，因为：

- scanner 崩溃，没有完成最终漏洞检测/汇总阶段。
- `#Detected XSS Vuln.` 是不完整 run 的保守计数。
- coverage 最终值来自 runtime sidecar 的持续采样，不代表 scanner 正常退出时的最终状态。

但它仍然有分析价值：

- 可以评价 YuraScanner 在 ZFile admin 后台的导航能力。
- 可以识别 scanner 与 Element Plus / Vue SPA / file input / hash route 的兼容性问题。
- 可以作为调参或修复前后的对照基线。

### 导航能力

YuraScanner 的 admin 导航能力整体有效：

- 成功进入主要 admin 菜单。
- 发现短链、分享、下载日志、用户、SSO、站点设置、安全设置、访问控制等页面。
- 生成并执行了大量与后台按钮/表格/表单相关的任务。

不足之处：

- 一些任务来自浅层按钮语义，和真实业务能力不完全对应。
- 对日志类只读页面生成了“新增/编辑”类任务，导致 steps 为 0。
- 对 `input[type=file]` 的处理不兼容。
- aggressive attack 阶段陷入重复恢复/重试，最终 OOM。

### Coverage 解读

前端 coverage 相对高于后端 coverage，原因是 SPA 主 bundle 和 Element Plus/路由/store 公共逻辑在 admin 页面间复用较多；只要访问后台菜单，主 bundle 的大量语句就会被计入。

后端 coverage 较低但符合预期：

- ZFile 后端功能面很大，包含大量 provider、权限、文件操作、分享、短链、日志、SSO、安全配置等路径。
- 本次 run 以 admin UI 导航和表单注入为主，对底层文件操作、外部存储 provider、异常分支触达有限。
- 后端 branch 覆盖 `3.17%` 明显偏低，说明安全/异常/边界分支仍大量未被探索。

## 后续建议

### 对下一轮实验

建议重新启动 fresh runtime 并使用新 seed：

```bash
cd /data/fcrawler_repos/ZFile
./setup.sh yura_admin_003
cd /home/lzn/fcrawler/baselines/yurascanner
./scripts/run-zfile.sh admin "/data/fcrawler_repos/ZFile/.runtime/zfile/yura_admin_003/status.json"
```

这样可以确保短链管理和下载日志页面包含最小 deterministic 数据，减少空表对 admin baseline 的影响。

### 对 YuraScanner 兼容性

建议在 YuraScanner 或 wrapper 层做以下限制：

- 对 `input[type=file]` 不要直接设置 `value`；如果确实测试上传，应使用浏览器自动化框架的 file upload API。
- 对同一表单的 aggressive attack 设置最大重试次数，尤其是 `/admin/site-setting` 这种会触发文件 input 和路由恢复的表单。
- 把 stdout/stderr 同步落盘到 run 目录，避免只能依赖外部粘贴文本定位失败。
- 对大型 JSON 解析和历史状态保留做上限控制，防止单次 run 进入几十 GB 级 heap。
- 若只想获得可比 coverage，先关闭或限制 aggressive attack；若只想测 XSS，再单独跑攻击阶段，避免导航覆盖和漏洞攻击互相污染。

### 对报告指标

后续正式对比建议记录同一组字段：

- Run completed: yes/no。
- Failure reason: none / timeout / OOM / target down / auth lost。
- Coverage (JS Frontend): statements/functions/branches，line 只作参考。
- Coverage (Java Backend): instructions/branches/lines/methods/classes。
- #Detected XSS Vuln.: 只统计确认漏洞，不统计 payload 文件数。
- Generated payload count: 单独记录，避免与漏洞数混淆。
- Visited URLs / forms / task steps: 作为探索能力辅助指标。

## 最终记录

```text
Run: zfile-yura_admin_001-admin-formal-20260602T075519Z-861889
Target status: /data/fcrawler_repos/ZFile/.runtime/zfile/yura_admin_001/status.json
Run completed: no
Failure: Node/V8 heap out of memory during aggressive attack

Coverage (JS Frontend):
  Statements: 13,676 / 26,873 = 50.89%
  Functions: 3,327 / 8,304 = 40.07%
  Branches: 7,421 / 23,722 = 31.28%
  LCOV lines: 89 / 89 = 100.00% (minified-bundle artifact; not primary metric)

Coverage (Java Backend):
  Instructions: 10,222 / 76,476 = 13.37%
  Branches: 322 / 10,150 = 3.17%
  Lines: 2,126 / 9,283 = 22.90%
  Methods: 1,217 / 4,069 = 29.91%
  Classes: 218 / 415 = 52.53%

#Detected XSS Vuln.: 0 confirmed
Payload files generated: 148
Visited unique URLs: 28
Recorded form observations: 127
Executed task rows: 81
Task rows with steps > 0: 60
```
