# mall 项目 YuraScanner 测试结果分析报告（2026-05-21）

## 1. 测试对象与数据来源

本报告分析 mall 项目在 2026-05-21 重新部署后，使用 YuraScanner 对 app 端和 admin 端分别执行黑盒爬取与漏洞探测的结果。

### 1.1 测试命令

app 端测试命令：

```bash
NODE_OPTIONS="--max-old-space-size=24576" scripts/run-mall.sh app "$STATUS"
```

admin 端测试命令：

```bash
NODE_OPTIONS="--max-old-space-size=24576" scripts/run-mall.sh admin "$STATUS"
```

### 1.2 YuraScanner 输出目录

app 端：

```text
baselines/yurascanner/output/runs/mall-yura_app_001-app-20260521T050125Z-279920/
```

admin 端：

```text
baselines/yurascanner/output/runs/mall-yura_admin_001-admin-20260521T060108Z-436533/
```

### 1.3 Coverage 运行目录

app 端：

```text
/data/fcrawler_repos/mall/.runtime/mall/yura_app_001/
```

admin 端：

```text
/data/fcrawler_repos/mall/.runtime/mall/yura_admin_001/
```

## 2. 核心结果总览

| 测试端 | Coverage (JS Frontend) | Coverage (Java Backend) | #Detected XSS Vuln. | 生成任务数 | 执行任务数 | 发现 URL 数 | 发现 Form 数 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| app 端 | Statement 66.90% | Line 5.52% / Instruction 4.73% | 0 | 41 | 41 | 16 | 16 |
| admin 端 | Statement 53.69% | Line 7.04% / Instruction 5.88% | 0 | 98 | 98 | 31 | 63 |

说明：

- JS Frontend Coverage 以 statement coverage 作为主指标，因为前端构建产物是打包后的生产 bundle，line coverage 在这种场景下容易被压缩、source map 和 bundle 结构影响，解释价值不如 statement/function/branch coverage 稳定。
- Java Backend Coverage 同时列出 line coverage 和 instruction coverage。line coverage 更直观，instruction coverage 更接近 JaCoCo 对字节码执行情况的细粒度统计。
- #Detected XSS Vuln. 的统计依据是本次 YuraScanner 输出目录中未发现成功 XSS 记录、XSS payload 命中结果或相关漏洞输出文件。因此本次测试结果为 0。该结论表示“本次运行未检测到 XSS”，不等价于“系统不存在 XSS”。

## 3. app 端测试分析

### 3.1 YuraScanner 执行概况

app 端本次运行目录为：

```text
baselines/yurascanner/output/runs/mall-yura_app_001-app-20260521T050125Z-279920/
```

关键统计如下：

| 指标 | 数值 |
| --- | ---: |
| 生成任务数 | 41 |
| 执行任务数 | 41 |
| 总执行步骤数 | 39 |
| 0 步任务数 | 22 |
| 单任务最大步骤数 | 5 |
| 发现 URL 数 | 16 |
| 发现 Form 数 | 16 |
| 最后任务结束时间 | 00:28:11 |
| 检测到 XSS 数 | 0 |

app 端生成的典型任务包括：

- Add a product to the shopping cart
- Edit the quantity of a product in the shopping cart
- Delete a product from the shopping cart
- Add a new delivery address
- Edit a saved delivery address
- Delete a delivery address
- Add a product to your wishlist
- Remove a product from your wishlist

整体看，app 端任务生成方向与移动商城常见功能基本匹配，包括购物车、收货地址、收藏、订单、商品浏览等流程。但执行日志中有 22 个任务为 0 步任务，占 53.66%，说明大量任务在 BrowserGPT 执行阶段没有形成有效点击、填写或提交动作，可能是因为页面可操作元素有限、任务语义与当前页面状态不匹配、uni-app 页面结构不容易被表单/按钮抽取逻辑稳定理解，或模型主动 STOP。

### 3.2 Coverage (JS Frontend)

app 端前端覆盖率如下：

