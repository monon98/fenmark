# 跨端金融数据应用设计与开发规划

## 1. 产品定位

**产品名称（暂定）**：FinPulse / 同花顺数据跨端金融终端

**定位**：基于 hithink-finance（同花顺金融数据 API）构建的跨端金融数据与分析应用，面向个人投资者、量化爱好者、研究与教学场景，提供行情、财报、估值、基金、期货/期权、资讯与数据导出能力。

**核心价值**：
- 一个 Flutter 工程覆盖 Android / iOS / Web / Windows / macOS / Linux
- 统一数据接入层，屏蔽 API 细节与平台差异
- 支持离线缓存、落盘导出、轻量分析
- 可扩展到策略回测、告警、多账户与协作

---

## 2. 目标用户与场景

### 2.1 用户画像
1. **个人投资者**：盯盘、自选股、资讯、财报速览
2. **基金/ETF 研究者**：基金净值、持仓、经理、QDII 额度、回测
3. **衍生品交易者**：期货/期权合约、持仓、仓单、基差、日程
4. **量化/数据用户**：历史行情、财报、估值、全市场数据包、导出与本地分析
5. **教学/展示场景**：跨端 Demo、数据可视化、金融工程实验

### 2.2 核心场景
- 通过名称或代码搜索标的，快速进入详情
- 查看 A 股/指数 K 线、分钟/日线、复权口径
- 查看财报三表、估值指标、龙虎榜、涨停/炸板池
- 管理自选股与组合，查看组合盈亏与风险暴露
- 跟踪基金净值、持仓、经理变更、QDII 额度
- 查看期货/期权行情、持仓、仓单、基差
- 阅读快讯、公告解读、专题、异动解读
- 批量下载历史数据并导出 CSV/Parquet
- 离线查看最近缓存数据

---

## 3. 跨端策略

### 3.1 支持平台
- **移动端**：Android、iOS
- **桌面端**：Windows、macOS、Linux
- **Web**：Chrome/Edge/Safari/Firefox

### 3.2 平台差异策略
- 使用 Flutter 单代码库，平台特定逻辑通过 `Platform`、条件导入、插件抽象隔离
- 文件系统、通知、后台任务、窗口管理封装为 `PlatformService`
- Web 端禁用本地文件写入与后台同步，改为浏览器下载与 IndexedDB 缓存
- 桌面端支持多窗口、系统托盘、全局快捷键（后续）
- 移动端支持推送通知、生物识别、深色模式、离线缓存

### 3.3 响应式布局
- 小屏：单栏 + 底部导航
- 中屏：双栏（列表 + 详情）
- 大屏：三栏（导航 + 列表 + 详情/图表）
- 使用 `LayoutBuilder` + 断点：`<600`, `600-1024`, `>1024`

---

## 4. 功能范围与版本规划

### 4.1 MVP（v0.1）
- 标的搜索与消歧
- A 股/指数行情与 K 线
- 基础财报与估值卡片
- 自选股管理
- API Key 配置与连接状态
- 本地缓存与离线查看

### 4.2 V1（v1.0）
- 基金/ETF 模块
- 资讯模块
- 数据导出
- 组合管理与基础风险指标
- 多平台打包与发布

### 4.3 V2（v2.0）
- 期货/期权模块
- 告警与通知
- 策略回测与模拟交易
- 多账户/协作
- 桌面端高级功能

---

## 5. 信息架构与导航

### 5.1 一级导航
1. **首页**：市场概览、指数、热点、自选股
2. **行情**：A 股、指数、板块、基金、期货/期权
3. **自选**：自选股、组合、盈亏、风险
4. **资讯**：快讯、公告、专题、异动解读
5. **数据**：下载、导出、离线库、任务
6. **设置**：API Key、主题、平台、缓存、关于

### 5.2 标的详情页
- 概览：价格、涨跌、成交量、市值、估值
- K 线：日/周/月、复权切换、指标
- 财报：三表、同比/环比、趋势
- 估值：PE/PB/PS、历史分位
- 资讯：相关新闻、公告
- 基金：持仓基金、基金详情入口

---

## 6. 数据模型设计

### 6.1 核心实体

