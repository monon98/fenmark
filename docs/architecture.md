# 架构规格与架构图

> 2026-12-19 更新：新增 Android 应用内更新（`core/update`、原生安装通道与启动/设置入口）。
> 2026-12-14 更新：补齐数据域与资产类型、K 线 2.0、基金模块、本地全量索引与 CI 双 job。
> 2026-12-13 重写：以 `lib/` 实际实现为准，合并原 `architecture-spec.md` 与 `architecture-diagrams.md`。
> 产品范围见 [`product-architecture-spec.md`](product-architecture-spec.md)，接口边界见 [`api-contract.md`](api-contract.md)。

## 1. 工程结构

```text
lib/
├── app/                 # router.dart（全部路由 + 启动门控 redirect）、app_shell.dart（四 Tab Shell）、navigation_keys.dart（根 Navigator key）
├── core/
│   ├── calendar/        # 交易日历、MarketClock（取数日期统一规则）
│   ├── config/          # AppConfig（版本/DB/端点开关）、市场默认指数、格式化配置
│   ├── data/            # Repository：行情/自选/标的/成分股/本地全量索引
│   ├── storage/         # AppDatabase（sqflite，schema v5）、Token 安全存储
│   ├── push/            # 实时数据探针（push-probe 工具支撑）
│   ├── di/              # providers.dart：Dio、Client、Repository、主题/展示设置
│   ├── error/           # sealed AppError / AppException / AppApiError
│   ├── models/          # 手写 fromJson（json_utils.dart 安全取数），标的分 10 个 wire 类型
│   ├── network/         # HithinkFinanceClient、鉴权/头/重试拦截器、信封解析
│   ├── security/        # Token 安全存储
│   ├── update/          # 应用内更新：运行时版本、清单校验、Dio 下载/校验、原生安装通道
│   └── utils/           # 数字/日期格式化、A 股/指数代码判断
├── features/<模块>/     # application（providers）/ data / presentation
│   ├── market/          # 市场 Hub、指数/板块、全部特色数据族、对比、K 线工具页
│   ├── stock_detail/    # 个股详情（行情/资讯/基本面）+ 全屏 K 线 + 最近日 K
│   ├── fund/            # 基金详情 5 Tab、经理、经理对比、回测、基金日线、募集
│   ├── watchlist/       # 自选（分组、行情分桶、删除撤销）
│   ├── news/            # 快讯 / 热门深度专题（公告在个股维度）
│   ├── search/          # 搜索（本地索引优先 + 远端兜底）
│   ├── settings/        # 设置（Key、外观、刷新、节流、索引、数据管理、软件更新）
│   └── onboarding/      # 首次配置引导
├── shared/              # tokens（Palette/Spacing/Radius/Shadow/Motion）与通用 widgets
└── scripts/ tool/ integration_test/   # 发布脚本、一次性工具、真机集成测试
```

依赖方向：`presentation → application → core/data → core/network`；`shared` 不依赖任何 feature。
UI 不直接发 HTTP，application 不拼 SQL；跨模块复用走 `core` 或 `shared`。

## 2. 技术栈（实测版本）

| 类别 | 选型 |
| --- | --- |
| 框架 | Flutter 3.47 / Dart 3.13 |
| 状态 | Riverpod 2.x（多数 `autoDispose`，热点 `keepAliveFor`） |
| 路由 | go_router 14.x（ShellRoute 四 Tab + 启动门控 redirect，旧路由 redirect 兼容） |
| 网络 | dio 5.x，`HithinkFinanceClient` 统一信封解析 |
| 图表 | fl_chart 1.x（K 线/量柱/折线）+ CustomPainter（手势、tooltip、区间统计） |
| 存储 | sqflite 2.4（schema v5：缓存/自选/设置/索引）+ flutter_secure_storage（API Key） |
| 其他 | intl、logger、connectivity_plus、url_launcher、webview_flutter；CI 用 GitHub Actions |

模型全部手写 `fromJson`（无 freezed / json_serializable），字段为空时按缺省值兜底。

**数据域与资产类型（勿混为一谈）**：行情快照只有三个域——A 股、指数、基金；标的检索/代码表按 10 个叶子类型返回（`a-share`、`a-share-index`、`fund-otc/etf/lof/reits`、`forex`、`futures`、`futures-commodity-index`、`options`）。客户端把类型分桶到快照域：指数→指数快照，基金→基金快照，其余→A 股快照；期货/期权只有 intraday/daily，外汇/债券无行情接口（资金/行情降级展示）。详见 [`api-contract.md`](api-contract.md) §3.4 与 [`unsupported-features.md`](unsupported-features.md) U-21。

## 3. 分层与职责

