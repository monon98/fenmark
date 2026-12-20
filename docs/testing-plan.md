# 测试计划与边界（Android-First）

> 定义测试分层、覆盖范围、边界与验收口径。可自动化的用例都在 `test/`（默认 `flutter test` 跑），
> 只在真机/模拟器验证的部分在 `integration_test/`。当前规模、命令与 CI 门禁见 §16–§17；
> 未完成事项统一登记在 [`todo.md`](todo.md)。

---

## 1. 分层与现状

### 1.1 分层

- **单元 + Widget（主体）**：`test/` 139 个测试文件、717 例，覆盖模型解析、client 信封与错误码、repository / 缓存、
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
- 个股详情（K 线、多指标公式与逐项参数、配置 v2 迁移、全屏、横屏双副图保底高度 / 侧栏宽度收敛 / 键盘避让、最近日 K、财务、公告、特殊区块）
- 基金详情、基金经理、基金资讯、基金日线、基金回测与回测选择器
- 市场特色数据：涨跌停专题、龙虎榜/机构/营业部、热榜、新股与募资、集合竞价与竞价机会、异动监控/解读、QDII 额度、批量对比、指数概览与成分

### 3.2 组件

- `AppButton` / `AppDialog` / `AppSheet` / `OptionField` / `AppFilterChip` / `AppSearchField`
- `LoadingView` / `EmptyView` / `ErrorView` / `TopToast` / 骨架屏
- `KlineChart`（多均线 / 成交量 / MACD / 区间统计/tooltip 文本 `klineTooltipText`）、`PannableKlineChart`（主图指标、1–2 个副图窗格与图例点按值、矮屏副图最小绘图区、缩放 / 平移 / 视窗回调 / 点按 tooltip）、全屏页（左侧主图 / 副图 / 复权配置、管理弹层、逐项参数校验、即时保存与失败回滚、键盘弹起时图表不变形且输入可达）、周线概览
- 基金区段标题、链接行、图表 tooltip（对比图 `compareTooltipData` 与点按选中）
- 设置页（区块顺序、窄屏不溢出、主题色弹窗、关于折叠、缓存数据库占用、索引进度条）

### 3.3 状态覆盖

- Loading、Success、Empty、Error、Offline

### 3.4 交互

- 搜索输入与筛选、排序、分页 / 无限滚动、下拉刷新
- 日期与区间选择、长按拖动排序、删除确认弹窗
- K 线拖动 / 缩放 / 双击进入全屏、tooltip、周期与复权切换、指标参数保存、全屏左侧竖向配置栏（主图 MA / EMA / BOLL 单选、选中时只保留一行同名入口、MA 整套周期编辑与全部绘制、最多两个副图指标、P0/P1 全量指标、指标名称与释义展示、非法参数行内报错、保存失败回滚、历史不足预热提示、紧凑侧栏与标题、矮屏双副图保底高度、指标弹层与长按参数弹窗的键盘避让）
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
- 系统保存框导出（`export_saver_test` / `share_sheet_test` / `capture_share_test`）、长截图在真机的内存与清晰度（超长正文分块拼接，单边上限 12000px）、错误 Key 的 401 引导、离线降级

> 状态：未执行；完成后更新本节与 `docs/release.md` 的验收清单（todo §3）。

---

## 6. 性能测试

### 6.1 指标

- 首屏 < 2s
- 列表滚动 60fps
- K 线交互 60fps
- 内存 < 200MB

### 6.2 采样环境

- 使用 Android 真机（iOS 同理），开启开发者选项与 USB 调试；`flutter devices` / `adb devices` 确认设备已授权。
- 必须使用 `flutter run --profile`（profile mode），不要用 debug 结果作为基线；release 可用于对比总冷启动，但 DevTools 性能采样以 profile 为准。
- 固定变量：同一设备、刷新率（60/120Hz）、屏幕亮度、网络类型、真实 Key / 缓存与数据状态、系统版本；采样前关闭省电模式、避免边充电边测和温度过高降频。
- 以下命令在仓库根目录执行；Windows 本机 `flutter` 垫片不可用时，按 `AGENTS.md` §3 用 SDK 直跑。

```bash
flutter devices
flutter run --profile -d <android-device-id>
```

终端会打印 DevTools 地址（形如 `http://127.0.0.1:9100?uri=...`），在浏览器打开后进入 **Performance** 页面。

### 6.3 帧率采样（DevTools Performance）

1. 打开 DevTools → **Performance**，确认已连接当前 profile 应用。
2. 点击 **Start recording**，在真机上按固定脚本操作 **10–20 秒**：
   - 市场首页 / 自选列表 / 资讯热门连续上下滑动；
   - 个股详情 K 线横拖、缩放；
   - 基金详情收益表横向滚动、净值切换；
   - 资讯热门翻页，或快讯切换栏目。
3. 点击 **Stop**，记录 `UI` / `Raster` 线程帧时间线：平均 FPS、最差帧、超过帧预算的帧数与占比。60Hz 设备的帧预算约 16.7ms，120Hz 约 8.3ms；超过预算的帧为待优化帧。
4. 点击慢帧查看 build / layout / paint 事件；只有定位掉帧原因时才开启 `Track widget builds`、`Track layouts`、`Track paints`，基线采样保持关闭，避免额外开销。
5. 每个场景重复 3–5 次取中位数；同时记录操作步骤和异常帧截图/导出的 trace。

### 6.4 启动采样

