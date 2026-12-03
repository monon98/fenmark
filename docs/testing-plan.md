# 测试计划与边界（Android-First）

> 本计划定义“具体到每一个细节”的测试范围、用例、边界与验收标准。所有测试必须可重复、可自动化、可追溯。

---

## 1. 测试策略总览

### 1.1 测试金字塔
- 单元测试（60%）：UseCase、Repository、Parser、缓存
- Widget 测试（25%）：页面与组件
- 集成测试（10%）：端到端流程
- 平台 Smoke（5%）：Android 真机/模拟器

### 1.2 测试目标
- 核心路径无崩溃
- 数据正确性可验证
- UI 状态完整
- 离线降级可用
- 性能达标

---

## 2. 单元测试（Unit）

### 2.1 数据解析
- Instrument DTO → Domain
- Quote DTO → Domain
- KLine DTO → Domain
- FinancialReport DTO → Domain
- Valuation DTO → Domain
- Fund DTO → Domain
- News DTO → Domain

**边界**
- null 字段保留
- 零值/负数处理
- 空数组
- 非法字符串

### 2.2 UseCase
- SearchInstrumentUseCase
- GetQuoteUseCase
- GetKLinesUseCase
- GetFinancialReportUseCase
- GetValuationUseCase
- ManageWatchlistUseCase
- ExportDataUseCase

**边界**
- 空输入
- 无效 thscode
- 网络失败
- 缓存命中/未命中

### 2.3 Repository
- InstrumentRepository
- QuoteRepository
- KLineRepository
- ReportRepository
- WatchlistRepository
- ExportRepository

**边界**
- 缓存 TTL
- 并发请求
- 数据一致性

### 2.4 缓存
- Cache key 生成
- TTL 过期
- LRU 清理
- 离线读取

---

## 3. Widget 测试（Widget）

### 3.1 页面
- HomePage
- MarketPage
- WatchlistPage
- NewsPage
- ProfilePage
- InstrumentDetailPage

### 3.2 组件
- SearchBar
- InstrumentCard
- QuoteTile
- KLineChart
- FinancialTable
- EmptyState
- ErrorState
- LoadingState

### 3.3 状态覆盖
- Loading
- Success
- Empty
- Error
- Offline

### 3.4 交互
- 搜索输入
- 列表滚动
- K 线缩放/平移
- 下拉刷新
- 长按排序/删除

---

## 4. 集成测试（Integration）

### 4.1 流程：搜索 → 详情 → K 线
1. 输入“茅台”
2. 选择标的
3. 进入详情
4. 切换 K 线周期
5. 验证数据渲染

### 4.2 流程：自选股管理
1. 添加标的
2. 列表刷新
3. 排序
4. 删除
5. 离线查看

### 4.3 流程：导出数据
1. 选择标的与时间范围
2. 创建导出任务
3. 等待完成
4. 验证文件存在

### 4.4 流程：离线降级
1. 断网
2. 打开 App
3. 读取缓存
4. 提示离线

---

## 5. 平台 Smoke（Android）

### 5.1 设备矩阵
- Pixel 8 (API 34)
- Samsung Galaxy S23 (API 33)
- 中端机 (API 31)

### 5.2 场景
- 冷启动 < 2s
- 列表滚动 60fps
- K 线交互 60fps
- 深色模式
- 通知权限
- 文件分享

---

## 6. 性能测试

### 6.1 指标
- 首屏 < 2s
- 列表滚动 60fps
- K 线交互 60fps
- 内存 < 200MB

### 6.2 方法
- Flutter DevTools
- Profile mode
- 真机测试

---

## 7. 安全测试

### 7.1 Key 管理
- Key 不写日志
- Key 不进 Git
- 安全存储可读写

### 7.2 数据隐私
- 本地数据可清除
- 导出文件用户控制

---

## 8. 测试数据与 Fixture

### 8.1 Fixture
- `fixtures/instruments.json`
- `fixtures/quotes.json`
- `fixtures/kline.json`
- `fixtures/reports.json`
- `fixtures/news.json`

### 8.2 Mock
- Mock HithinkFinanceClient
- Mock Database

---

## 9. CI 门禁

### 9.1 PR 门禁
- `flutter analyze` 无 error
- `flutter test` 全通过
- 覆盖率 ≥ 70%（核心模块）

### 9.2 Nightly
- 集成测试
- 性能回归
- Android smoke

---

## 10. 测试边界（不测什么）

- 不测第三方 API 可用性（仅契约）
- 不测 Flutter 框架本身
- 不测 UI 像素级（除非 Golden）
- 不测非 MVP 功能

---

## 11. 验收标准（MVP）

### 11.1 功能
- 搜索 → 详情 → K 线可用
- 自选股增删改查
- 离线读取缓存

### 11.2 性能
- 首屏 < 2s
- 列表 60fps

### 11.3 质量
- 无崩溃
- 测试通过

---

## 12. 回归策略

- 每次 PR 运行单元+Widget
- 每日运行集成+Smoke
- 发布前全量回归

---

## 13. 测试工具

- flutter_test
- mocktail
- integration_test
- golden_toolkit（可选）

---

## 14. 后续扩展

- Golden tests
- 性能基准
- A/B 测试
- 用户可用性测试

---

## 15. 开放问题

1. 覆盖率目标是否 70%？
2. 是否需要 Golden tests？
3. 是否需要真机云测？