| 指标 | 覆盖数 / 总数 | 覆盖率 |
| --- | ---: | ---: |
| Statements | 5398 / 8069 | 66.90% |
| Functions | 1858 / 2837 | 65.49% |
| Branches | 3959 / 7867 | 50.32% |
| Lines | 39 / 39 | 100.00% |
| 覆盖文件数 | 29 | - |

主要覆盖到的前端 bundle 和页面模块如下：

| 文件 | Statements | Functions | Branches |
| --- | ---: | ---: | ---: |
| `assets/index-CdzIbKrx.js` | 4553 / 6904, 65.95% | 1407 / 2205, 63.81% | 3666 / 7264, 50.47% |
| `assets/pages-index-index.D2uhGk_b.js` | 135 / 167, 80.84% | 91 / 107, 85.05% | 28 / 50, 56.00% |
| `assets/pages-order-order.3ZCwnhw3.js` | 78 / 105, 74.29% | 38 / 50, 76.00% | 37 / 49, 75.51% |
| `assets/pages-user-user.CCdLLUoO.js` | 74 / 89, 83.15% | 48 / 58, 82.76% | 36 / 66, 54.55% |
| `assets/pages-product-list.CUjuqZX8.js` | 67 / 87, 77.01% | 38 / 55, 69.09% | 37 / 70, 52.86% |
| `assets/pages-brand-brandDetail.KA6K_kq3.js` | 52 / 68, 76.47% | 30 / 37, 81.08% | 13 / 29, 44.83% |
| `assets/pages-cart-cart.X83ho4B_.js` | 45 / 134, 33.58% | 19 / 66, 28.79% | 8 / 100, 8.00% |
| `assets/http.Dv9SmzFO.js` | 37 / 46, 80.43% | 13 / 17, 76.47% | 15 / 26, 57.69% |
| `assets/pages-public-login.DEdpj-ik.js` | 36 / 43, 83.72% | 20 / 25, 80.00% | 18 / 20, 90.00% |
| `assets/pages-category-category.H2u2vu27.js` | 33 / 35, 94.29% | 16 / 16, 100.00% | 2 / 4, 50.00% |
| `assets/pages-product-newProductList.D5oL3ogA.js` | 33 / 40, 82.50% | 18 / 22, 81.82% | 11 / 19, 57.89% |
| `assets/pages-brand-list.1uUogiki.js` | 31 / 37, 83.78% | 16 / 19, 84.21% | 12 / 19, 63.16% |

app 前端 statement coverage 达到 66.90%，相对较高，说明 YuraScanner 成功进入并触发了多个主要移动端页面模块，包括首页、分类、商品列表、品牌详情、订单、用户中心、购物车和登录模块。

但购物车模块覆盖较低，`pages-cart-cart` statement coverage 为 33.58%，branch coverage 仅 8.00%。这通常说明页面被访问到了，但关键交互分支没有被充分触发，例如商品勾选、数量修改、删除、结算、空购物车/有商品购物车状态切换等路径没有完整执行。

### 3.3 Coverage (Java Backend)

app 端后端覆盖率如下：

| 指标 | 覆盖数 / 总数 | 覆盖率 |
| --- | ---: | ---: |
| Instructions | 5362 / 113414 | 4.73% |
| Branches | 118 / 2168 | 5.44% |
| Lines | 1652 / 29931 | 5.52% |
| Methods | 851 / 13263 | 6.42% |
| Complexity | 868 / 14347 | 6.05% |

覆盖行数较高的后端包如下：