启动阶段发生在 DevTools 连接之前，无法由 DevTools 的 Performance 页面从进程启动开始录制；启动基线使用 Flutter 的启动 trace，并在 trace 文件中查看分阶段耗时。

**A. 引擎启动到首帧（profile）**

```bash
flutter run --profile -d <android-device-id> --trace-startup
```

命令采集完成后自动退出，终端打印 `Time to first frame`，并生成：

- `build/start_up_info.json`：启动耗时指标；
- `build/start_up_timeline.json`：启动时间线（可用 Perfetto / Chrome tracing 打开）。

`build/start_up_info.json` 关注字段：

| 字段 | 含义 |
| --- | --- |
| `timeToFrameworkInitMicros` | 引擎启动到 Flutter framework 初始化 |
| `timeToFirstFrameMicros` | 引擎启动到第一帧构建完成 |
| `timeToFirstFrameRasterizedMicros` | 引擎启动到第一帧实际光栅化（首帧基线优先看此项） |
| `timeAfterFrameworkInitMicros` | framework 初始化完成到第一帧构建 |

该指标从**引擎启动**开始，不含 Android 创建进程；每次采样前执行 `adb shell am force-stop com.monon98.fenmark.fenmark`，连续采 5 次，丢弃首次安装/构建影响后取中位数。需要启动阶段 CPU 剖析时可临时加 `--cache-startup-profile`，基线对比保持默认参数。

**B. 用户感知冷启动总耗时**

```bash
adb shell am force-stop com.monon98.fenmark.fenmark
adb shell am start -W -n com.monon98.fenmark.fenmark/.MainActivity
```

记录 `TotalTime`（冷启动总耗时）与 `WaitTime`；重复 5 次取中位数。不要把 A 组的引擎启动指标与 B 组的系统启动指标混为同一口径。热启动对比时不执行 `force-stop`，并在记录中明确标注“冷启动 / 热启动”和 profile/release。

### 6.5 内存采样（可选补充）

DevTools → **Memory**：打开 `Profile memory`，在目标页面滚动并截图/取快照；记录启动后稳态 RSS/PSS 与滚动峰值，对照 §6.1 的内存目标。排查泄漏时连续采样并观察是否持续增长。

### 6.6 基线记录模板与判定

采样结果至少记录以下字段，避免数字脱离环境：

| 字段 | 示例 |
| --- | --- |
| 日期 / 版本 / commit | 2026-12-19 / 0.1.0 / `auto` |
| 设备 / Android / 刷新率 | Pixel 8 / Android 15 / 120Hz |
| 模式 / 数据状态 | profile / 真实 Key + 已缓存行情 |
| 场景与步骤 | 自选列表连续滚动 15s；K 线横拖 15s |
| 启动 | 5 次 `timeToFirstFrameRasterizedMicros`、5 次 `am start -W` `TotalTime`，取中位数 |
| 帧率 | 平均 FPS、最差帧 ms、超预算帧占比（按场景分开） |
| 内存 | 稳态 / 峰值 MB |

判定口径：§6.1 目标用于验收，§11.3 在真机采样并回填前保持“未验收”；同一设备、同一模式、同一操作脚本下，启动或帧耗时较上次劣化超过 10% 时记录为性能回归并排查。当前状态：**采样方案已记录，尚未生成基线数据**（todo §4「性能基线」，待 Android 真机执行）。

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
4. `flutter test --coverage`（当前 717 例）
5. 覆盖率门槛：解析 `coverage/lcov.info` 的 `DA` 行，**≥ 60%**（当前 77.6%，17050/21970，不含生成的 `lib/l10n/generated`；含生成 72.4%，18513/25557）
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
- 717 例全绿、CI quality 与 build-android 绿

### 11.3 性能与真机（未验收）

- 首屏 / 帧率 / 内存：采样步骤与记录模板见 §6.2–§6.6，待 Android 真机采样并回填基线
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

1. 覆盖率目标：**75%**（当前 77.6%，17050/21970，不含生成的 `lib/l10n/generated`；CI 门槛 60%）。
2. 是否引入 Golden：**暂缓**。
3. 是否真机云测：**暂不做**，采用手动设备矩阵（§5）。

---

## 16. 当前基线（2026-12-20）

| 项 | 值 |
| --- | --- |
| 单测 / Widget | 717 例全绿（`test/` 139 个测试文件，按域拆分；含英文布局、按钮卡片、K 线选项、全屏左侧竖向配置栏（窄屏/矮屏/英文 1.3× / 双副图保底高度 / 侧栏宽度 / 键盘避让回归）与多指标管理、十六项指标公式与注册表、配置 v2 迁移与回退、单 MA 入口与整套周期编辑 / 指标释义、管理弹层行内校验 / 即时保存 / 回滚 / 预热提示、图例点按值与 P0/P1 全量指标回归、筛选胶囊选中态对比度、热榜窗口按钮同行、系统保存框导出与整页长截图分块绘制、分享弹层对齐与行情摘要字段、真实快照截图、应用内更新、限流秒/日限额与换 Key 重置回归） |
| 行覆盖率 | 77.6%（17050/21970 行，不含生成的 `lib/l10n/generated`；含生成 72.4%，18513/25557，CI 门槛 60%） |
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
    C --> D["flutter test --coverage（717 例）"]
    D --> E{"全绿 & 覆盖率 ≥ 60%?"}
    E -- "否" --> A
    E -- "是" --> F["本地真机：integration_test 两个用例"]
    F --> G["推送 master → CI quality + build-android → APK artifact"]
    G --> H["发布前：真机矩阵 + release.md 清单"]
```
