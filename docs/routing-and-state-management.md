# 路由与状态管理规格

> 适用范围：Flutter App（go_router + Riverpod 2.x）。

---

## 1. 路由设计（go_router）

### 1.1 路由表

| 路径 | 页面 | 说明 |
|---|---|---|
| `/splash` | SplashPage | 启动过渡：安全存储读完 Key 前停留，读完自动进 `/market` 或 `/onboarding` |
| `/onboarding` | OnboardingPage | 首次配置 Token |
| `/` | ShellRoute | 四 Tab：市场 / 自选 / 资讯 / 设置（窄屏底部 `NavigationBar`；宽屏 ≥840 左侧 `NavigationRail`，壳层断点 `AppLayout.railBreakpoint`） |
| `/market` | MarketPage | 首页/市场（入口按「行情与资金 / 发行与募集 / 期货与衍生 / 工具」分组，工具组含批量对比 `/compare` 与基金回测 `/fund-backtest`） |
| `/watchlist` | WatchlistPage | 自选（含当日异动卡、就地展开解读） |
| `/news` | NewsPage | 资讯两频道（快讯 / 热门深度专题） |
| `/settings` | SettingsPage | 设置（五组） |
| `/search` | SearchPage | 搜索 |
| `/news/notice` | NoticeDetailPage | 公告详情 |
| `/news/web` | WebPage | 站内网页（WebView） |
| `/news/view` | NewsDetailPage | 资讯正文 |
| `/limit-up` | LimitUpTopicPage | 涨跌停专题五 Tab；`/limit-pool`、`/sentiment` 重定向 |
| `/indices` | IndexOverviewPage | 指数总览 |
| `/indices/broad` | MarketIndicesPage | 全部大盘指数 |
| `/dragon-tiger` | DragonTigerPage | 龙虎榜三 Tab（全部 / 机构 / 游资） |
| `/dragon-tiger/:thscode` | DragonTigerInstitutionPage | 个股机构买卖（`?name=` 可选） |
| `/department/:departmentId` | DepartmentPage | 营业部数据 |
| `/hot-stocks` | HotStockPage | 同花顺热榜三 Tab |
| `/anomaly` | AnomalyPage | 异动三 Tab；`/abnormal`、`/anomaly-insight` 重定向 |
| `/new-shares` | NewSharePage | 新股与募资三 Tab |
| `/auction` | AuctionPage | 集合竞价三 Tab |
| `/futures/receipts` | FuturesReceiptsPage | 期货仓单 |
| `/index/:thscode/constituents` | IndexConstituentsPage | 指数成分股 |
| `/stock/:thscode` | StockDetailPage | 个股详情（行情 / 资讯 / 基本面） |
| `/stock/:thscode/financials` | FinancialStatementsPage | 完整财务报表 |
| `/stock/:thscode/news` | StockNewsPage | 个股新闻 |
| `/stock/:thscode/notices` | StockNoticesPage | 个股公告（分类筛选 + 游标分页） |
| `/stock/:thscode/kline` | KlineFullScreenPage | K 线全屏 |
| `/stock/:thscode/daily-k` | DailyKlinesPage | 最近日 K 全量 |
| `/fund/:thscode/news` | FundNewsListPage | 单只基金全量资讯（游标分页） |
| `/fund/:thscode` | FundDetailPage | 基金详情（概览 / 持仓 / 评价 / 资料） |
| `/fund-backtest` | FundBacktestPickerPage | 工具：选择基金后进入在线回测 |
| `/fund/:thscode/backtest` | FundBacktestPage | 基金在线回测 |
| `/fund/qdii-quota` | QdiiQuotaPage | QDII 额度 |
| `/fund/offerings` | FundOfferingsPage | 基金募集 |
| `/fund/managers/:managerId` | FundManagerPage | 基金经理 |
| `/settings/token` | TokenEditPage | Token 管理 |

### 1.2 ShellRoute 导航（底部 Tab / 宽屏 Rail）

Tab 四个：市场 / 自选 / 资讯 / 设置。窄屏用底部 `NavigationBar`；宽度 ≥840（`AppLayout.railBreakpoint`）切换为左侧 `NavigationRail`（四项标签常显），分支索引与状态保持不变。旧路由通过 `redirect` 兼容（如 `/limit-pool`→`/limit-up`、`/abnormal`→`/anomaly`）。自选页宽度 ≥1024（`AppLayout.dualPaneBreakpoint`）为左列表 + 右详情双栏（详情切换不改变路由；窄屏仍 `context.push` 进 `/stock/:thscode` 或 `/fund/:thscode`）。

