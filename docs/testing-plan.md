# 测试计划与边界（Android-First）

> 定义测试分层、覆盖范围、边界与验收口径。可自动化的用例都在 `test/`（默认 `flutter test` 跑），
> 只在真机/模拟器验证的部分在 `integration_test/`。当前规模、命令与 CI 门禁见 §16–§17；
> 未完成事项统一登记在 [`todo.md`](todo.md)。

---

## 1. 分层与现状

### 1.1 分层

- **单元 + Widget（主体）**：`test/` 135 个文件、660 例，覆盖模型解析、client 信封与错误码、repository / 缓存、
  格式化与安全存储，以及页面/组件的状态与交互；单元与 Widget 同文件混排，按域拆分文件，不再区分百分比。
- **集成测试（真机/模拟器）**：`integration_test/` 2 个文件，验证沙箱里跑不了的真实插件通道
  （系统保存框导出、启动与安全存储 / sqflite），不进入默认 `flutter test` 套件。
- **平台 Smoke（手动）**：见 §5，设备矩阵尚未验收。
- **契约冒烟（手动）**：`tool/api_contract_check.dart`，真实 Key 直连上游，不入 CI（见 §13）。

### 1.2 测试目标

- 核心路径无崩溃
- 数据正确性可验证
- UI 状态完整
- 离线降级可用
- 性能达标

---

## 2. 单元测试（Unit）

### 2.1 数据解析

- 行情 / 指数 / 基金（含 `.OF` 净值与历史净值）
- 资讯（列表、正文、讨论、快讯标签）与公告
- 财报三表、财务指标、估值
- 集合竞价（快照 / 短期基准 / 竞价机会）
- 异动（监控、解读列表、异动资讯）
- 龙虎榜（列表、机构榜、营业部、个股机构、个股策略）
- 热榜与个股排名走势
- 涨跌停（涨停池、跌停池、炸板池、连板天梯、涨停统计）
- 新股与募资（A 股、港股、基金募集、QDII 额度）
- 交易日历、基金回测（指标 / 条件 / 交易明细）
- 指数板块与成分

**边界**

- null 字段保留、零值/负数、空数组、非法字符串
- 百分数原值（`0.35` 表示 0.35%）与单位换算字段
- 数组 / 对象混用（`buy_conditions` 单条对象 vs 多条数组）

### 2.2 Provider / Controller

- 路由与页面级：search、market、special_data、fund、fund_extra、news feed、watchlist、settings
- `autoDispose` 生命周期、keepAlive 窗口、刷新失效、分页游标与去重
- 日期规则：`MarketClock.tradeDate()`（09:00 切日）、`dragonTigerDate()`、共享可选日期

### 2.3 Repository 与存储

- `InstrumentRepository`（本地索引、搜索排序）、`QuoteRepository`（快照与缓存分桶）
- `WatchlistRepository`（分组、跨分组读取、排序与删除）
- `ConstituentsRepository`（成分缓存）、`AppDatabase`（建表/迁移/upsert）、`TokenStore`（安全存储）

### 2.4 缓存

- 缓存键生成、TTL 过期、离线读取、失效后回源

---

## 3. Widget 测试（Widget）

### 3.1 页面

- 首页、搜索、行情、资讯、自选、我的/设置（外观、数据、服务、关于）、引导页
- 个股详情（K 线、指标参数、全屏、最近日 K、财务、公告、特殊区块）
- 基金详情、基金经理、基金资讯、基金日线、基金回测与回测选择器
- 市场特色数据：涨跌停专题、龙虎榜/机构/营业部、热榜、新股与募资、集合竞价与竞价机会、异动监控/解读、QDII 额度、批量对比、指数概览与成分

### 3.2 组件

- `AppButton` / `AppDialog` / `AppSheet` / `OptionField` / `AppFilterChip` / `AppSearchField`
- `LoadingView` / `EmptyView` / `ErrorView` / `TopToast` / 骨架屏
- `KlineChart`（均线 / MACD / 区间统计/tooltip 文本 `klineTooltipText`）、`PannableKlineChart`（缩放 / 平移 / 视窗回调 / 点按 tooltip）、全屏页、周线概览
- 基金区段标题、链接行、图表 tooltip（对比图 `compareTooltipData` 与点按选中）
- 设置页（区块顺序、窄屏不溢出、主题色行内色点、关于折叠、缓存数据库占用、索引进度条）

### 3.3 状态覆盖

- Loading、Success、Empty、Error、Offline

### 3.4 交互