| 层 | 位置 | 职责 | 禁止 |
| --- | --- | --- | --- |
| 表现层 | `features/*/presentation` | 页面、组件、交互、空/错/加载态 | 直接调 HTTP、拼 SQL |
| 应用层 | `features/*/application` | Riverpod provider、页面状态编排、刷新与失效 | 持有 UI 上下文 |
| 数据层 | `core/data` + `features/*/data` | Repository、缓存优先级（内存 → SQLite → 远端）、CSV/DB 导出 | 弹 UI、跳路由 |
| 网络层 | `core/network` | 端点常量、鉴权注入、信封解析、错误码映射、重试 | 业务格式化 |
| 共享层 | `shared/` | 设计 Token、通用组件（卡片/筛选胶囊/弹层/顶部提示） | 依赖 feature |

## 4. 依赖注入与启动门控

- `providers.dart`：`apiTokenController`（安全存储）→ `dioProvider`（挂鉴权/默认头/重试）→ `hithinkClientProvider`。
- Repository 依赖 client 与 `AppDatabase`，页面 provider 通过 `ref.watch` 拿数据。
- 刷新：页面下拉调用 `ref.invalidate`；跨页面共享状态用 `StateProvider`（如 `specialTradeDateProvider`、`marketIndexSelectionProvider`）。
- 启动门控：未配置 API Key → `/onboarding`；已配置 → Shell 首页。设置页改 Key 会级联重建 client，旧路由用 redirect 保持兼容（`/limit-pool`、`/sentiment` → `/limit-up` 等）。
- 展示与外观：`ThemeModeProvider` / `AppAccent` 持久化在 `app_settings`；市场页「展示设置」与「指数总览」可编辑项同样落库。
- 国际化：`lib/l10n` 维护 zh / en 两套 ARB，`AppLanguageController` 持久化 `app_settings.app_language`（`system` / `zh` / `en`）；`FenmarkApp` 监听系统语言变化并驱动 `L10n` 与 `MaterialApp.locale`，默认跟随系统、系统非 en 回退 zh；无 context 的模型标签用 `L10n.current`。
- 本地全量索引：`localIndexController` 后台分批拉 `/api/meta/tickers/list` 写入 `instruments`（v5 带 `source_asset_type`），搜索优先走本地索引。
- 应用内更新：`appUpdateController` 管理检查/下载/校验/安装状态；`autoCheck` 受 `app_update_check`（默认开）与 24 小时冷却约束，`AppUpdateStartup` 在首帧后 3 秒检查；清单只接受 `monon98/fenmark` 的 GitHub Release 地址，安装前由 `MainActivity` 的 `com.monon98.fenmark/updater` 通道复核包名/版本/签名/SHA-256；设置页「软件更新」与启动弹窗共用同一状态（`AppUpdatePanel` / `showAppUpdateDialog`）。运行时版本与 Android 安装包版本经同一通道读取，避免与 `AppConfig.appVersion`（User-Agent/回退）漂移。

## 5. 数据流（以 K 线为例）

```mermaid
flowchart LR
    A["KlineChart / _KlineChartSection"] --> B["klineBarsProvider"]
    B --> C["Repository<br/>内存缓存 → SQLite → 远端"]
    C --> D["HithinkFinanceClient<br/>/prices/historical|historical-batch"]
    D --> E["信封解析 code==0"]
    E --> F["Kline 模型（手写 fromJson）"]
    F --> C
    C --> B
    B --> A
```

派生计算（均线/MACD/区间统计/复权价等）在应用层完成并登记 [`derived-data.md`](derived-data.md)。

K 线 2.0 的交互层：列表页 `KlineChart` 默认日 K（只做快速浏览）；全屏页 `/stock/:thscode/kline` 承载周期/区间/复权/副图/MA 设置与区间统计，进入横屏、退出先恢复竖屏；MA/MACD 参数持久化后列表页与全屏共享。

## 6. API 集成约定

- 基址 `https://fuyao.aicubes.cn`，Header `X-api-key`；Key 仅存安全存储，不落日志、不进代码。
- 信封统一：`{code, message, data}`；`code != 0` 抛 `ApiException`，按错误码映射 `AppError`（1001 参数、1003 时间范围/参数越界、2004 不支持等）。
- 时间：毫秒时间戳；「用户可选交易日」统一走 `MarketClock.tradeDate()`（09:00 前取上一交易日，非交易日取最近交易日），见 [`api-contract.md`](api-contract.md) §0。
- 限流/重试：Dio 拦截器对网络错误、5xx 与 `rate_limited` 退避重试；`daily_limited`（HTTP 429 + `code=4001`）停止自动重试且错误页不显示重试；批量接口按 URL 长度分块（快照 100、历史批量 50）。
- 资产类型：检索/代码表按 10 个叶子 `asset_type` 返回，无「大类」字段；客户端 `AssetType.fromWire` 映射 10 值，`Instrument.typeLabel` 负责展示细分标签。
- 已知返回码语义：`3004` 基金行情/日线不可用（场外基金，U-21）、`1002` A 股端点无该标的、`5003` 区间统计不稳定（U-13，按单日/≤30 天查询）。

## 7. 本地存储

