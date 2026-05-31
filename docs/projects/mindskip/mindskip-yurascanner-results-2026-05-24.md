# MindSkip YuraScanner 覆盖率测试结果分析（2026-05-24）

本文分析两次 YuraScanner 在 MindSkip 上的测试结果：

- admin 端 YuraScanner 输出：`baselines/yurascanner/output/runs/mindskip-yura_admin_001-admin-20260524T100318Z-1202824/`
- student 端 YuraScanner 输出：`baselines/yurascanner/output/runs/mindskip-yura_student_001-student-20260520T110724Z-3076148/`
- admin 端 coverage：`fcrawler_repos/MindSkip/.runtime/mindskip/yura_admin_001/`
- student 端 coverage：`fcrawler_repos/MindSkip/.runtime/mindskip/yura_student_001/`

admin 端运行命令：

```bash
YURA_API_TIMEOUT_MS=180000 YURA_SCREENSHOT=0 NODE_OPTIONS="--max-old-space-size=49152" scripts/run-mindskip.sh admin "$STATUS"
```

student 端运行命令：

```bash
scripts/run-mindskip.sh student "$STATUS"
```

## 核心结果

| 角色 | Coverage (JS Frontend) | Coverage (Java Backend) | #Detected XSS Vuln. |
| --- | ---: | ---: | ---: |
| student | statements 36.74%（8810/23979） | line 22.40%（809/3611） | 0 |
| admin | statements 33.14%（16879/50926） | line 38.77%（1400/3611） | 0 |

说明：

- JS Frontend 使用 Istanbul `coverage-final.json` 统计。表中主指标采用 statement coverage，因为 MindSkip 前端是打包后的 bundle，line coverage 容易被少数超长压缩行抬高。
- Java Backend 使用 JaCoCo `report.xml` 统计。表中主指标采用 line coverage。
- XSS 数量按 YuraScanner 的 `[successful xss] <timestamp>` 输出文件统计；两个输出目录中都没有该文件，因此记为 0。

## Coverage 明细

### student 端

Frontend coverage 文件存在且完整：

- `frontend_coverage/raw/latest.json`
- `frontend_coverage/coverage-final.json`
- `frontend_coverage/time-coverage.jsonl`
- `frontend_coverage/lcov.info`
- `frontend_coverage/report-html/`

JS Frontend 覆盖率：

| 指标 | Covered / Total | Coverage |
| --- | ---: | ---: |
| lines | 11 / 11 | 100.00% |
| statements | 8810 / 23979 | 36.74% |
| functions | 2009 / 7704 | 26.07% |
| branches | 3885 / 22850 | 17.00% |

Java Backend 覆盖率：

| 指标 | Covered / Total | Coverage |
| --- | ---: | ---: |
| instructions | 2585 / 12937 | 19.98% |
| branches | 32 / 294 | 10.88% |
| lines | 809 / 3611 | 22.40% |
| complexity | 326 / 1672 | 19.50% |
| methods | 322 / 1522 | 21.16% |
| classes | 91 / 169 | 53.85% |

student 端前端 source cache 共 15 个源文件，`raw/latest.json` 约 18 MB，`coverage-final.json` 约 16 MB。`time-coverage.jsonl` 有 3 条记录。

### admin 端

Frontend coverage 文件这次也完整生成：

- `frontend_coverage/raw/latest.json`
- `frontend_coverage/coverage-final.json`
- `frontend_coverage/time-coverage.jsonl`
- `frontend_coverage/lcov.info`
- `frontend_coverage/report-html/`

JS Frontend 覆盖率：

| 指标 | Covered / Total | Coverage |
| --- | ---: | ---: |
| lines | 34 / 40 | 85.00% |
| statements | 16879 / 50926 | 33.14% |
| functions | 4247 / 14490 | 29.30% |
| branches | 8985 / 47234 | 19.02% |

Java Backend 覆盖率：

| 指标 | Covered / Total | Coverage |
| --- | ---: | ---: |
| instructions | 4405 / 12937 | 34.05% |
| branches | 55 / 294 | 18.71% |
| lines | 1400 / 3611 | 38.77% |
| complexity | 675 / 1672 | 40.37% |
| methods | 667 / 1522 | 43.82% |
| classes | 113 / 169 | 66.86% |

admin 端前端 source cache 共 37 个源文件，`raw/latest.json` 约 36 MB，`coverage-final.json` 约 33 MB。`time-coverage.jsonl` 有 28 条记录。相较 student 端，admin 端 bundle、页面和表单都更多，因此 coverage payload 明显更大；这次 `coverage-final.json` 和 `lcov.info` 都已正常生成，说明前面针对 `JSProxyInstrumenter` 请求体大小和上传间隔的部署调整生效。

## YuraScanner 输出分析

### student 端任务与页面发现

YuraScanner student 端输出：

- 任务生成日志：14 行数据，其中 13 条是真正的动作任务。
- 任务执行日志：14 条任务全部进入执行记录。
- 总执行步数：34。
- 平均每任务步数：2.43。
- 0 步任务：7 条。
- 达到 15 步上限的任务：0 条。
- URL 发现：9 条。
- Form 发现：0 条。
- 截图文件：62 个。

student 端生成的第一条任务是模型说明句：

```text
Here are simple, action-oriented tasks based on the website’s button labels:
```

它被当成 taskId 0 执行。这属于 YuraScanner autotask 阶段对 LLM 输出格式依赖较强导致的“任务污染”，不是 MindSkip 部署问题。后续真正动作任务主要围绕试卷、考试记录、错题本、每日任务和综合任务包。

