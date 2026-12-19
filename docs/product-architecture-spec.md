> 产品范围/信息架构的基线与决策记录；原 `financial-app-design.md` 已并入本文与 `architecture.md`（2026-12-13）。
> 状态说明（2026-12-19）：本文是 2026-12-03 的初始规划，保留作产品范围与决策记录；当前功能状态、测试基线、页面实现与已知限制以 [`README.md`](README.md)、[`architecture.md`](architecture.md)、[`ui-design-spec.md`](ui-design-spec.md) 为准。

# Android-First 跨端金融数据应用：产品功能与架构详细规划

> 目标：在不急于编码的前提下，把产品功能、信息架构、交互流程、数据契约、Flutter 架构、Android 优先策略、测试与发布规划一次性收敛到可执行规格。
>
> 数据源：hithink-finance（同花顺金融数据 REST API）。
> UI 约束：遵循 `flutter-ui-style` Token 与布局语义。
> 工程方法：遵循 `dev-god` 的证据驱动、最小完整实现、可验证验收。

## 0. 已确认决策（2026-12-03）

| 项 | 决策 |
| --- | --- |
| MVP 核心闭环 | A 股行情 + K 线 + 自选股 |
| Android 最低版本 | Android 12 (API 31) |
| 离线能力 | 只读缓存最近数据 |
| 导出格式 | CSV + SQLite |
| UI 风格 | Material 3 + 自定义 Token |
| 状态管理 | Riverpod 2.x |
| K 线图表 | fl_chart |

> 2026-12-19 核对：实际工程沿用 Flutter 默认 `minSdk 24`（Android 7.0），与上表 2026-12-03 的初始目标 Android 12 (API 31) 不一致；最低版本以工程配置为准。

## 0.1 文档使用方式

- 本文件是 **产品与架构规格（Spec）**，不是代码。
- 每个功能点都应映射到：用户价值、API 能力、数据模型、UI 组件、验收标准。
- Android 为第一交付平台；其他平台通过 Flutter 抽象层逐步启用。
- 所有 API Key、凭据、用户数据处理必须遵守安全章节。

---

## 1. 产品愿景与边界

### 1.1 愿景
打造一个 **跨端、离线友好、数据可追溯** 的金融数据终端，让用户在手机上完成：
- 快速查行情与 K 线
- 阅读财报与估值
- 管理自选股与组合
- 跟踪基金与衍生品
- 阅读资讯与公告
- 导出数据用于本地分析

### 1.2 非目标（V1 不做）
- 真实交易下单
- 投资顾问/收益承诺
- 社交与跟单
- 复杂策略自动交易
- 全市场实时推送（受限于 API 与电量）

### 1.3 核心原则
1. **数据可追溯**：每条数据展示来源、时间、口径。
2. **离线可用**：缓存优先，网络失败可读最近数据。
3. **Android 优先**：先保证 Android 体验与性能。
4. **最小完整**：每个版本交付可独立使用的闭环。
5. **可扩展**：模块化，后续可加回测、告警、多账户。

---

## 2. 用户画像与 Jobs-to-be-Done

### 2.1 用户画像

#### P1：短线/盯盘用户
- 目标：快速看自选股、涨停池、异动、龙虎榜
- 痛点：信息分散、刷新慢、通知不及时
- 关键指标：首屏 < 2s，自选股刷新 < 1s

#### P2：中长线/基本面用户
- 目标：财报、估值、行业对比
- 痛点：数据口径混乱、历史难追踪
- 关键指标：财报加载 < 3s，支持 5 年历史

#### P3：基金投资者
- 目标：净值、持仓、经理、QDII 额度
- 痛点：基金信息分散、持仓更新滞后
- 关键指标：基金详情 < 2s，持仓更新可查报告期

#### P4：衍生品/量化用户
- 目标：期货/期权合约、持仓、仓单、基差、导出
- 痛点：数据不全、批量下载复杂
- 关键指标：批量导出成功率 > 99%

#### P5：学生/研究者
- 目标：数据探索、可视化、导出
- 痛点：缺乏统一入口
- 关键指标：离线数据可复现

### 2.2 JTBD
- “当我打开 App，我希望 3 秒内看到自选股今日涨跌与异动。”
- “当我研究一只股票，我希望在同一页面看到 K 线、财报、估值与相关新闻。”
- “当我跟踪基金，我希望看到最新净值、持仓与经理变更。”
- “当我做研究，我希望批量下载并导出数据。”

---

## 3. Android-First 策略

### 3.1 Android 优先范围
- MVP 与 V1 主要验证 Android
- 其他平台编译通过但不保证同等体验

### 3.2 Android 特有能力
- 推送通知（Firebase/本地）
- 后台同步（WorkManager）
- 本地文件存储与分享
- 深色模式与动态颜色
- 小组件（后续）
- 生物识别解锁（后续）