```text
Instrument
- thscode
- name
- market
- type (stock/index/fund/future/option)
- sector
- listDate

Quote
- thscode
- price
- change
- changePercent
- volume
- amount
- timestamp

KLine
- thscode
- period (1m/5m/15m/30m/60m/daily/weekly/monthly)
- adjust (none/qfq/hfq)
- open/high/low/close
- volume/amount
- timestamp

FinancialReport
- thscode
- reportPeriod
- reportType (annual/quarterly)
- revenue
- netProfit
- eps
- roe
- debtRatio

Valuation
- thscode
- pe
- pb
- ps
- dividendYield
- percentile

Fund
- fundCode
- name
- type
- manager
- company
- nav
- accumulatedNav
- valuationDate

FundHolding
- fundCode
- thscode
- weight
- shares
- reportPeriod

News
- id
- title
- source
- publishTime
- relatedThscodes
- summary
- contentUrl

Portfolio
- id
- name
- holdings (thscode, quantity, cost)
- createdAt
```

### 6.2 本地缓存表
- `instruments`
- `quotes_cache`
- `kline_cache`
- `reports_cache`
- `news_cache`
- `portfolio`
- `watchlist`
- `download_tasks`

---

## 7. API 集成策略（hithink-finance）

### 7.1 接入方式
- 主路径：REST API
- 辅助：CLI/MCP（仅桌面/本地场景）
- 所有请求统一走 `HithinkFinanceClient`

### 7.2 认证
- 优先顺序：
  1. 用户安全输入（内存，不持久化）
  2. 环境变量 `HITHINK_FINANCE_API_KEY`
  3. 用户级 `credentials.env`
  4. 兼容变量 `FUYAO_TOKEN`、`API_KEY`
- Key 不写入代码、日志、配置文件或 Git
- Web 端使用用户输入或后端代理，不暴露 Key

### 7.3 请求规则
- 标的搜索先消歧，得到唯一 `thscode`
- A 股历史行情默认前复权，需明确口径
- 批量行情/财报每批最多 10 个原始代码
- 基金行情快照每批最多 100 个
- 全市场/长时间窗口/多标的结果必须落盘
- 认证验证使用最小有界请求

### 7.4 错误处理
- 统一业务信封 `code=0` 校验
- 参数错误按契约修正
- 限流/上游故障有界退避
- 网络失败回退缓存
- 空值、零值、负数、空数组分别处理

### 7.5 模块映射
| 模块 | API 入口 |
| --- | --- |
| 标的搜索 | meta |
| A 股行情/K 线/财报/估值 | a-share |
| 指数/板块/成分股 | index |
| 基金/ETF/净值/持仓 | fund |
| 期货/期权 | futures/options |
| 资讯 | news |
| 全市场下载 | market-dumps |

---

## 8. 架构设计

### 8.1 分层
```text
Presentation (Flutter Widgets)
  -> State Management (Riverpod/Bloc)
    -> Domain (Use Cases)
      -> Data (Repositories)
        -> Remote (hithink-finance REST)
        -> Local (SQLite/Hive/Files)
```

### 8.2 目录结构
```text
lib/
  core/
    config/
    network/
    storage/
    platform/
    utils/
  features/
    search/
    market/
    instrument_detail/
    watchlist/
    portfolio/
    fund/
    futures_options/
    news/
    data_export/
    settings/
  shared/
    widgets/
    charts/
    models/
```

### 8.3 关键服务
- `HithinkFinanceClient`：HTTP、认证、重试、分页
- `CacheService`：内存 + 持久化缓存
- `DownloadService`：批量任务、进度、落盘
- `PlatformService`：文件、通知、窗口
- `AnalyticsService`：埋点（可选）

---

## 9. 状态管理与数据流

### 9.1 推荐方案
- **Riverpod**：依赖注入、缓存、异步状态
- `AsyncNotifier` 管理行情/财报/资讯
- `StateNotifier` 管理自选股/组合

### 9.2 数据流
1. UI 触发 UseCase
2. Repository 判断缓存是否有效
3. 远程请求 hithink-finance
4. 解析并校验业务信封
5. 写入缓存与本地库
6. 返回领域模型
7. UI 更新并展示来源与时间

---

## 10. UI/UX 设计

### 10.1 设计原则
- 信息密度高但可读
- 图表优先，文本辅助
- 深色/浅色主题
- 跨端一致，平台习惯适配

### 10.2 关键组件
- 搜索栏与标的卡片
- K 线图（candlestick + 指标）
- 财报表格与趋势图
- 基金净值曲线
- 资讯列表与详情
- 数据任务进度面板