| 包名 | Line Coverage | Instruction Coverage | Method Coverage |
| --- | ---: | ---: | ---: |
| `com.macro.mall.model` | 899 / 25780, 3.49% | 2395 / 95729, 2.50% | 538 / 12229, 4.40% |
| `com.macro.mall.portal.service.impl` | 177 / 1210, 14.63% | 770 / 5473, 14.07% | 49 / 146, 33.56% |
| `com.macro.mall.portal.config` | 65 / 65, 100.00% | 215 / 215, 100.00% | 22 / 22, 100.00% |
| `com.macro.mall.security.component` | 59 / 81, 72.84% | 232 / 311, 74.60% | 13 / 19, 68.42% |
| `com.macro.mall.portal.controller` | 56 / 196, 28.57% | 224 / 777, 28.83% | 32 / 78, 41.03% |
| `com.macro.mall.common.log` | 54 / 56, 96.43% | 223 / 230, 96.96% | 6 / 7, 85.71% |
| `com.macro.mall.common.api` | 53 / 69, 76.81% | 202 / 273, 73.99% | 23 / 35, 65.71% |
| `com.macro.mall.config` | 41 / 41, 100.00% | 163 / 168, 97.02% | 13 / 14, 92.86% |
| `com.macro.mall.service.impl` | 35 / 1071, 3.27% | 112 / 4711, 2.38% | 35 / 228, 15.35% |
| `com.macro.mall.controller` | 32 / 617, 5.19% | 97 / 2271, 4.27% | 32 / 193, 16.58% |
| `com.macro.mall.security.util` | 28 / 79, 35.44% | 127 / 308, 41.23% | 11 / 18, 61.11% |
| `com.macro.mall.demo.config` | 28 / 34, 82.35% | 110 / 143, 76.92% | 12 / 13, 92.31% |

app 后端覆盖集中在 `portal` 相关包和通用安全、响应、日志组件上，符合 app 端访问用户商城接口的预期。总体 line coverage 只有 5.52%，主要原因是 mall 后端统计分母包含大量后台管理模块、模型类、Mapper 相关类和未被 app 端访问的业务分支。`com.macro.mall.model` 包体量极大，覆盖率低，会显著拉低总覆盖率。

因此 app 端后端覆盖率应重点看 `com.macro.mall.portal.*` 相关包，而不是只看全项目总覆盖率。`portal.controller` line coverage 为 28.57%，`portal.service.impl` line coverage 为 14.63%，说明用户端接口被触发，但深层业务分支仍有较大未覆盖空间。

### 3.4 URL 与 Form 发现情况

app 端共发现 16 个 URL，主要包括：

- `/app/#/`
- `/app/#/pages/cart/cart`
- `/app/#/pages/user/user`
- `/app/#/pages/address/address`
- `/app/#/pages/user/productCollection`
- `/app/#/pages/category/category`
- `/app/#/pages/product/list?fid=2&sid=19`
- `/app/#/pages/product/list?fid=5&sid=51`
- `/app/#/pages/product/list?fid=1&sid=8`
- `/app/#/pages/product/list?fid=1&sid=10`
- `/app/#/pages/address/addressManage?type=add`
- `/app/#/pages/order/order?state=0`
- `/app/#/pages/brand/brandDetail?id=6`
- `/app/#/pages/order/order?state=1`
- `/app/#/pages/set/set`

其中还出现了一个异常 URL：

```text
http://localhost:33174/index/index
```

该 URL 缺少 mall app 的 `/app/#/` 前缀，可能来自 uni-app 页面内路由、相对路径解析或 YuraScanner 的 URL 归一化逻辑。它不一定代表真实可稳定访问入口，建议后续统计时单独标记这类 route normalization anomaly。

Form 发现数量为 16，但基本都是 uni-app 结构下的合成 form，且多次指向 `http://localhost:33174/app/#/`。这说明 YuraScanner 的 form 抽取机制在 uni-app SPA 上可以捕获页面结构，但语义质量有限，不能完全等价于传统 HTML 表单。

### 3.5 #Detected XSS Vuln.

app 端本次检测到的 XSS 漏洞数量为：

```text
0
```

在 app 端 YuraScanner 输出目录中未发现成功 XSS 记录文件或漏洞命中结果。结合任务执行日志看，app 端有较多任务没有实际执行步骤，因此该结果更适合解释为：在本次 app 端爬取深度和表单执行质量下，YuraScanner 未发现 XSS。