### 3.3 Android 性能目标
- 冷启动 < 2s（中端机）
- 列表滚动 60fps
- K 线交互 60fps
- 内存 < 200MB（常规使用）

### 3.4 权限策略
- 仅在需要时请求权限
- 文件导出使用系统分享，不直接写公共目录
- 通知权限可选

---

## 4. 功能全景（Feature Catalog）

### 4.1 模块分层

| 层级 | 模块 | 说明 |
| --- | --- | --- |
| 核心 | 搜索与标的 | 名称/代码消歧，进入详情 |
| 核心 | 行情与 K 线 | A 股/指数/板块 |
| 核心 | 自选股 | 管理、排序、分组 |
| 核心 | 组合 | 持仓、盈亏、风险 |
| 扩展 | 财报与估值 | 三表、指标、历史 |
| 扩展 | 基金/ETF | 资料、净值、持仓、经理 |
| 扩展 | 期货/期权 | 合约、行情、持仓、仓单 |
| 扩展 | 资讯 | 快讯、公告、专题 |
| 工具 | 数据导出 | 批量下载、格式导出 |
| 系统 | 设置 | API Key、主题、缓存 |

### 4.2 功能优先级矩阵

#### P0（MVP 必须）
1. 标的搜索与消歧
2. A 股/指数行情快照
3. 日 K 线（前复权默认）
4. 自选股管理
5. API Key 配置与连接状态
6. 本地缓存与离线查看

#### P1（V1）
1. 财报三表与估值
2. 基金/ETF 详情
3. 资讯列表与详情
4. 数据导出（CSV）
5. 组合管理

#### P2（V2）
1. 期货/期权模块
2. 告警与通知
3. 周/月 K 线与指标
4. Parquet/SQLite 导出
5. 桌面端增强

### 4.3 功能详细规格

#### F1：标的搜索与消歧
- 输入：名称/代码/拼音
- 输出：候选列表（thscode、名称、市场、类型）
- 规则：不猜市场后缀，必须消歧
- 验收：搜索“茅台”返回贵州茅台等候选，选择后进入详情

#### F2：行情快照
- 字段：价格、涨跌、涨跌幅、成交量、成交额、时间戳
- 刷新：手动/自动（可配置）
- 验收：自选股列表 1s 内更新

#### F3：K 线
- 周期：1m/5m/15m/30m/60m/日/周/月
- 复权：不复权/前复权/后复权
- 交互：缩放、平移、长按查看详情
- 验收：日 K 加载 < 2s，交互 60fps

#### F4：财报与估值
- 财报：三表、同比/环比、趋势
- 估值：PE/PB/PS、历史分位
- 规则：报告期明确，空值保留
- 验收：财报页 < 3s，支持 5 年

#### F5：自选股
- 添加/删除/排序/分组
- 批量刷新（≤10）
- 验收：操作即时反馈

#### F6：组合
- 持仓、成本、盈亏、风险暴露
- 验收：组合页 < 2s

#### F7：基金
- 资料、净值、持仓、经理、QDII 额度
- 验收：基金详情 < 2s

#### F8：期货/期权
- 合约、行情、持仓、仓单、基差、日程
- 验收：合约列表 < 2s

#### F9：资讯
- 快讯、公告、专题、异动解读
- 关联标的
- 验收：资讯列表 < 2s

#### F10：数据导出
- 格式：CSV（V1），Parquet/SQLite（V2）
- 任务：进度、失败重试、落盘
- 验收：导出成功率 > 99%

---

## 5. 用户旅程与关键流程

### 5.1 旅程：发现标的
1. 首页搜索
2. 候选列表
3. 选择标的
4. 进入详情
5. 添加自选

### 5.2 旅程：研究股票
1. 详情页概览
2. K 线分析
3. 财报与估值
4. 相关资讯
5. 导出数据

### 5.3 旅程：跟踪基金
1. 基金搜索
2. 净值与持仓
3. 经理与公司
4. 对比分析

### 5.4 旅程：离线使用
1. 无网络
2. 读取缓存
3. 明确标注数据时间
4. 网络恢复后刷新

---

## 6. 信息架构与导航

### 6.1 底部导航（Android）
1. 首页
2. 行情
3. 自选
4. 资讯
5. 我的

### 6.2 首页
- 市场概览
- 指数卡片
- 热点板块
- 自选股摘要
- 快讯摘要

### 6.3 行情页
- A 股
- 指数
- 板块
- 基金
- 期货/期权

### 6.4 自选页
- 自选股列表
- 组合列表
- 盈亏与风险

### 6.5 资讯页
- 快讯
- 公告
- 专题
- 异动解读

