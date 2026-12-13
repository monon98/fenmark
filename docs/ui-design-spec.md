# UI 设计规格（Android-First）

> 本规格严格遵循 `flutter-ui-style`：使用 `AppPalette`、`AppSpacing`、`AppRadius`、`AppMotion`、`AppShadow`，禁止魔法数字/色值，布局使用 Row/Column/Wrap + LayoutBuilder。

## 1. 设计原则

1. **信息密度优先，但可读**：金融数据多，但通过分组、颜色、层级降低认知负担。
2. **图表优先，文本辅助**：K 线与趋势图是核心，文字提供上下文。
3. **状态明确**：加载、空、错误、离线都显式展示。
4. **Android 原生体验**：Material 3 组件、系统返回、分享、通知。
5. **暗色优先**：金融场景常在暗环境使用，暗色模式必须完整。

---

## 2. 设计 Token 使用规范

### 2.1 颜色
- 主色：`AppPalette.of(context).brand`
- 背景：`AppPalette.of(context).bg`
- 面板：`AppPalette.of(context).panel` / `panel2`
- 文本：`AppPalette.of(context).text` / `muted`
- 边框：`AppPalette.of(context).line`
- 主题色：`AppAccent` 六档预设（金融蓝 / 深海青 / 稳健紫 / 暖金 / 石墨 / 玫红），设置页「外观 → 主题色」切换；只替换 `brand` / `brandSoft`，涨跌色与多序列图表色不随主题色变化，浅色与深色共用同一档。
- 语义色：`up`（涨 / 红）、`down`（跌 / 绿）、`warning`（警告）、`info`（信息）。文字与数字必须用对应的 `upText` / `downText` / `warningText` / `infoText`（浅色按 WCAG AA ≥ 4.5:1 取值，深色与图形色一致）；`up` / `down` 只用于 K 线、柱状图、徽章底色等图形，`AppPalette.riseFallText` 按符号返回文字变体。
- 无障碍：文字语义色在 `panel` / `bg` 上的对比度由 `test/shared/tokens/palette_contrast_test.dart` 守护（≥ 4.5:1），图形色 ≥ 3:1。
- 多序列图表：`palette.chartSeries`（紫/青/橙/玫红四条），只用于趋势图等基准线，不得作涨跌语义色
- 禁止 `Color(0x...)`、`Colors.xxx`（除 white/black/transparent）

### 2.2 间距
- `AppSpacing.xs=4`：图标与文本微间距
- `AppSpacing.sm=8`：组件内间距
- `AppSpacing.md=12`：卡片内间距
- `AppSpacing.lg=16`：页面边距
- `AppSpacing.xl=24`：区块间距
- `AppSpacing.xxl=32`：大区块
- `AppSpacing.xxxl=40`：页面顶部/底部

### 2.3 圆角
- `AppRadius.sm=8`：小按钮/标签
- `AppRadius.md=12`：输入框/小卡片
- `AppRadius.lg=16`：卡片
- `AppRadius.xl=20`：大面板
- `AppRadius.pill=999`：胶囊按钮

### 2.4 动效
- `AppMotion.short`：按钮反馈
- `AppMotion.standard`：页面切换
- `AppMotion.mid`：卡片展开
- `AppMotion.long`：图表动画
- 禁止 bounce/elastic

### 2.5 阴影
- `AppPalette.shadowSm`：轻量卡片
- `AppPalette.shadowMd`：浮层
- `AppPalette.shadowLg`：弹窗

**选项字段**（`OptionField` 与全屏左列按钮）：名称与内容分开，名称不加边框（13 号、次要色 `textSecondary`），内容用外框包裹（`panel2` 底、`line` 边框、圆角 md，值 14 号 w500 主文本 + 收起箭头）。默认**左右布局**（名称 `Expanded` 在左、带框内容靠右端对齐，值框宽度随文本自适应）；全屏 K 线左列用**上下布局**；详情页窄格等可用宽度 < 150 的字段自动回落为上下布局。禁止给值框写死宽度，长值（如「自由缩放」）靠布局自适应而不是省略号。全屏左列「副图 / 均线」胶囊按钮宽度随文字、左对齐，不拉伸整列。

**信息行**（`InfoRow`，`lib/shared/widgets/quote_widgets.dart`）：名称 13 号次要色、值 14 号 w500 主文本；名称限宽 42%，值用 `Expanded` 撑满剩余宽度并 `TextAlign.end` 右对齐——禁止用 `Flexible` 装短值，否则值按内容取宽、不会贴到卡片右端（设置页「关于 / 账户与连接 / 本地缓存」即为此问题）。

### 2.6 排版层级
- 页面标题：AppBar 默认 `titleLarge`（`titleSpacing: 0`）。
- 卡片标题：`SectionCard.title` 固定 15px / w600 / `palette.text`。
- 卡片内一级分组（如财务指标的「成长性 / 盈利能力 / 偿债能力 …」）：`titleSmall` + w600 + `palette.text`，左侧配 3×14 品牌色竖条，上下留 `AppSpacing.md` / `AppSpacing.xs`。
- 说明与辅助文字：`bodySmall` / `labelSmall` + `palette.muted`；数值一律走 `tabular()`。