## 4. admin 端测试分析

### 4.1 YuraScanner 执行概况

admin 端本次运行目录为：

```text
baselines/yurascanner/output/runs/mall-yura_admin_001-admin-20260521T060108Z-436533/
```

关键统计如下：

| 指标 | 数值 |
| --- | ---: |
| 生成任务数 | 98 |
| 执行任务数 | 98 |
| 总执行步骤数 | 163 |
| 0 步任务数 | 38 |
| 单任务最大步骤数 | 10 |
| 发现 URL 数 | 31 |
| 发现 Form 数 | 63 |
| 最后任务结束时间 | 01:12:25 |
| 检测到 XSS 数 | 0 |

admin 端发现的任务数量和执行步骤数明显高于 app 端，说明后台管理系统提供了更多菜单、按钮、表格、搜索框、表单和弹窗。admin 端登录已经成功，后续日志和 URL 发现结果均显示 YuraScanner 进入了后台主页及多个管理模块。

admin 端典型任务包括围绕首页、商品、订单、营销、权限等模块的添加、编辑、删除类任务。但本次任务生成存在一定语义噪声，详见异常情况小节。

### 4.2 Coverage (JS Frontend)

admin 端前端覆盖率如下：

| 指标 | 覆盖数 / 总数 | 覆盖率 |
| --- | ---: | ---: |
| Statements | 18345 / 34166 | 53.69% |
| Functions | 5388 / 10313 | 52.25% |
| Branches | 11996 / 31549 | 38.02% |
| Lines | 119 / 124 | 95.97% |
| 覆盖文件数 | 104 | - |

主要覆盖到的前端 bundle 和组件模块如下：

| 文件 | Statements | Functions | Branches |
| --- | ---: | ---: | ---: |
| `assets/index-DRp-CSoL.js` | 6933 / 9698, 71.49% | 2067 / 3107, 66.53% | 5286 / 9683, 54.59% |
| `assets/index-DrHk4A-5.js` | 6165 / 14752, 41.79% | 1666 / 3387, 49.19% | 4116 / 13649, 30.16% |
| `assets/table-column-z5JEQvM_.js` | 934 / 1739, 53.71% | 271 / 546, 49.63% | 541 / 1831, 29.55% |
| `assets/date-picker-panel-C2uhkK9u.js` | 591 / 1295, 45.64% | 162 / 457, 35.45% | 262 / 1235, 21.21% |
| `assets/cascader-panel-B7zSFa7u.js` | 316 / 594, 53.20% | 94 / 257, 36.58% | 142 / 579, 24.53% |
| `assets/form-item-Q8lx4V5a.js` | 312 / 691, 45.15% | 91 / 196, 46.43% | 170 / 752, 22.61% |
| `assets/select-DMS1HnLP.js` | 307 / 581, 52.84% | 94 / 228, 41.23% | 177 / 671, 26.38% |
| `assets/panel-time-pick-BqJEMzix.js` | 239 / 691, 34.59% | 70 / 229, 30.57% | 122 / 594, 20.54% |
| `assets/pagination-DNhbn-5e.js` | 168 / 240, 70.00% | 44 / 83, 53.01% | 75 / 218, 34.40% |
| `assets/dayjs.min-CPAvuBub.js` | 161 / 248, 64.92% | 45 / 59, 76.27% | 94 / 207, 45.41% |
| `assets/index-2zr_RhBr.js` | 130 / 226, 57.52% | 55 / 119, 46.22% | 59 / 94, 62.77% |
| `assets/card-BsRglUXh.js` | 129 / 195, 66.15% | 13 / 34, 38.24% | 53 / 167, 31.74% |

admin 前端 statement coverage 为 53.69%，低于 app 端的 66.90%，但 admin 覆盖文件数为 104，远高于 app 端的 29。这说明后台 bundle 更大、组件和页面更多，YuraScanner 触达了更广的前端表面积，但由于后台管理系统包含大量 Element Plus 组件、表格、筛选、弹窗、日期选择、级联选择、分页和复杂表单，分母明显更大，因此整体百分比低于 app 端。