### 10.3 可访问性
- 字号缩放
- 颜色对比
- 键盘导航（Web/桌面）
- 屏幕阅读器标签

---

## 11. 离线与缓存策略

### 11.1 缓存层级
- L1：内存缓存（会话内）
- L2：持久化缓存（SQLite/Hive）
- L3：文件落盘（大数据集）

### 11.2 策略
- 行情：短 TTL（1-5 分钟）
- 财报/估值：长 TTL（日/周）
- 资讯：中 TTL（小时）
- 离线模式：只读缓存，明确标注数据时间

### 11.3 同步
- 前台进入时刷新关键数据
- 后台任务仅桌面端/移动端可选
- Web 端手动刷新

---

## 12. 性能设计

- 列表分页与懒加载
- 图表数据抽样与聚合
- 图片/图标缓存
- 避免重复请求（请求去重）
- 大数据集流式写入文件
- Web 端使用 Web Worker（可选）

---

## 13. 安全与合规

- API Key 安全存储（平台安全存储）
- 不记录 Key 到日志
- Web 端不暴露 Key（代理或用户输入）
- 数据来源与时间戳展示
- 免责声明：数据仅供参考，不构成投资建议
- 遵守 hithink-finance 服务条款与限流

---

## 14. 测试与质量保障

### 14.1 测试层次
- 单元测试：解析、缓存、UseCase
- Widget 测试：关键页面
- 集成测试：搜索 → 详情 → K 线
- 平台 smoke test：Android/iOS/Web/Desktop

### 14.2 质量指标
- 核心路径崩溃率 < 0.1%
- API 成功率 > 99%（网络正常）
- 首屏 < 2s
- 列表滚动 60fps

---

## 15. CI/CD 与发布

### 15.1 CI
- GitHub Actions / GitLab CI
- flutter analyze + test
- 构建 Android APK/AAB、iOS IPA、Web、Windows/macOS/Linux

### 15.2 发布
- 移动端：应用商店
- 桌面端：安装包 + 自动更新（可选）
- Web：静态托管

---

## 16. 里程碑与时间线（建议 12-16 周）

### M0：准备（1 周）
- 需求冻结、API Key、项目初始化

### M1：MVP（3-4 周）
- 搜索、行情、K 线、自选股、缓存

### M2：V1（4-5 周）
- 财报、估值、基金、资讯、导出

### M3：V2（4-6 周）
- 期货/期权、告警、回测、高级桌面功能

### M4：发布与迭代
- 测试、打包、商店审核、反馈迭代

---

## 17. 风险与缓解

| 风险 | 影响 | 缓解 |
| --- | --- | --- |
| API 限流/不稳定 | 高 | 缓存、退避、降级 |
| Key 泄露 | 高 | 安全存储、代理、不落盘 |
| 跨端性能差异 | 中 | 平台适配、懒加载 |
| 数据口径误解 | 中 | 明确复权/报告期、展示来源 |
| Web 端文件能力受限 | 中 | 浏览器下载、IndexedDB |
| 商店审核 | 中 | 提前规划权限与隐私 |

---

## 18. 开放问题（需用户确认）

1. 目标平台优先级？（Android/iOS/Web/Desktop）
2. MVP 先做 A 股还是基金？
3. 是否需要用户账户与云同步？
4. 是否需要推送/告警？
5. 是否需要策略回测与模拟交易？
6. 数据导出格式偏好（CSV/Parquet/SQLite）？
7. 是否需要多语言（中/英）？

---

## 19. 推荐技术栈

- Flutter 3.x + Dart 3
- Riverpod 2.x
- dio + retrofit
- freezed + json_serializable
- fl_chart / syncfusion_flutter_charts
- drift / sqflite / hive
- file_picker / path_provider
- flutter_secure_storage
- go_router
- intl

---

## 20. 下一步行动

1. 确认 MVP 范围与目标平台
2. 初始化 Flutter 项目与目录结构
3. 实现 HithinkFinanceClient 与认证
4. 实现搜索 + 行情 + K 线 + 自选股
5. 建立缓存与落盘机制
6. 搭建 CI 与多平台构建

> 注：本规划基于 hithink-finance 公开 REST 契约；实际线上可用性需通过授权请求验证。