- 搜索输入与筛选、排序、分页 / 无限滚动、下拉刷新
- 日期与区间选择、长按拖动排序、删除确认弹窗
- K 线拖动 / 缩放 / 双击进入全屏、tooltip、周期与复权切换、指标参数保存
- 主题模式 / 主题色 / 应用语言切换（跟随系统 / 简体中文 / English）、导出（自选 CSV、整库 SQLite）

---

## 4. 集成测试（Integration，真机/模拟器）

### 4.1 系统保存框导出（`integration_test/export_saver_test.dart`）

1. 设置 → 数据管理 → 导出（自选 CSV / 整库 SQLite）
2. 弹出系统保存框；Android 走 `ACTION_CREATE_DOCUMENT`，iOS 走系统导出，Windows/macOS 走原生另存为
3. 取消保存框静默返回；选目录/文件名后 SnackBar 展示「你选择的位置」
4. 按选择的位置读回断言文件存在且内容正确（Android 文档 URI 需人工确认）

### 4.2 启动冒烟（`integration_test/app_smoke_test.dart`）

1. 注入 `ProviderScope` 启动 `FenmarkApp`
2. 首帧可渲染；无 Token 时落到引导页而不是崩溃
3. secure_storage / sqflite 在真实平台通道可用

> 搜索 → 详情 → K 线、自选管理等端到端流程由 Widget 测试覆盖，不重复做真机集成。
> 运行：`flutter test integration_test/<file>.dart -d <DEVICE_ID>`（需先连真机/模拟器）。

---

## 5. 平台 Smoke（Android，待验收）

### 5.1 设备矩阵（计划）

- Pixel 8 (API 34)
- Samsung Galaxy S23 (API 33)
- 中端机 (API 31)

### 5.2 场景

- 冷启动 < 2s、列表滚动 60fps、K 线交互 60fps
- 深色模式、系统大字体、窄屏（320dp）
- 系统保存框导出（`export_saver_test` / `share_sheet_test`）、错误 Key 的 401 引导、离线降级

> 状态：未执行；完成后更新本节与 `docs/release.md` 的验收清单（todo §3）。

---

## 6. 性能测试

### 6.1 指标

- 首屏 < 2s
- 列表滚动 60fps
- K 线交互 60fps
- 内存 < 200MB

### 6.2 方法

- Flutter DevTools（Performance / Memory）
- Profile mode + 真机采样

> 状态：未采样基线（todo §4「性能基线」）。

---

## 7. 安全测试

### 7.1 Key 管理

- Key 只存安全存储，不写日志、不进 Git
- CI 不注入真实 Key；`build-android` 用 debug 签名验证可构建，正式签名见 `release.md`
- 401/2003 直达「检查 API Key」，不静默失败；日志脱敏由 `test/core/security/redact_test.dart` 守护

### 7.2 数据隐私

- 本地数据可清除（整库、缓存）
- 导出文件落在用户可见目录，由用户控制

---

## 8. 测试数据与 Mock

- 无全局 `fixtures/` 目录；多数用例内联构造输入，避免夹具漂移。
- `test/fixtures/api/` 保留 3 个信封样例（快照成功 / 缺参 / 限流），供信封与错误映射用例。
- `HithinkFinanceClient` 由测试内子类 stub（覆写请求方法）模拟；数据库用内存 sqflite。
- 时间一律用固定 epoch 或 UTC+8 取日；UTC runner 上曾因本地时区漏过（见 `debug-records.md`）。

---

## 9. CI 门禁（GitHub Actions）

- 触发：`push` → `master`、`pull_request`、`workflow_dispatch`
- **quality**（Analyze · Format · Test）：
  1. `flutter pub get`
  2. `dart format --output=none --set-exit-if-changed lib test`
  3. `flutter analyze`（0 issue，失败以 annotation 标注）
  4. `flutter test --coverage`（当前 660 例）
  5. 覆盖率门槛：解析 `coverage/lcov.info` 的 `DA` 行，**≥ 60%**（当前 75.8%，不含生成的 `lib/l10n/generated`；含生成 70.6%）
- **build-android**（needs quality）：Flutter 3.47.6 + JDK 17 → `flutter build apk --release`
  （CI 无 upload keystore，走 debug 签名，只验证可构建）→ 上传 artifact `fenmark-release-apk`
- 无 Nightly / 定时性能任务（未实现）。

---

## 10. 测试边界（不测什么）