branch coverage 为 38.02%，说明后台大量条件分支尚未触发，尤其是新增/编辑/删除确认、表单校验、分页过滤、日期选择、状态切换、上传、弹窗取消/确认等交互路径仍然存在较大提升空间。

### 4.3 Coverage (Java Backend)

admin 端后端覆盖率如下：

| 指标 | 覆盖数 / 总数 | 覆盖率 |
| --- | ---: | ---: |
| Instructions | 6674 / 113414 | 5.88% |
| Branches | 161 / 2168 | 7.43% |
| Lines | 2108 / 29931 | 7.04% |
| Methods | 1142 / 13263 | 8.61% |
| Complexity | 1165 / 14347 | 8.12% |

覆盖行数较高的后端包如下：

| 包名 | Line Coverage | Instruction Coverage | Method Coverage |
| --- | ---: | ---: | ---: |
| `com.macro.mall.model` | 1291 / 25780, 5.01% | 3409 / 95729, 3.56% | 805 / 12229, 6.58% |
| `com.macro.mall.service.impl` | 227 / 1071, 21.20% | 930 / 4711, 19.74% | 78 / 228, 34.21% |
| `com.macro.mall.controller` | 112 / 617, 18.15% | 489 / 2271, 21.53% | 63 / 193, 32.64% |
| `com.macro.mall.portal.config` | 65 / 65, 100.00% | 210 / 215, 97.67% | 21 / 22, 95.45% |
| `com.macro.mall.security.component` | 61 / 81, 75.31% | 244 / 311, 78.46% | 13 / 19, 68.42% |
| `com.macro.mall.common.log` | 55 / 56, 98.21% | 229 / 230, 99.57% | 6 / 7, 85.71% |
| `com.macro.mall.common.api` | 46 / 69, 66.67% | 172 / 273, 63.00% | 22 / 35, 62.86% |
| `com.macro.mall.config` | 41 / 41, 100.00% | 168 / 168, 100.00% | 14 / 14, 100.00% |
| `com.macro.mall.security.util` | 30 / 79, 37.97% | 133 / 308, 43.18% | 13 / 18, 72.22% |
| `com.macro.mall.demo.config` | 28 / 34, 82.35% | 110 / 143, 76.92% | 12 / 13, 92.31% |
| `com.macro.mall.security.config` | 26 / 26, 100.00% | 130 / 130, 100.00% | 17 / 17, 100.00% |
| `com.macro.mall.common.config` | 18 / 18, 100.00% | 72 / 72, 100.00% | 5 / 5, 100.00% |

admin 端后端 line coverage 为 7.04%，高于 app 端的 5.52%；instruction coverage 为 5.88%，也高于 app 端的 4.73%。这符合预期，因为后台管理端触发了更多管理 API，包括商品、订单、营销、权限等模块。

从包级覆盖看，admin 端显著覆盖了 `com.macro.mall.controller` 和 `com.macro.mall.service.impl`，分别达到 18.15% 和 21.20% line coverage，明显高于 app 端在这两个包上的 5.19% 和 3.27%。这表明后台管理接口是本次 admin run 的主要后端覆盖来源。

总体后端覆盖率仍然不高，主要原因包括：

- JaCoCo 统计分母包含 mall 后端全部类，而一次黑盒爬取只会触达部分业务流程。
- `com.macro.mall.model` 包体量极大，占据 25780 行，且大量 getter/setter、Example、Criteria 或模型相关路径不会被前端页面完整触发。
- 后台新增、编辑、删除类任务虽然数量多，但有一部分没有真正提交有效表单，导致后端写操作接口覆盖有限。
- 部分页面只是通过菜单进入列表页，触发了查询接口，但没有深入到详情、编辑、状态变更、删除确认等分支。

### 4.4 URL 与 Form 发现情况