### 1.3 路由守卫

- `redirect`：Key 尚在读取（`AsyncLoading` 且首次启动未完成）时停 `/splash`，避免数据页先发无 Key 请求；
  读取完成后若无 Key 且目标非 `/onboarding` 重定向到 `/onboarding`，有 Key 则离开 `/splash` / `/onboarding` 回 `/market`。
- 路由使用 `refreshListenable` 监听 Key 状态（不重建 `GoRouter`），保存 Key 后自动重新走 `redirect`；
  首次读取完成后同一监听器把 `/splash` 放行。
- 深链：`financialapp://stock/600519.SH` → `/stock/600519.SH`。

### 1.4 错误页

- 404：`ErrorPage` + 返回首页按钮。
- 路由参数非法：显示错误并返回。

---

## 2. 状态管理（Riverpod）

### 2.1 Provider 分层

| 层 | Provider 示例 | 说明 |
|---|---|---|
| 基础设施 | `apiClientProvider`, `databaseProvider`, `secureStorageProvider` | 单例 |
| Repository | `instrumentRepositoryProvider`, `quoteRepositoryProvider`, `watchlistRepositoryProvider` | 依赖基础设施 |
| 用例/服务 | `marketServiceProvider` | 可选 |
| UI 状态 | `marketControllerProvider`, `stockDetailControllerProvider` | AsyncNotifier |
| 偏好 | `themeModeProvider`, `appLanguageProvider`, `apiTokenProvider` | StateNotifier/AsyncNotifier |

语言偏好 `appLanguageProvider` 读取/写入 `app_settings.app_language`（`system` / `zh` / `en`），
`FenmarkApp` 监听系统语言变化并更新 `L10n` 与 `MaterialApp.locale`；无 context 的模型标签通过 `L10n.current` 取词。

### 2.2 数据流

```
UI (ConsumerWidget)
  -> Controller (AsyncNotifier)
    -> Repository
      -> Remote DataSource (Dio) / Local DataSource (SQLite)
    -> State (AsyncValue)
  -> UI rebuild
```

### 2.3 错误传播

- Repository 抛出 Domain Exception（`NetworkException` 等）。
- Controller 捕获并写入 `AsyncValue.error`。
- UI 根据 `AsyncValue` 渲染 loading/error/data。

### 2.4 刷新策略

- `ref.invalidate(provider)` 触发重新拉取。
- 下拉刷新调用 Controller.refresh()。
- 定时刷新使用 `Timer` + `ref.onDispose` 清理。

---

## 3. 导航与状态保持

- 使用 `IndexedStack` 保持底部 Tab 状态。
- 详情页返回时保持滚动位置（`ScrollController` + `AutomaticKeepAliveClientMixin`）。
- 深链打开详情页时，返回栈包含市场页。

---

## 4. 代码生成（已放弃）

- 本仓库业务代码不使用代码生成：无 `*.g.dart` / `*.freezed.dart` / `build_runner`；界面文案由 `flutter gen-l10n` 生成到 `lib/l10n/generated/`，不要手改。
- Riverpod provider 手写（多数字段可空、`autoDispose`）；模型手写 `fromJson`（`json_utils.dart`）。
- 路由使用 `go_router` 的声明式配置，不生成代码。

---

## 5. 测试

- 路由测试：`go_router` 的 `RouterConfig` 在 Widget 测试中注入。
- Provider 测试：使用 `ProviderContainer` + override。
- 导航守卫测试：模拟无 Token 状态，断言重定向。

## 6. 路由与守卫流程（Mermaid）

```mermaid
flowchart TD
    A["App 启动"] --> B{"已配置 API Key?"}
    B -- "否" --> C["/onboarding/ 引导页"]
    B -- "是" --> D["ShellRoute：行情 / 自选 / 资讯 / 我的"]
    C --> D
    D --> E["行情页 /market"]
    D --> F["自选页 /watchlist"]
    D --> G["资讯页 /news"]
    D --> H["我的页 /profile"]
    E --> I["标的详情 /stock/:thscode 或 /fund/:thscode"]
    F --> I
    G --> J["文章页 /news/:id"]
    I --> K["全屏 K 线 / 批量对比 / 基金回测"]
```

```mermaid
flowchart LR
    R["go_router redirect"] --> S{"API Key 加载状态"}
    S -- "加载中" --> T["停留在启动门控页"]
    S -- "未配置" --> U["/onboarding/"]
    S -- "已配置" --> V["放行到目标路由"]
```
