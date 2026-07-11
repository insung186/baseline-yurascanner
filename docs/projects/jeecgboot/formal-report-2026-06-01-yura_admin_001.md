# JeecgBoot YuraScanner Formal Run Report - yura_admin_001

## 结论摘要

本报告分析的是未修改 YuraScanner core、直接按现有 `scripts/run-jeecgboot.sh` 执行的原样 baseline 结果。该 run 能完成登录预处理、任务生成、任务执行和 XSS attack 阶段，并最终生成前端与后端 coverage 报告；但 task generation 仍然只发生了一轮，说明此前观察到的 JeecgBoot/Vue SPA 浅爬不充分问题在本次正式 run 中仍然存在。

关键指标如下：

| 指标 | 结果 |
|---|---:|
| Coverage (JS Frontend) - Statements | 38.16% (45403/118972) |
| Coverage (JS Frontend) - Branches | 24.16% (22273/92160) |
| Coverage (JS Frontend) - Functions | 25.72% (10177/39563) |
| Coverage (JS Frontend) - Lines | 91.85% (541/589) |
| Coverage (Java Backend) - Instructions | 11.18% (15059/134638) |
| Coverage (Java Backend) - Branches | 7.04% (868/12324) |
| Coverage (Java Backend) - Lines | 10.89% (3405/31257) |
| Coverage (Java Backend) - Methods | 19.13% (829/4333) |
| Coverage (Java Backend) - Classes | 62.36% (280/449) |
| #Detected XSS Vuln. | 0 |

## 实验输入

执行命令：

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
./scripts/run-jeecgboot.sh admin "/data/fcrawler_repos/JeecgBoot/.runtime/jeecgboot/yura_admin_001/status.json"
```

本次分析使用的主要路径：

```text
YuraScanner output:
/home/lzn/fcrawler/baselines/yurascanner/output/runs/jeecgboot-yura_admin_001-admin-formal-20260601T070315Z-3655800

Target runtime:
/home/lzn/fcrawler/fcrawler_repos/JeecgBoot/.runtime/jeecgboot/yura_admin_001

Frontend coverage:
/home/lzn/fcrawler/fcrawler_repos/JeecgBoot/.runtime/jeecgboot/yura_admin_001/frontend_coverage

Backend coverage:
/home/lzn/fcrawler/fcrawler_repos/JeecgBoot/.runtime/jeecgboot/yura_admin_001/backend_coverage
```

`status.json` 记录的运行环境：

| 字段 | 值 |
|---|---|
| project | jeecgboot |
| run_id | yura_admin_001 |
| compose_project | jeecgboot_yura_admin_001 |
| network | jeecgboot_yura_admin_001_default |
| instrumented frontend | `http://localhost:33653/login` |
| raw frontend | `http://localhost:33652/login` |
| instrumented API | `http://localhost:33653/jeecgboot` |
| raw API | `http://localhost:33652/jeecgboot` |

## YuraScanner 执行概况

本次 wrapper 默认启用 JeecgBoot token prelogin，并在没有提供 `YURA_TASK` 或 `YURA_TASKFILE` 时进入 `--autotask` 模式。根据终端输出，run 最终到达：

```text
[INFO] Attack phase finished! (Total elapsed time: 01:28:53)
[INFO] Run finished! (Total elapsed time: 01:28:53)
```

YuraScanner 产物概况：

| 产物 | 数量/说明 |
|---|---:|
| generated tasks | 39 |
| executed tasks | 39 |
| URL discovery records | 16 |
| unique URL | 16 |
| form discovery records | 18 |
| unique form signatures | 9 |
| screenshots | 96 |
| generated payload files | 29 |
| chat histories | `[tasks]`, `[main]`, `[form]` |
| persisted successful XSS file | 不存在 |

## 任务生成分析

`task_generation_log.csv` 中 39 个任务全部来自同一个生成时间点 `00:00:57`。`chat-histories/[tasks] ... .md` 也只有一个 task-generation prompt。用于生成任务的 label 为：

```text
首页, 0, 1, 2, 3, 主页, 工作台, 官网, AI应用平台, 低代码开发, 数据可视化,
系统管理, 我的租户, 系统监控, 消息中心, 统计报表, 组件示例, 导航示例
```

生成的任务覆盖了这些一级菜单的 Add/Edit/Delete 变体，共 39 个任务。需要注意的是，截图目录中只有：

```text
autotask_1_a.jpg
autotask_1_b.jpg
```

没有 `autotask_2_*`、`autotask_3_*` 等后续浅爬点击截图。因此，本次 run 仍然不是论文描述中理想的“登录后对多个一层入口进行 depth=1 shallow crawl”。这意味着本报告中的覆盖率可以作为 `YuraScanner-original-on-JeecgBoot` 的结果使用，但不应解释为修复 SPA 稳定等待后的 YuraScanner 上限。