admin 端共发现 31 个 URL，初始阶段已经覆盖主要后台菜单：

- `/admin/#/home`
- `/admin/#/pms/product`
- `/admin/#/pms/addProduct`
- `/admin/#/pms/productCate`
- `/admin/#/pms/productAttr`
- `/admin/#/pms/brand`
- `/admin/#/oms/order`
- `/admin/#/oms/orderSetting`
- `/admin/#/oms/returnApply`
- `/admin/#/oms/returnReason`
- `/admin/#/sms/flash`
- `/admin/#/sms/coupon`
- `/admin/#/sms/brand`
- `/admin/#/sms/new`
- `/admin/#/sms/hot`
- `/admin/#/sms/subject`
- `/admin/#/sms/advertise`
- `/admin/#/ums/admin`
- `/admin/#/ums/role`
- `/admin/#/ums/menu`
- `/admin/#/ums/resource`
- `/admin/#/`

后续还发现了一些带有异常 query/hash 组合的 URL，例如：

- `/admin/?#/pms/product`
- `/admin/?#/sms/new`
- `/admin/?#/oms/order`
- `/admin/?#/sms/flash`
- `/admin/?#/sms/brand`
- `/admin/?#/sms/subject`
- `/admin/?#/ums/role`
- `/admin/?file=&file=&el-id-390-246=0&el-id-390-248=0#/pms/addBrand`

这些 URL 更像是 SPA hash 路由与表单提交、Element Plus 组件内部字段或浏览器 URL 归一化混合后形成的污染 URL，而不是标准后台入口。它们不一定会造成测试失败，但会影响 URL 去重、任务生成质量和后续 coverage 解释。

admin 端发现 Form 数为 63，明显高于 app 端。Form 主要来自后台搜索表单、添加/编辑表单、弹窗表单、Element Plus 控件和部分隐藏/重复结构。这说明后台页面更适合 YuraScanner 的传统 form/button 抽取逻辑，但也带来了更多重复表单和低语义表单。

### 4.5 #Detected XSS Vuln.

admin 端本次检测到的 XSS 漏洞数量为：

```text
0
```

在 admin 端 YuraScanner 输出目录中未发现成功 XSS 记录文件或漏洞命中结果。本次 admin run 虽然覆盖了更多表单和管理页面，但执行日志显示仍有 38 个任务为 0 步，且部分任务为模型生成噪声，因此“0 个 XSS”应解释为本次运行未检出，而不是完整安全证明。

## 5. 异常情况与质量分析

### 5.1 app 端异常

app 端主要异常包括：

1. 0 步任务比例较高。41 个任务中 22 个没有执行步骤，说明任务生成与页面可执行动作之间存在明显落差。
2. Form 抽取语义较弱。uni-app SPA 不使用传统 HTML form 作为主要交互结构，因此 YuraScanner 记录到的 form 多为合成结构，不能很好反映真实业务表单。
3. 出现缺少 `/app/#/` 前缀的 URL：`http://localhost:33174/index/index`。这可能影响 URL 统计精度。
4. 购物车模块虽然被访问，但 coverage 较低，尤其 branch coverage 只有 8.00%，说明核心交互分支没有充分触发。

### 5.2 admin 端异常

admin 端主要异常包括：

1. 任务生成日志中出现模型说明文字被当作任务的情况，例如 `Here's a straightforward list...`。
2. 任务中出现 Markdown 小标题被当作任务的情况，例如 `**Adding items**`、`**Editing items**`、`**Deleting items**`。
3. 部分任务与 mall 后台业务语义不完全匹配，例如由日期控件、首页标签或通用按钮诱导生成的 calendar/task/reminder 类任务。
4. 出现多条 `/admin/?#/...` 形式的 URL，以及包含 `file=&file=&el-id...` 的污染 URL，说明表单提交或 Element Plus 控件字段对 SPA hash 路由产生了干扰。
5. 98 个任务中 38 个为 0 步任务，占 38.78%。虽然比例低于 app 端，但仍说明不少生成任务没有转化为有效浏览器操作。