`AppDatabase`（sqflite，`AppConfig.dbVersion = 5`）表：`instruments`（全量代码索引，含 `source_asset_type`）、`watchlist`（分组，含 category）、`watchlist_items`（组内代码与排序）、`quote_snapshots`、`klines`、`cache_meta`、`app_settings`（主题/展示/刷新策略/语言）、`index_constituents`（指数成分缓存）。
TTL 与失效策略见 [`data-model-and-storage.md`](data-model-and-storage.md) §3。

```mermaid
flowchart TD
    A["UI Provider"] --> B["Repository"]
    B --> C{"内存缓存未过期?"}
    C -- "是" --> D["返回数据"]
    C -- "否" --> E{"SQLite 缓存未过期?"}
    E -- "是" --> F["回填内存"]
    F --> D
    E -- "否" --> G["Client 请求上游"]
    G --> H["写入 SQLite + 内存"]
    H --> D
```

## 8. 错误处理

- 网络/解析错误统一转 `AppError`（sealed：`AppNetworkError`、`AppApiError`、`AppParseError`、`AppUnknownError`）。
- 页面三态统一用 `LoadingView` / `EmptyView` / `ErrorView`；可重试错误带「重试」按钮。
- 静默失败只用于非关键增强（如侧栏预览、可选指标），且必须有降级展示。

## 9. 测试与质量

- 分层：模型/工具/解析（单测）→ provider/Repository（单测，sqflite_common_ffi）→ 页面（widget）→ 导出落点（`integration_test/`，真机）。
- 基线：**717 例全绿**、行覆盖率 **77.6%**（17050/21970，不含生成的 `lib/l10n/generated`；含生成 72.4%，18513/25557）、`flutter analyze` 0 issue、`dart format` 无变更；`integration_test/` 覆盖 app 冒烟与系统保存框导出（真机）。
- CI：GitHub Actions 两个 job——`quality`（format/analyze/全量测试 + 核心层覆盖率门槛 60%）、`build-android`（release APK artifact，不依赖 API Key）；详见 [`testing-plan.md`](testing-plan.md)。

## 10. 构建与发布

- 正式版：`scripts/gen_keystore.ps1`（首次）→ `scripts/release_build.ps1`（AAB + 分 ABI APK、R8 混淆、mapping）→ `dist/`。
- 自动发布：`vX.Y.Z` 标签触发 `.github/workflows/release.yml`，收集 AAB/分 ABI APK 后由 `tool/gen_update_manifest.dart` 读取 CHANGELOG 对应章节生成 `latest.json`，与产物一起上传并发布；`scripts/release_build.ps1` 目前不生成更新清单（本地发布如需应用内更新需手动运行生成器并同目录托管）。
- CI 产物：`fenmark-release-apk`（release APK，用仓库 secret 签名；无 secret 时回退 debug 签名仅用于构建烟测）。
- 发布检查与回滚：[`release.md`](release.md)；日常运行见 [`project-init-run-build.md`](project-init-run-build.md)。

## 附录 A：架构与链路图

### 图 1 系统上下文

```mermaid
flowchart LR
    U["用户"] --> APP["Fenmark Flutter App"]
    APP -->|"HTTPS + X-api-key"| API["同花顺 fuyao.aicubes.cn"]
    APP --> DB[("SQLite 缓存")]
    APP --> SS[("SecureStorage<br/>API Key")]
```

### 图 2 请求与缓存路径

见 §5 数据流与 §7 缓存读写流程。

### 图 3 Riverpod 依赖（简化）

```mermaid
flowchart TD
    T["apiTokenController"] --> DIO["dioProvider"]
    DIO --> C["hithinkClientProvider"]
    C --> R1["行情/自选 Repository"]
    C --> R2["K 线 Repository"]
    R1 --> P1["market / watchlist providers"]
    R2 --> P2["kline / 对比 providers"]
```

### 图 4 页面导航

见 [`routing-and-state-management.md`](routing-and-state-management.md) §6。

### 图 5 Token 设置流程

```mermaid
sequenceDiagram
    participant U as 用户
    participant S as 设置页/Onboarding
    participant SS as SecureStorage
    participant D as dioProvider
    participant API as 同花顺接口
    U->>S: 输入 API Key
    S->>S: 校验格式
    S->>SS: 保存 Key（脱敏展示）
    SS-->>S: 成功
    S->>D: 重建 client
    D->>API: GET /api/meta/tickers/search（测试连接）
    API-->>D: 结果
    D-->>S: 成功/失败提示
```

### 图 6 构建流水线

见 [`release.md`](release.md) §8。

### 图 7 数据域与资产类型映射

```mermaid
flowchart LR
    T["标的检索 10 个 leaf asset_type"] --> A["a-share"]
    T --> I["a-share-index"]
    T --> F["fund-otc / fund-etf / fund-lof / fund-reits"]
    T --> O["futures / futures-commodity-index / options / forex"]
    A --> S1["A 股快照 /api/a-share/prices/snapshot"]
    I --> S2["指数快照 /api/a-share-index/prices/snapshot"]
    F --> S3["基金快照 /api/fund/market/snapshot"]
    O --> X["无快照：期货期权 intraday/daily；外汇无接口；bond 仅持仓字段"]
```