## 任务执行分析

任务执行统计：

| 项 | 值 |
|---|---:|
| 总任务数 | 39 |
| 0-step 任务数 | 24 |
| 非 0-step 任务数 | 15 |
| 平均 steps | 1.41 |
| 最大 steps | 6 |

steps 分布：

| steps | 任务数 |
|---:|---:|
| 0 | 24 |
| 1 | 1 |
| 2 | 3 |
| 3 | 2 |
| 4 | 5 |
| 5 | 2 |
| 6 | 2 |

非 0-step 任务如下：

| taskId | steps | duration | task |
|---:|---:|---:|---|
| 4 | 5 | 00:02:06 | Edit a workspace |
| 6 | 3 | 00:02:01 | Add an official website page |
| 8 | 1 | 00:00:25 | Delete an official website page |
| 12 | 2 | 00:01:01 | Add a low-code project |
| 14 | 6 | 00:01:33 | Delete a low-code project |
| 15 | 2 | 00:00:52 | Add a data visualization chart |
| 16 | 3 | 00:01:00 | Edit a data visualization chart |
| 18 | 4 | 00:01:56 | Add a system user |
| 21 | 4 | 00:01:47 | Add a tenant |
| 22 | 4 | 00:01:11 | Edit a tenant |
| 24 | 6 | 00:03:27 | Add a system monitor alert |
| 29 | 4 | 00:01:17 | Delete a message |
| 31 | 5 | 00:01:31 | Edit a statistical report |
| 35 | 2 | 00:00:46 | Delete a component example |
| 37 | 4 | 00:01:19 | Edit a navigation example |

24 个任务为 0 step，说明模型在这些任务上直接输出 `STOP`，未进行有效 UI 操作。结合 task generation 的单轮浅爬现象，这说明该原样 run 的覆盖主要来自少数成功进入菜单或表单的任务，以及后续 attack 阶段对已发现表单的重复访问。

## URL 与 Form 发现

发现的 unique URL 共 16 个：

```text
http://localhost:33653/ai
http://localhost:33653/app/version
http://localhost:33653/dashboard/analysis
http://localhost:33653/dashboard/workbench
http://localhost:33653/feat/breadcrumb/flat
http://localhost:33653/feat/breadcrumb/flatDetail
http://localhost:33653/jmreport/view/961455b47c0b86dc961e90b5893bff05
http://localhost:33653/monitor/mynews
http://localhost:33653/monitor/quartz
http://localhost:33653/monitor/server
http://localhost:33653/my/MyTenantDetail
http://localhost:33653/online/cgform
http://localhost:33653/online/cgreport/1256627801873821698
http://localhost:33653/statisticst
http://localhost:33653/system/homeConfig
http://localhost:33653/system/user
```

Form discovery 共有 18 条记录，按页面分布如下：

| containingUrl | form records |
|---|---:|
| `http://localhost:33653/my/MyTenantDetail` | 6 |
| `http://localhost:33653/online/cgform` | 4 |
| `http://localhost:33653/monitor/mynews` | 3 |
| `http://localhost:33653/system/user` | 3 |
| `http://localhost:33653/monitor/quartz` | 1 |
| `http://localhost:33653/system/homeConfig` | 1 |

这些 form records 中有重复采集，按 `containingUrl + xpath + elemNames` 去重后约 9 个 unique form signatures。

## Coverage (JS Frontend)

前端 coverage 来源：

```text
/home/lzn/fcrawler/fcrawler_repos/JeecgBoot/.runtime/jeecgboot/yura_admin_001/frontend_coverage/report-html/index.html
/home/lzn/fcrawler/fcrawler_repos/JeecgBoot/.runtime/jeecgboot/yura_admin_001/frontend_coverage/coverage-final.json
```

Istanbul HTML 报告生成时间：

```text
2026-06-01T08:31:18.212Z
```

前端总体覆盖率：

| metric | covered / total | coverage |
|---|---:|---:|
| Statements | 45403 / 118972 | 38.16% |
| Branches | 22273 / 92160 | 24.16% |
| Functions | 10177 / 39563 | 25.72% |
| Lines | 541 / 589 | 91.85% |

解释：

- JS bundle 被打包/压缩后，line coverage 会显著偏高；本次 `Lines=91.85%` 不应单独作为前端覆盖的主要判断依据。
- Statements、Branches、Functions 更能反映该 run 对前端逻辑路径的实际触达情况。
- `coverage-final.json` 中包含 345 个前端 coverage entries，说明前端 instrumentation 和 coverage 汇总是有效产出的。
- 从 Top covered statements 看，主要覆盖集中在核心大 bundle 和基础组件，例如 `index-CDs_X4_9.js`、`Editor-TV6E5NEA.js`、`echarts-Pdp6cOOS.js`、`vue-vendor-DxVewKMc.js`、`BasicTable`、`BasicForm` 等。