### 5.3 登录与预热情况

admin 端本次测试输出中存在 `prewarm-admin-assets.txt`，说明 runner 对后台资源进行了预热。结合 URL 覆盖结果看，admin 端已经成功进入后台主页和各主要菜单，不再是停留在登录页的失败状态。

app 端也成功进入了用户端页面，覆盖到了登录、首页、分类、购物车、用户中心、订单、地址、收藏等模块。

## 6. app 端与 admin 端对比结论

| 对比项 | app 端 | admin 端 | 结论 |
| --- | --- | --- | --- |
| JS 前端 statement coverage | 66.90% | 53.69% | app 百分比更高，但 admin 覆盖文件更多、页面更复杂 |
| JS 前端文件覆盖数 | 29 | 104 | admin 前端表面积明显更大 |
| Java 后端 line coverage | 5.52% | 7.04% | admin 后端覆盖更高 |
| Java 后端 instruction coverage | 4.73% | 5.88% | admin 后端覆盖更高 |
| URL 数 | 16 | 31 | admin 发现路由更多 |
| Form 数 | 16 | 63 | admin 表单抽取更充分 |
| 0 步任务数 | 22 / 41 | 38 / 98 | 两端均存在任务不可执行问题，app 更明显 |
| #Detected XSS Vuln. | 0 | 0 | 两端本次均未检出 XSS |

整体结论：

- app 端更容易取得较高前端覆盖百分比，因为 app bundle 和页面数量更少，主要用户路径更集中。
- admin 端覆盖了更大的页面和组件集合，因此前端覆盖百分比低一些，但实际触达的文件、表单、URL 和后端接口更多。
- admin 端后端覆盖优于 app 端，说明后台管理 API 被有效触发。
- 两端均未检出 XSS 漏洞，但由于不少任务没有有效执行，不能把结果理解为完整安全性证明。

## 7. 后续观察 Coverage 的建议

建议优先查看以下 HTML 报告：

app 端前端 coverage：

```text
/data/fcrawler_repos/mall/.runtime/mall/yura_app_001/frontend_coverage/report-html/index.html
```

app 端后端 coverage：

```text
/data/fcrawler_repos/mall/.runtime/mall/yura_app_001/backend_coverage/report-html/index.html
```

admin 端前端 coverage：

```text
/data/fcrawler_repos/mall/.runtime/mall/yura_admin_001/frontend_coverage/report-html/index.html
```

admin 端后端 coverage：

```text
/data/fcrawler_repos/mall/.runtime/mall/yura_admin_001/backend_coverage/report-html/index.html
```

观察顺序建议：

1. 先看总览页，确认 line、branch、method、instruction 的整体百分比。
2. 再看包级或文件级列表，优先关注 mall 业务代码，而不是第三方组件或生成模型类。
3. app 端重点看 `portal.controller`、`portal.service.impl` 和移动端页面 bundle。
4. admin 端重点看 `controller`、`service.impl`、商品/订单/营销/权限相关页面 bundle。
5. 对 XSS 结果，需要同时结合 task execution log、form log 和是否存在漏洞命中文件判断，不能只看 coverage 百分比。

## 8. 总结

本次 mall 项目 YuraScanner app/admin 双端测试已经成功产生有效 coverage 数据和任务执行日志。app 端前端覆盖率较高，admin 端触达面更广、后端覆盖更高。两端均未检测到 XSS 漏洞。

本次测试的主要不足不在部署或登录，而在 YuraScanner 对 SPA 页面、uni-app 页面和复杂后台组件的任务生成及执行质量上：存在 0 步任务、模型输出格式污染任务、SPA hash/query 污染 URL、表单语义不稳定等问题。后续如果要提高覆盖率，优先方向应是减少无效任务、改善 SPA/Element Plus/uni-app 组件识别，以及让生成任务更贴合 mall 的真实业务动作。
