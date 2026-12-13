# 架构规格与架构图

> 2026-12-13 重写：以 `lib/` 实际实现为准，合并原 `architecture-spec.md` 与 `architecture-diagrams.md`。
> 产品范围见 [`product-architecture-spec.md`](product-architecture-spec.md)，接口边界见 [`api-contract.md`](api-contract.md)。

## 1. 工程结构

```text
lib/
├── app/                 # router.dart（全部路由）、app_shell.dart（底部四 Tab）、启动门控
├── core/
│   ├── calendar/        # 交易日历、MarketClock（取数日期统一规则）
│   ├── config/          # AppConfig、市场首页默认指数、格式化配置
│   ├── data/            # Repository（行情/自选/标的/成分股）与缓存逻辑
│   ├── storage/         # AppDatabase（sqflite 建表/迁移）、Token 安全存储
│   ├── push/            # 实时数据探针（push-probe 工具支撑）
│   ├── di/              # providers.dart：Dio、Client、Repository
│   ├── error/           # sealed AppError / AppException / AppApiError
│   ├── models/          # 手写 fromJson（json_utils.dart 提供安全取数）
│   ├── network/         # HithinkFinanceClient、鉴权/头/重试拦截器、信封解析
│   ├── security/        # Token 安全存储
│   └── utils/           # 数字/日期格式化、A 股代码判断等
├── features/<模块>/     # application（providers） / data / presentation
└── shared/              # tokens（AppPalette/AppSpacing/AppRadius/AppShadow/AppMotion）与通用 widgets
```

依赖方向：`presentation → application → core/data → core/network`；`shared` 不依赖任何 feature。
UI 不直接发 HTTP，application 不拼 SQL；跨模块复用走 `core` 或 `shared`。

## 2. 技术栈（实测版本）

| 类别 | 选型 |
| --- | --- |
| 框架 | Flutter 3.47 / Dart 3.13 |
| 状态 | Riverpod 2.x（多数 `autoDispose`，热点 `keepAliveFor`） |
| 路由 | go_router（ShellRoute 底部导航 + 启动门控 redirect） |
| 网络 | dio 5.x，`HithinkFinanceClient` 统一信封解析 |
| 图表 | fl_chart 1.x（K 线/量柱/折线）；复杂交互用 CustomPainter |
| 存储 | sqflite（本地缓存/自选/设置）+ flutter_secure_storage（API Key） |
| 其他 | intl、logger、connectivity_plus、url_launcher、webview_flutter |

模型全部手写 `fromJson`（无 freezed / json_serializable），字段为空时按缺省值兜底。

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
- 启动门控：未配置 API Key → `/onboarding/`；已配置 → Shell 首页。设置页改 Key 会级联重建 client。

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

## 6. API 集成约定

- 基址 `https://fuyao.aicubes.cn`，Header `X-api-key`；Key 仅存安全存储，不落日志、不进代码。
- 信封统一：`{code, message, data}`；`code != 0` 抛 `ApiException`，按错误码映射 `AppError`（1001 参数、1003 时间范围/参数越界、2004 不支持等）。
- 时间：毫秒时间戳；「用户可选交易日」统一走 `MarketClock.tradeDate()`（09:00 前取上一交易日，非交易日取最近交易日），见 [`api-contract.md`](api-contract.md) §0。
- 限流/重试：Dio 拦截器做退避；批量接口按 URL 长度分块（快照 100、历史批量 50）。

## 7. 本地存储

`AppDatabase`（sqflite）表：`instruments`、`watchlist`、`watchlist_items`、`quote_snapshots`、`klines`、`cache_meta`、`app_settings`、`index_constituents`。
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
- 基线：443 例全绿、行覆盖率 70.5%、`flutter analyze` 0 issue、`dart format` 无变更；详见 [`testing-plan.md`](testing-plan.md)。

## 10. 构建与发布

- 正式版：`scripts/gen_keystore.ps1`（首次）→ `scripts/release_build.ps1`（AAB + 分 ABI APK、R8 混淆、mapping）→ `dist/`。
- 发布检查与回滚：[`release.md`](release.md)；日常运行见 [`project-init-run-build.md`](project-init-run-build.md)。

## 附录 A：架构与链路图

### 图 1 系统上下文

```mermaid
flowchart LR
    U["用户"] --> APP["FinPulse Flutter App"]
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