student 端 `[forms]` 文件为空是合理现象：学生端主要是列表、答题和记录页面，YuraScanner 当前页面抽象没有收集到传统 HTML form。覆盖率仍然产生，说明页面访问和前端代码执行是有效的。

### admin 端任务与页面发现

YuraScanner admin 端输出：

- 任务生成日志：54 行数据，其中 50 条是真正的动作任务。
- 任务执行日志：54 条任务全部进入执行记录。
- 总执行步数：81。
- 平均每任务步数：1.50。
- 0 步任务：9 条。
- 达到 15 步上限的任务：0 条。
- URL 发现：28 条。
- Form 发现：18 条。
- 截图文件：0 个，这是 `YURA_SCREENSHOT=0` 的预期结果。

admin 端有 4 条模型说明句被写入任务列表，例如：

```text
Here are the tasks based on the given button labels:
Here’s a simple task list based on the provided button labels:
```

这些同样属于 autotask 输出格式问题。它们通常执行 0 或 1 步，对 coverage 的贡献很小，但会占用任务序号和少量 API 调用时间。

admin 端发现的 URL 覆盖了主要后台模块：

- dashboard
- student/admin 用户列表与编辑页
- 试卷/题目列表与题目编辑页
- 任务列表与任务编辑页
- 学科列表与编辑页
- 答卷列表
- 消息列表与发送页
- 用户日志列表
- 个人信息页

admin 端发现 18 个 form，主要来自用户管理、答卷、管理员编辑、题目编辑和学科编辑页面。这解释了为什么 admin 后端覆盖率明显高于 student：后台管理端触发了更多 `/api/admin/**` 列表、编辑、查询和管理接口。

## XSS 检测结果

两个输出目录都只有空的 `payload-files/` 目录，没有 `[successful xss] <timestamp>` 文件：

- student：0 个成功 XSS
- admin：0 个成功 XSS

根据 YuraScanner 的 `attack-module.js` 逻辑，只有在检测到反射并确认 `xss_array` 或 `jaekpot-attribute` 命中时，才会写入 `[successful xss]` 文件。因此本次统计为 0。

这不等价于证明 MindSkip 不存在 XSS，只能说明在本次 YuraScanner 发现的 URL/form、payload 模板和执行路径下，没有被 YuraScanner 判定为成功的 XSS。

## 异常与注意点

### 1. admin 前端 coverage 已恢复正常

之前 admin 端曾出现 Java coverage 和 YuraScanner 输出正常，但 `frontend_coverage/coverage-final.json`、`lcov.info`、`time-coverage.jsonl` 缺失的问题。这次 admin 端已经有：

- `coverage-final.json` 约 33 MB
- `raw/latest.json` 约 36 MB
- `lcov.info` 约 1.4 MB
- `time-coverage.jsonl` 28 条

说明本次前端 coverage 上传和报告生成链路是通的。admin payload 大约是 student 的两倍，仍然需要保留较大的 `FCRAWLER_JS_COVERAGE_MAX_BODY_BYTES`。

### 2. `YURA_SCREENSHOT=0` 对 admin 端是有效规避

admin 输出目录没有 `screenshots/`，这是本次命令的预期行为。结合任务执行日志看，没有任何任务达到 15 步上限，也没有出现之前那种因为 Puppeteer screenshot `TargetCloseError` 导致 `CLICK`/`STOP` 反复失败的模式。

关闭 screenshot 只影响 YuraScanner 的调试截图，不影响页面表示、LLM 决策、点击、表单收集、attack phase 或 coverage 插桩，因此适合作为 admin 正式覆盖率测试的稳定运行参数。

### 3. LLM autotask 输出仍有格式污染

student 和 admin 都出现了模型说明句被作为任务执行的问题。这是 YuraScanner 原始 autotask 机制和 LLM 输出格式之间的适配问题。为了保持 baseline 公平性，不建议在正式评估中手工提供 taskfile；但可以在报告中单独记录这类污染任务数量：

- student：1 / 14
- admin：4 / 54

如果以后要减少这种噪声，优先考虑 provider prompt/response 约束或后处理开关，并明确记录为 baseline 适配改动。

### 4. student 和 admin 结果不应直接相加

student 和 admin 是两次独立 MindSkip run，前端也是两个独立 SPA。当前表中的覆盖率应按角色分别报告。若后续需要“MindSkip overall coverage”，应设计明确的合并口径，例如合并 JaCoCo exec 或合并 Istanbul coverage-final，再重新计算总覆盖率，而不是把两个百分比相加或简单平均。

## 结论

本次结果可以作为 YuraScanner 在 MindSkip 上的有效 baseline 记录。student 端覆盖了学生首页、试卷/答题相关页面和记录类页面，JS statement coverage 为 36.74%，Java line coverage 为 22.40%。admin 端覆盖了后台主要管理模块，JS statement coverage 为 33.14%，Java line coverage 为 38.77%。两端均未检测到成功 XSS。

admin 端本次最重要的变化是：使用 `YURA_SCREENSHOT=0` 后没有再看到截图路径导致的循环失效，并且前端 coverage 文件完整生成。后续正式 admin 端测试建议继续使用：

```bash
YURA_API_TIMEOUT_MS=180000 YURA_SCREENSHOT=0 NODE_OPTIONS="--max-old-space-size=49152" scripts/run-mindskip.sh admin "$STATUS"
```