### 6.6 我的页
- API Key
- 主题
- 缓存
- 导出任务
- 关于

---

## 7. 页面与组件清单（Flutter）

### 7.1 页面
- `HomePage`
- `MarketPage`
- `WatchlistPage`
- `NewsPage`
- `ProfilePage`
- `InstrumentDetailPage`
- `FundDetailPage`
- `FutureOptionDetailPage`
- `PortfolioDetailPage`
- `ExportTaskPage`
- `SettingsPage`

### 7.2 核心组件
- `SearchBar`
- `InstrumentCard`
- `QuoteTile`
- `KLineChart`
- `FinancialTable`
- `ValuationCard`
- `FundNavChart`
- `NewsTile`
- `ExportProgress`
- `EmptyState`
- `ErrorState`
- `LoadingState`

### 7.3 状态组件
- `AsyncValue` 包装
- `Skeleton` 占位
- `RetryButton`

---

## 8. 设计 Token 与 UI 规范（flutter-ui-style）

### 8.1 颜色
- 使用 `AppPalette.of(context)` 语义色
- 禁止魔法色值
- 暗色模式自动切换

### 8.2 间距
- `AppSpacing.xs/sm/md/lg/xl/xxl/xxxl`
- 禁止魔法数字

### 8.3 圆角
- `AppRadius.sm/md/lg/xl/pill`

### 8.4 布局
- Row/Column/Wrap 优先
- 禁止 Positioned 做整页布局
- 响应式用 LayoutBuilder

### 8.5 动效
- `AppMotion.standard/spring/short/mid/long`
- 禁止 bounce/elastic

### 8.6 阴影
- `AppPalette.shadowSm/md/lg` 或 `AppShadow.*`

---

## 9. 数据架构与实体

### 9.1 核心实体（Dart）

```dart
class Instrument {
  final String thscode;
  final String name;
  final String market;
  final InstrumentType type;
  final String? sector;
  final DateTime? listDate;
}

class Quote {
  final String thscode;
  final double price;
  final double change;
  final double changePercent;
  final double volume;
  final double amount;
  final DateTime timestamp;
}

class KLine {
  final String thscode;
  final KLinePeriod period;
  final AdjustType adjust;
  final double open;
  final double high;
  final double low;
  final double close;
  final double volume;
  final double amount;
  final DateTime timestamp;
}

class FinancialReport {
  final String thscode;
  final String reportPeriod;
  final ReportType reportType;
  final double? revenue;
  final double? netProfit;
  final double? eps;
  final double? roe;
  final double? debtRatio;
}

class Valuation {
  final String thscode;
  final double? pe;
  final double? pb;
  final double? ps;
  final double? dividendYield;
  final double? pePercentile;
}

class Fund {
  final String fundCode;
  final String name;
  final FundType type;
  final String manager;
  final String company;
  final double nav;
  final double accumulatedNav;
  final DateTime valuationDate;
}

class FundHolding {
  final String fundCode;
  final String thscode;
  final double weight;
  final double shares;
  final String reportPeriod;
}

class News {
  final String id;
  final String title;
  final String source;
  final DateTime publishTime;
  final List<String> relatedThscodes;
  final String summary;
  final String contentUrl;
}

class Portfolio {
  final String id;
  final String name;
  final List<PortfolioHolding> holdings;
  final DateTime createdAt;
}
```

### 9.2 本地数据库表
- `instruments`
- `quotes_cache`
- `kline_cache`
- `reports_cache`
- `valuations_cache`
- `funds_cache`
- `fund_holdings_cache`
- `news_cache`
- `watchlist`
- `portfolios`
- `portfolio_holdings`
- `export_tasks`

### 9.3 缓存键设计
- `quote:{thscode}`
- `kline:{thscode}:{period}:{adjust}:{start}:{end}`
- `report:{thscode}:{period}`
- `news:{id}`

---

## 10. API 集成与契约（hithink-finance）

### 10.1 客户端接口

```dart
class HithinkFinanceClient {
  Future<InstrumentSearchResult> searchInstrument(String query);
  Future<Quote> getQuote(String thscode);
  Future<List<Quote>> getQuotes(List<String> thscodes); // <=10
  Future<List<KLine>> getKLines(...);
  Future<FinancialReport> getReport(...);
  Future<Valuation> getValuation(...);
  Future<Fund> getFund(...);
  Future<List<FundHolding>> getFundHoldings(...);
  Future<List<News>> getNews(...);
  Future<MarketDumpTask> createMarketDump(...);
}
```

### 10.2 认证流程
1. 读取安全存储
2. 若无，读取环境变量（仅开发）
3. 若无，提示用户输入
4. 验证最小请求
5. 缓存状态