## Coverage (Java Backend)

后端 coverage 来源：

```text
/home/lzn/fcrawler/fcrawler_repos/JeecgBoot/.runtime/jeecgboot/yura_admin_001/backend_coverage/report.xml
/home/lzn/fcrawler/fcrawler_repos/JeecgBoot/.runtime/jeecgboot/yura_admin_001/backend_coverage/report.csv
/home/lzn/fcrawler/fcrawler_repos/JeecgBoot/.runtime/jeecgboot/yura_admin_001/backend_coverage/report-html/index.html
```

JaCoCo session：

```text
session id: jeecg-system
start: 1780297234271
dump: 1780302923513
```

后端总体覆盖率：

| metric | covered / total | coverage |
|---|---:|---:|
| Instructions | 15059 / 134638 | 11.18% |
| Branches | 868 / 12324 | 7.04% |
| Lines | 3405 / 31257 | 10.89% |
| Complexity | 1017 / 10570 | 9.62% |
| Methods | 829 / 4333 | 19.13% |
| Classes | 280 / 449 | 62.36% |

覆盖贡献较高的包主要包括：

| package | instruction coverage | line coverage | 说明 |
|---|---:|---:|---|
| `org.jeecg.modules.system.controller` | 1948/22643, 8.60% | 430/5290, 8.13% | 用户、系统管理等路径触达较多 |
| `org.jeecg.modules.system.service.impl` | 1783/36033, 4.95% | 418/7894, 5.30% | 系统服务层覆盖体量最大，但比例低 |
| `org.jeecg.common.util` | 1417/10035, 14.12% | 304/2437, 12.47% | 通用工具被多个接口间接触达 |
| `org.jeecg.common.aspect` | 1091/1731, 63.03% | 226/355, 63.66% | 日志/字典/权限等切面被频繁触发 |
| `org.jeecg.config.shiro` | 865/1215, 71.19% | 193/262, 73.66% | 认证鉴权链路被请求触达 |
| `org.jeecg.config` | 746/996, 74.90% | 167/223, 74.89% | 基础配置类覆盖较高 |

按覆盖比例看，若限定 instruction total >= 100，覆盖率较高的包包括：

| package | instruction coverage |
|---|---:|
| `org.jeecg.config.firewall.interceptor.enums` | 96.01% |
| `org.jeecg.config.flyway` | 89.52% |
| `org.jeecg.config.shiro.ignore` | 86.91% |
| `org.jeecg.config.init` | 80.70% |
| `org.jeecg.modules.system.security` | 78.51% |
| `org.jeecg.common.util.encryption` | 76.68% |
| `org.jeecg.config` | 74.90% |
| `org.jeecg.config.shiro` | 71.19% |

总体判断：后端 class coverage 达到 62.36%，说明启动、鉴权、公共配置、切面和部分控制器/服务类被广泛加载或触发；但 instruction/branch/line coverage 仍较低，说明 YuraScanner 实际深入执行的业务逻辑路径有限。

## #Detected XSS Vuln.

本次 YuraScanner 检出的 XSS 数量为：

```text
#Detected XSS Vuln. = 0
```

依据：

- `output/runs/jeecgboot-yura_admin_001-admin-formal-20260601T070315Z-3655800/` 下没有 `successful xss` 文件。
- `attack-module.js` 只有在 `inspectAttack()` 发现 `jaekpot-attribute` 或 `xss_array` 触发后，才会写入 `successful xss` 并输出 `Found vulnerability:`。
- 本次持久化产物中没有 `Found vulnerability` 记录。
- payload-files 下的 29 个文件只是 aggressive mode 为 file input 创建的 payload 文件，不代表漏洞检出。

因此，本次 run 中的多条 `Injected payload ...` 只能说明 payload 被尝试注入，不能算作漏洞发现。

## 异常输出分析

### 1. XPath 等待超时

典型输出：