- 不测上游 API 可用性 / SLA（只测契约与错误码映射；真实 Key 冒烟手动跑）
- 不测 Flutter 框架本身
- 不测 UI 像素级（未引入 Golden）
- 不测尚未实现的能力（系统分享面板）；应用内更新的真实网络下载、未知来源权限页与系统安装器/覆盖安装需真机手工验收（清单解析、Dio 流式下载与校验、原生桥接有单测/mock，启动弹窗与设置页流程有 Widget 回归）
- 不测第三方网页正文解析（WebView 兜底）

---

## 11. 验收标准

### 11.1 功能（已达成，Widget + 单测覆盖）

- 搜索 → 详情 → K 线可用
- 自选股增删改查、跨分组读取
- 离线读取缓存、系统保存框导出

### 11.2 质量（已达成）

- `flutter analyze` 0 issue、`dart format` 无变更
- 660 例全绿、CI quality 与 build-android 绿

### 11.3 性能与真机（未验收）

- 首屏 / 帧率 / 内存：待 DevTools 采样
- Android 设备矩阵：待执行（todo §3）

---

## 12. 回归策略

- PR：全量 `quality`（格式 + 分析 + 单测/Widget + 覆盖率门槛）
- 发布前：真机跑 `integration_test/` 两个用例 + §5 矩阵 + `release.md` 发布清单
- 无每日定时任务；不依赖人工以外的自动真机回归

---

## 13. 测试工具

- flutter_test
- mocktail
- integration_test
- golden_toolkit（可选，暂未引入）
- `tool/api_contract_check.dart`：真实 Key 契约冒烟（读 `HITHINK_API_KEY`，直连上游），需网络与有效 Key，手动按需运行；CI 只跑离线单测/覆盖率门禁，不接入该脚本。
- `tool/screenshots/capture_screenshot_data_test.dart` + `tool/screenshots/app_screenshot_test.dart`：两阶段 Widget 截图工具（不参与默认 `flutter test`）。阶段 1 读取本机 `tmp/hithink_key.txt` 抓取真实接口响应到 `tmp/screenshots/snapshot.json`（两者均被忽略）；阶段 2 回放快照离线生成市场、自选、快讯、热榜、搜索、个股、基金与设置页截图（不请求网络、不需要 API Key），输出 `build/screenshots/<page>-zh-{dark,light}.png`；`tool/screenshots/export_to_docs.ps1` 将图片同步到 `docs/screenshots/`。截图测试只是金样/视觉辅助，不断言固定文案。

---

## 14. 后续扩展

- Golden tests（暂缓，先稳定布局结构）
- 性能基线与回归检测（todo §4）
- A/B 测试、用户可用性测试（暂不做）

---

## 15. 已决议问题（原「开放问题」）

1. 覆盖率目标：**75%**（当前 75.8%，不含生成的 `lib/l10n/generated`；CI 门槛 60%）。
2. 是否引入 Golden：**暂缓**。
3. 是否真机云测：**暂不做**，采用手动设备矩阵（§5）。

---

## 16. 当前基线（2026-12-19）

| 项 | 值 |
| --- | --- |
| 单测 / Widget | 660 例全绿（`test/` 135 个文件，按域拆分；含英文布局、按钮卡片、K 线选项、快讯筛选、系统保存框导出、真实快照截图与应用内更新回归） |
| 行覆盖率 | 75.8%（15510/20458 行，不含生成的 `lib/l10n/generated`；含生成 70.6%，16891/23923，CI 门槛 60%） |
| 静态检查 | `flutter analyze` 0 issue；`dart format --set-exit-if-changed lib test` 通过 |
| 集成测试 | `integration_test/app_smoke_test.dart`、`integration_test/export_saver_test.dart`（真机手动） |
| 对比度 | `test/shared/palette_contrast_test.dart`（主文本 7:1 / 次级 4.5:1）与 `test/shared/tokens/palette_contrast_test.dart`（语义色 ≥4.5:1、图形色 ≥3:1） |
| CI | `quality` + `build-android` 绿；artifact `fenmark-release-apk` |

---

## 17. 测试执行流程（Mermaid）

```mermaid
flowchart LR
    A["改动代码"] --> B["dart format --set-exit-if-changed lib test"]
    B --> C["flutter analyze（0 issue）"]
     C --> D["flutter test --coverage（660 例）"]
    D --> E{"全绿 & 覆盖率 ≥ 60%?"}
    E -- "否" --> A
    E -- "是" --> F["本地真机：integration_test 两个用例"]
    F --> G["推送 master → CI quality + build-android → APK artifact"]
    G --> H["发布前：真机矩阵 + release.md 清单"]
```