### 2.7 图表交互
- 折线/柱线图支持点按（桌面端支持拖动）在最近数据点显示 tooltip：日期 + 数值，空态不画。
- K 线与排名走势统一「点按出浮层」，浮层用 `palette.panel2` 底 + `palette.line` 描边 + `AppRadius.sm` 圆角。

---

## 3. 导航与信息架构

### 3.1 底部导航（Android）
- 5 个 Tab：首页、行情、自选、资讯、我的
- 高度：`AppSpacing.xxl` + 安全区
- 图标 + 文本
- 选中色：`brand`，未选中：`muted`

### 3.2 顶部栏
- 标题 + 搜索入口 + 更多
- 高度：`AppSpacing.xxxl`
- 背景：`panel`

### 3.3 返回与手势
- 系统返回键
- 左滑返回（可选）

---

## 4. 页面规格

### 4.1 首页（Home）

**布局**
- 顶部：市场概览卡片（指数）
- 中部：热点板块（横向滚动）
- 下部：自选股摘要（列表）
- 底部：快讯摘要

**组件**
- `MarketOverviewCard`
- `HotSectorRow`
- `WatchlistSummaryList`
- `NewsSummaryList`

**状态**
- 加载：Skeleton
- 空：EmptyState + 引导添加自选
- 错误：ErrorState + 重试
- 离线：离线横幅 + 缓存数据

### 4.2 行情页（Market）

**布局**
- Tab：A 股 / 指数 / 板块 / 基金 / 期货
- 列表：标的卡片（名称、代码、价格、涨跌）
- 筛选：排序、筛选

**组件**
- `MarketTabBar`
- `InstrumentListTile`
- `FilterSheet`

### 4.3 自选页（Watchlist）

**布局**
- 顶部：组合摘要（盈亏）
- 中部：自选股列表（可编辑）
- 底部：添加按钮

**组件**
- `PortfolioSummaryCard`
- `WatchlistEditableList`
- `AddInstrumentFAB`

**交互**
- 长按排序
- 左滑删除
- 批量刷新

### 4.4 资讯页（News）

**布局**
- Tab：快讯 / 公告 / 专题 / 异动
- 列表：新闻卡片（标题、来源、时间、相关标的）
- 详情：WebView 或原生渲染

**组件**
- `NewsTabBar`
- `NewsCard`
- `NewsDetailPage`

### 4.5 我的页（Profile）

**布局**
- 用户信息（可选）
- API Key 配置
- 主题切换
- 缓存管理
- 导出任务
- 关于

**组件**
- `SettingsSection`
- `ApiKeyInput`
- `ThemeSwitch`
- `CacheManager`
- `ExportTaskList`

### 4.6 标的详情页（Instrument Detail）

**布局**
- 顶部：价格、涨跌、成交量
- K 线图（可切换周期/图形/复权；高 300，价格区 : 成交量副图 = 4 : 1；趋势图不叠加成交量）
- 近期数据（最近 10 个交易日，卡片内滚动；「查看全部」进独立「最近日 K」页）
- 财报卡片
- 估值卡片
- 相关资讯

**组件**
- `QuoteHeader`
- `KLineChart`
- `FinancialCard`
- `ValuationCard`
- `RelatedNewsList`

### 4.7 基金详情页（Fund Detail）

**布局**
- 顶部：净值、累计净值
- 净值曲线
- 持仓列表
- 经理与公司
- QDII 额度

**组件**
- `FundNavHeader`
- `NavChart`
- `HoldingList`
- `ManagerCard`

---

## 5. 组件规格

### 5.1 InstrumentCard
- 高度：`AppSpacing.xxxl`
- 圆角：`AppRadius.lg`
- 内边距：`AppSpacing.md`
- 布局：Row（名称/代码 + 价格/涨跌）
- 颜色：涨跌用 `green`/`red`

### 5.2 KLineChart
- 高度：`240`（非标，需注释）
- 圆角：`AppRadius.lg`
- 背景：`panel2`
- 网格：`line` 低透明
- K 线：涨 `green`，跌 `red`
- 指标：`sky`/`amber`

### 5.3 FinancialTable
- 行高：`AppSpacing.xl`
- 表头：`panel2`
- 斑马纹：`bg`/`panel`
- 文本：`text`/`muted`

### 5.4 EmptyState
- 图标：`AppSpacing.xxxl`
- 文本：`muted`
- 按钮：`brand`

### 5.5 ErrorState
- 图标：`red`
- 文本：`text`
- 重试按钮：`brand`

---

## 6. 状态与交互

### 6.1 选项与按钮的统一约定