```text
[!] An error occurred while waiting for the element:
TimeoutError: Waiting for selector `.//*[@id="23dc6fde8b5b88e11cba572446faeff8"]` failed: Waiting failed: 2000ms exceeded
```

原因分析：

- YuraScanner 保存 form 时使用 `xpath` 和 trace；attack 阶段会重新打开 `containingUrl`，或从 start URL replay trace 后再通过 XPath 找回 form。
- JeecgBoot 是 Vue SPA，DOM 中存在动态生成 id；页面重新加载、弹窗重建或列表刷新后，之前记录的 XPath/id 可能不再存在。
- `page-wrapper.js` 中 `getElementsByXPath()` 只等待 2000ms，SPA 页面或弹窗在 2 秒内没有稳定渲染时就会输出该超时。

影响：

- 这类超时不一定导致整个 run 失败，但会降低 attack 阶段复现已发现 form 的可靠性。
- 对包含动态 modal/form 的页面，可能造成 form attack 被跳过或只能部分执行。

### 2. file input 无法直接设置 value

典型输出：

```text
DOMException: InvalidStateError: Failed to set the 'value' property on 'HTMLInputElement':
This input element accepts a filename, which may only be programmatically set to the empty string.
```

原因分析：

- 浏览器安全模型禁止脚本给 `<input type="file">` 直接设置非空 `value`。
- YuraScanner safe/aggressive injection 会尝试给多类表单元素赋 payload；在遇到 file input 时，直接设置 value 会触发该异常。
- 代码中 aggressive mode 随后会使用 `uploadFile()` 创建并上传 payload 文件，因此 payload-files 下出现 29 个 `<img src=x onerror=xss(...)>` 文件。

影响：

- 这是 attack module 对 file input 的兼容性问题，属于预期的浏览器限制。
- 它会产生噪声日志，并可能导致某些 payload 尝试失败，但不等价于漏洞或 fatal error。

### 3. `TargetCloseError` 和恢复重试

典型输出：

```text
[!] TargetCloseError: Protocol error (Runtime.callFunctionOn): Session closed.
Most likely the page has been closed. Attempt recovery...
```

原因分析：

- 表单提交、路由跳转、页面重建、弹窗关闭或浏览器 target 被关闭时，Puppeteer 当前 CDP session 会失效。
- YuraScanner 在 `retryOnDestroyedContext()` 中最多尝试恢复 5 次，因此日志里会反复出现 `Attempt recovery...`。

影响：

- run 最终完成，说明这些错误未使进程崩溃。
- 但这会拉长 attack 阶段，并降低某些 form attack 的确定性。

### 4. `Login module is disabled`

典型输出：

```text
[INFO] Login module is disabled
```

原因分析：

- JeecgBoot wrapper 默认启用 token prelogin，通过 raw `/sys/mLogin` 和前端 `tokenLogin` 预先准备浏览器 profile。
- 在 `PRELOGIN=1` 时，wrapper 不再向 YuraScanner 传 `--username/--password`，所以 YuraScanner 内置 login module 被判定为 inactive。
- 因此 attack 阶段每次调用 `loginIfPossible()` 都会打印该信息。

影响：

- 该输出本身不是登录失败证据。
- 本次 crawl 阶段能进入 `system/user`、`online/cgform`、`my/MyTenantDetail`、`monitor/quartz` 等认证后页面，说明 prelogin 事实上生效。
- 但如果 attack 阶段遇到会话失效或页面被重建到登录态，YuraScanner 内置 login module 无法重新登录，只能依赖 profile 中已有 token。

### 5. `ERR_NETWORK_CHANGED`

典型输出：

```text
[!] Got error when going to http://localhost:33653/monitor/mynews Error: net::ERR_NETWORK_CHANGED
[!] Recreated page
```

原因分析：

- 这是 Chrome/Puppeteer 在访问 localhost instrumented URL 时观察到的网络状态变化。
- 可能与本地 Docker 网络、JS proxy instrumenter、Chrome target 重建、页面频繁跳转或浏览器连接状态变化有关。

影响：

- YuraScanner 能 recreate page 并继续，最终 attack phase 完成。
- 但该问题会进一步增加 attack 阶段的不稳定性，尤其影响 `monitor/mynews` 这类反复被攻击的 form 页面。

## 结果解释与实验建议

本次结果适合作为“未修复原样 YuraScanner 在 JeecgBoot 上的 formal run”记录。它反映了当前 wrapper + 当前 YuraScanner 实现对 JeecgBoot 的真实表现，包括：

- 能通过 token prelogin 进入后台；
- 能生成任务并执行完整 crawl/attack；
- 能产出前端和后端 coverage；
- 对 JeecgBoot 这种现代 Vue SPA 的 autotask depth=1 探索仍不充分；
- attack 阶段对动态 XPath、file input、SPA 页面重建较敏感；
- 未检出 XSS。

若后续用于和 FCrawler 做主实验对比，建议在结果表中把该 run 标记为：

```text
YuraScanner-original / JeecgBoot / admin / yura_admin_001
```

如果后续再做修复版，应另起 run id，并明确标记为 `YuraScanner-spa-stabilized` 或类似名称，避免与本次原样结果混淆。