### 10.3 请求规则
- 标的搜索先消歧
- A 股历史默认前复权
- 批量行情/财报 ≤10
- 基金快照 ≤100
- 全市场/长时间窗口落盘

### 10.4 错误处理
- `code != 0` → 业务错误
- 网络错误 → 重试 + 缓存
- 限流 → 退避
- 空值 → 保留字段

### 10.5 数据落盘
- 大数据集流式写入
- 任务可恢复
- 导出文件可分享

---

## 11. 状态管理与数据流

### 11.1 Riverpod 结构
- `Provider`：客户端、数据库、服务
- `AsyncNotifier`：行情、财报、资讯
- `StateNotifier`：自选、组合、设置

### 11.2 数据流
1. UI 触发
2. UseCase 调用 Repository
3. Repository 判断缓存
4. 远程请求
5. 校验业务信封
6. 写缓存
7. 返回模型
8. UI 更新

### 11.3 缓存策略
- 行情：1-5 分钟
- 财报：日/周
- 资讯：小时
- 离线：只读缓存

---

## 12. 离线与同步

### 12.1 离线模式
- 无网络时读取缓存
- 明确标注数据时间
- 禁用需要网络的操作

### 12.2 同步策略
- 前台进入刷新关键数据
- Android 后台同步可选
- Web 手动刷新

### 12.3 冲突处理
- 服务器数据优先
- 本地修改排队

---

## 13. 性能与电量

### 13.1 性能目标
- 首屏 < 2s
- 列表 60fps
- K 线交互 60fps
- 内存 < 200MB

### 13.2 优化策略
- 分页与懒加载
- 图表数据抽样
- 请求去重
- 图片缓存
- 流式写入

### 13.3 电量
- 后台同步间隔可配置
- 避免频繁轮询

---

## 14. 安全与隐私

### 14.1 Key 管理
- 使用 `flutter_secure_storage`
- 不写日志
- Web 端代理或用户输入

### 14.2 数据隐私
- 不收集用户投资数据
- 本地数据可清除
- 导出文件用户控制

### 14.3 合规
- 免责声明
- 数据来源标注

---

## 15. 可观测性与埋点

### 15.1 事件
- 搜索、查看详情、K 线交互、导出
- 错误与崩溃

### 15.2 指标
- DAU/MAU
- 留存
- 功能使用率

### 15.3 日志
- 脱敏
- 本地可导出

---

## 16. 测试策略

### 16.1 单元测试
- 解析、缓存、UseCase

### 16.2 Widget 测试
- 关键页面

### 16.3 集成测试
- 搜索 → 详情 → K 线

### 16.4 平台测试
- Android smoke
- Web smoke

---

## 17. 构建与发布

### 17.1 CI
- analyze + test
- Android APK/AAB
- Web build

### 17.2 发布
- Google Play
- Web 托管
- 桌面端后续

---

## 18. 里程碑与验收标准

### M0：准备（1 周）
- 需求冻结
- 项目初始化

### M1：MVP（3-4 周）
- 搜索、行情、K 线、自选股
- 验收：Android 可用，离线可读

### M2：V1（4-5 周）
- 财报、基金、资讯、导出
- 验收：完整研究闭环

### M3：V2（4-6 周）
- 期货/期权、告警、回测
- 验收：高级功能可用

---

## 19. 风险与缓解

| 风险 | 影响 | 缓解 |
| --- | --- | --- |
| API 限流 | 高 | 缓存、退避 |
| Key 泄露 | 高 | 安全存储 |
| 性能 | 中 | 懒加载 |
| 数据口径 | 中 | 明确标注 |
| 平台差异 | 中 | 抽象层 |

---

## 20. 开放问题

1. MVP 先做 A 股还是基金？
2. 是否需要推送/告警？
3. 导出格式优先级？
4. 是否需要多语言？

---

## 21. Android 专属细节

### 21.1 通知
- 可选开启
- 告警规则本地存储

### 21.2 后台同步
- WorkManager
- 可配置间隔

### 21.3 文件导出
- 系统分享
- 不写公共目录

### 21.4 深色模式
- 跟随系统
- 手动切换

---

## 22. 开发约定（dev-god）

- 先定义验收，再实现
- 最小完整实现
- 证据驱动
- 不虚构执行
- 范围外变更需授权

---

## 23. 后续迭代

初始规划中的项目初始化、Client 与缓存、搜索/行情/K 线、CI 等步骤均已完成并在持续迭代；当前能力与入口见 [`README.md`](README.md) 与 [`docs/README.md`](README.md)，未完成事项统一登记在 [`todo.md`](todo.md)，上游能力限制见 [`unsupported-features.md`](unsupported-features.md)。

> 本规划基于 hithink-finance 公开契约；线上可用性需授权验证。