- **选项型选择一律居中弹框**（`showOptionSheet` → `Dialog`，圆角 `AppRadius.lg`，最大宽 340、最大高 70%），不再用底部弹层或按钮组；当前值由 `OptionField`（标签 + 值 + chevron）展示。适用：主题、K 线周期范围/复权、自选分组、公告序号输入。
- **一级频道用 `TabBar`，二级筛选用 `AppFilterChip`**：资讯的「快讯/热门深度专题」、指数总览的板块、基金详情的页签用 TabBar（带 1px 分隔线）；栏目、周期、周期范围等二级筛选才用 `AppFilterChip`（胶囊、选中 brandSoft 底 + brand 描边 + w600），避免 ChoiceChip 与自绘 InkWell 混用。
- **TabBar 外观只有一处来源**：`app_theme.dart` 的 `tabBarTheme`（下划线 `indicatorSize: label`、2px `brand`、15/w600、1px `line` 分隔）。页面只传 `controller` / `tabs` / `onTap`，不得再自绘 `labelColor` / `indicatorColor` / `indicatorSize`；确需差异（如无分隔线）只在实例上显式覆盖单个参数。
- **详情页 AppBar 收紧标题间距**：带返回键的页面统一 `titleSpacing: 0`，标题紧贴返回键；根页面（资讯）保留默认间距。
- **首屏加载统一 `LoadingView(message)`**：小号进度圈 + 一句说明（如「正在加载行情…」）；有旧数据时不用整页加载态，交给下拉刷新/局部进度条。
- **按钮按场景分三级**（`lib/shared/widgets/app_button.dart` 的 `AppButton`）：
  1. 主操作 `AppButtonVariant.primary`（Filled）：每屏/每卡最多一个，用于提交/运行/确认；高 44，表单底部用 `expanded: true` 通栏（引导、令牌编辑、回测、仓单查询）。
  2. 次操作 `AppButtonVariant.secondary`（Outlined）：行内并列（导出/清空/重试/测试连接/立即构建），高 40、宽随内容。
  3. 轻操作 `AppButtonVariant.text`（TextButton）：卡头 trailing 与行内跳转（更换/查看全部），高 32。
- 主题只给最小高度与内边距（`minimumSize: Size(0, 44/40/32)`），**不再固定 88 宽、不再强制统一 15px 字号**；需要通栏必须显式声明，避免按钮意外撑满。
- `loading: true` 时按钮自带 16px 进度并禁用点击，页面不再手写 spinner。
- **弹窗统一 `AppDialog` / `showAppConfirmDialog`**（`lib/shared/widgets/app_dialog.dart`）：panel 底、`AppRadius.lg`、最大宽 340 / 高 70%、标题 16/w600、操作为 `AppButton`；删除、清空等二次确认一律 `showAppConfirmDialog`，不再自绘 `AlertDialog` / `SimpleDialog`。
- **底部弹层统一 `showAppSheet`**（`lib/shared/widgets/app_sheet.dart`）：panel 底、`AppRadius.sheetTop` 圆角、拖拽条、`useSafeArea`、键盘避让、最大高 86%、遮罩 `palette.overlay`；正文的内边距与 SafeArea 由各弹层保留，避免组件与旧内边距叠加。
- **轻反馈统一 `showAppNotice`**（`lib/shared/widgets/top_toast.dart`）：顶部滑入、成功勾 / 失败警告、两行内自动省略；仅「撤销」「多行路径」这类需要操作或完整文本的场景保留 SnackBar。

### 6.1 加载
- Skeleton：`panel2` 骨架
- 动画：`AppMotion.standard`

### 6.2 空状态
- 文案 + 图标 + 引导按钮

### 6.3 错误状态
- 文案 + 重试按钮
- 网络错误显示离线提示

### 6.4 离线状态
- 顶部横幅：`amber`
- 数据标注“缓存（时间）”

### 6.5 交互反馈
- 按钮：`AppMotion.short`
- 列表：下拉刷新
- 长按：排序/删除

---

## 7. 响应式与断点

### 7.1 断点
- 小屏（<600）：单栏
- 中屏（600-1024）：双栏
- 大屏（>1024）：三栏

### 7.2 实现
- 使用 `LayoutBuilder`
- 禁止 `MediaQuery.size.width` 做断点

---

## 8. 暗色模式

- 所有颜色走 `AppPalette`
- 禁止 `isDark ? a : b`
- 图表颜色自动适配

---

## 9. 动效规范

- 页面切换：`AppMotion.standard`
- 卡片展开：`AppMotion.mid`
- 按钮反馈：`AppMotion.short`
- 图表动画：`AppMotion.long`
- 禁止 bounce/elastic

---

## 10. 可访问性（基础）

- 字号缩放支持
- 颜色对比 ≥ 4.5:1
- 可点击区域 ≥ 48x48
- 屏幕阅读器标签

---

## 11. UI 验收清单

- [ ] 无魔法数字/色值
- [ ] 所有间距/圆角走 Token
- [ ] 布局使用 Row/Column/Wrap
- [ ] 响应式使用 LayoutBuilder
- [ ] 暗色模式完整
- [ ] 状态组件齐全
- [ ] 交互反馈明确

---

## 12. Android 专属 UI

- 系统返回键
- 分享菜单
- 通知样式
- 深色模式跟随系统

---

## 13. 后续扩展

- 小组件（Widget）
- 多窗口（桌面）
- 手势自定义
