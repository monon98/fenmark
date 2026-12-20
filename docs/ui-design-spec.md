# Fenmark UI 设计规范（v3 · 现状对齐版）

> 定位：本文描述**当前代码已实现**的 UI 事实与约定。规划中的能力显式标注「🧭 规划」，实现中的例外标注「⚠️ 例外」。
> 原则：本文与代码不一致时以代码为准，并立即修订本文；所有引用的组件类名都必须能在 `lib/` 中检索到。
> 上一版（2026-12-04）为「目标态规格」，其废弃项见附录 A。本次按 2026-12-14 全量 UI 审计重写，2026-12-15 随设置页布局优化同步 §4.10 与 §2.1，晚些随资讯页优化同步 §2.8 与 §4.4；2026-12-16 晚全站页面正文接入 MaxContentWidth（UI-13）；2026-12-17 凌晨补齐宽屏 Rail 导航与自选双栏（UI-17，§2.8/§4.3/§7/§9）。

## 0 阅读方式

- 记号：✅ 现状、🧭 规划、⚠️ 例外。
- 引用：`文件:行`；尺寸单位默认逻辑像素（dp）。
- 修订记录：2026-12-19 中文选项单行与两端对齐、设置主题色改弹窗、市场展示设置去多余缩进、全屏 K 线左侧竖向配置栏 + 右侧图表、指标长按单项配置；2026-12-15 资讯页：内容限宽、保留旧列表细进度条、回顶、错误重试、置顶标签；2026-12-15 同步设置页 8 组布局、行内主题色点、dangerText token；2026-12-14 v3 按代码重写（4 Tab、真实页面、真实组件清单）；2026-12-11 v2 增补选项/信息行与三统一组件；2026-12-16 UI-13 全站页面正文接入 MaxContentWidth（宽屏 720 居中、AppBar 满宽）。

---

## 1 设计原则与产品约束

1. **四个 Tab**：市场 / 自选 / 资讯 / 设置（[app_shell.dart:28](../lib/app/app_shell.dart#L28)）。无底部第五 Tab，无「首页」「我的」；账号与 Key 配置在「设置」内。
2. **信息密度优先**：行情类页面优先展示数值，不放大留白；列表行高固定、数值右对齐。
3. **图表优先**：K 线、净值、业绩曲线是详情页主内容，控制项收进弹层/全屏左侧竖向配置栏。
4. **状态明确**：每个异步区块必须有加载 / 空 / 错误三态（§6），不允许静默空白。
5. **暗色优先**：所有颜色取自 Token，浅/深两套主题同一结构；默认 `ThemeMode.system`（[app.dart:39](../lib/app/app.dart#L39)）。
6. **涨跌语义**：红涨绿跌（A 股口径）；涨跌色只用于涨跌/收益率，回撤等中性指标用 `muted/text`；颜色之外必须有符号或文案（无障碍）。
7. **第三方数据边界**：无系统分享面板（U-19）；导出与截图保存由系统保存框选择目录与文件名（设置 → 数据管理 / 分享弹层）。
8. **规划项不入正文**：未实现的设计只放附录 A 或标 🧭，避免把愿景当验收标准。

---

## 2 Design Tokens（`lib/shared/tokens/`）

### 2.1 颜色（`app_palette.dart`）

| Token | 用途 |
| --- | --- |
| `bg` / `panel` / `panel2` | 页面底 / 卡片 / 卡片内嵌块 |
| `line` / `lineSoft` | 分割线 / 弱分割 |
| `text` / `textSecondary` / `muted` | 主文本 / 次要 / 说明与占位 |
| `brand` / `brandSoft` | 品牌色 / 品牌底 |
| `up` / `down` / `flat` | 涨 / 跌 / 平 |
| `warning` / `info` | 警示 / 信息 |
| `danger` / `dangerText` | 失败/危险操作底色 / 失败文字（独立 token，浅深均 ≥4.5:1） |
| `chartSeries[4]` | 图表多序列（紫 / 青 / 橙 / 玫红） |
| `chartGrid` | 图表网格与零轴（浅 `#C0C8D5` / 深 `#3A4457`；浅深均 ≥1.5:1 且弱于 `muted`，不抢序列） |
| `shadowSm/Md/Lg`、`placeholder` | 阴影 / 骨架 |

规则：
- 业务代码禁止 `Colors.*` 调色板色与硬编码 hex；`lib/` 内现仅 3 处 `Colors` 白/黑/透明例外。
- 涨跌统一走 `signColor`（`lib/shared/`），回撤列保持中性色（`palette.text/muted`）。
- 主题色六档 `AppAccent`（在 `app_palette.dart`），设置页「主题色」用 `OptionField` 居中弹窗选择（带色点，选中即生效）。

**对比度（浅色面板，已测）**：`text` 10.9、`textSecondary` 7.7、`muted` 5.6、`brand` 5.1、`up` 4.3、`down` 3.0 ⚠️、`warning` 4.0 ⚠️。深色全部 ≥ 5.3。
⚠️ 例外：浅色 `down` 3.0 仅用于 ≥14sp、`w600` 的涨跌数字或带底色胶囊；小字号正文禁用，改用 `up/down` 的加深 Text 变体。守护测试：[palette_contrast_test.dart](../test/shared/tokens/palette_contrast_test.dart)；图表对比度守护：[chart_contrast_test.dart](../test/shared/tokens/chart_contrast_test.dart)（暗色/浅色）：轴标签 `muted` 在 `panel`/`bg` ≥4.5、`chartGrid` ≥1.5 且对比度弱于 `muted`、`chartSeries` 与 `up/down` 图形色 ≥3.0。
筛选 / 频道 / 热榜的选中胶囊使用实心 `brand` 底 + `Theme.colorScheme.onPrimary` 高对比文字，未选保持 `panel2` 底 + `textSecondary`；浅色 / 深色选中态与点击由 `app_filter_chip_test.dart` 守护，不再用 `brandSoft` 作选中底。

### 2.2 间距（`app_spacing.dart`）

`xs 4 / sm 8 / md 12 / lg 16 / xl 24 / xxl 32 / xxxl 40`；页面水平边距 `page = lg`；列表项最小触控 `tapTarget = 48`（`AppButton` 视觉高度 44/40/32，由主题 `tapTargetSize: padded` + `VisualDensity.standard` 补足 48×48 点击区，见 §8）。

### 2.3 圆角（`app_radius.dart`）

`sm 8 / md 12 / lg 16 / xl 20 / pill 999`。卡片 `lgAll`，输入框/小块 `mdAll`，按钮与胶囊 `pill`。

### 2.4 动效（`app_motion.dart`）

`short 120ms / standard 200ms / mid 280ms / long 400ms / stagger 40ms`；只允许 ease-out 系曲线，禁止 bounce/elastic。页面切换、主题切换用 `standard`，底部弹层 `mid`，图表重绘 `long`。

列表项进入统一用 `StaggeredEntry`（`shared/widgets/staggered_entry.dart`）：淡入 + 轻微上移，按 `index` 以 `stagger` 错峰，最多累计 8 项；系统关闭动画（`disableAnimations`）时直接呈现。当前接入：资讯热门/快讯列表、搜索结果、市场热门入口宫格与「更多市场数据」入口行。

### 2.5 阴影（`app_shadow.dart`）

`AppShadow.card / floating / sheetTop`，颜色取 `palette.shadow*`；禁止业务代码手写 `BoxShadow` 常量。

### 2.6 排版

| 层级 | 字号 / 字重 | 用途 |
| --- | --- | --- |
| display | 20–24 / w700 | 详情页主数值（价格、净值） |
| title | 18 / w700 | 页面卡片主标题 |
| sheetTitle | 18 / w600 | 底部弹层标题（`AppSheetTitle`），必须大于正文 16 与列表主文本 14 |
| section | 16 / w600 | 区块标题（`SectionCard.title`） |
| sectionLabel | 14 / w600 | 分组小标题（`SectionLabel`），不弱于正文且上 lg / 下 xs |
| body | 14 / w400–500 | 正文、列表值 |
| label | 13 / w400 | 信息行标签、选项字段名 |
| caption | 12 / w400–500 | 辅助说明、日期 |
| micro | 10–11 / w500 | 图表标注、胶囊角标 |

- 信息行：标签 13 次要色 + 值 14 主色（`InfoRow`）。
- 选项字段：名称 13（在框外，不带边框），值 14 w500 放 `panel2` 描边框内（`OptionField`）。
- 数值用等宽数字（`Fmt` 输出），禁止手动补零。

- 样式集中 `AppTextStyles`（`lib/shared/tokens/app_text_styles.dart`，经 `tokens.dart` 导出）：九级 `TextStyle`（display/title/sheetTitle/section/sectionLabel/body/label/caption/micro）与 `*Size` 尺寸常量；共享组件、市场/设置标题、基金表格、财务三表、近期 K 线行已改用 Token，业务页面禁止新增字号字面量，残留按 UI-03 记录逐步迁移。

### 2.7 图标

16 / 18 / 20 / 24 四档；`IconButton` 必须有 `tooltip`（语义化）；涨跌箭头只在胶囊/图表内使用，不与文字重复。

### 2.8 内容宽度（`app_layout.dart`）

`AppLayout.maxContentWidth = 720`：宽屏（桌面/平板）下列表与详情正文用 `MaxContentWidth`（`Center` + `ConstrainedBox(maxWidth: 720)` + `SizedBox.expand`）居中封顶；窄屏不生效。当前接入：全站页面 `Scaffold.body`（资讯页两个子页、资讯详情正文与加载态、市场/详情/基金/自选/设置/搜索/新股/指数/竞价等），AppBar 保持满宽；例外：全屏 K 线 `kline_fullscreen_page.dart`、启动页 `splash_page.dart` 与壳层 `app_shell.dart`（子页各自限宽）。

宽屏断点（`AppLayout`）：`railBreakpoint = 840`——壳层宽度 ≥840 时主导航由底部 `NavigationBar` 切换为左侧 `NavigationRail`（四项标签常显）；`dualPaneBreakpoint = 1024` 与 `watchlistPaneWidth = 360`——自选页宽度 ≥1024 时为左列表 + 右详情双栏（§4.3），窄屏保持路由跳转。

### 2.9 顶栏与页面标签高度（`app_layout.dart`）

`AppLayout.appBarHeight = 44`、`AppLayout.tabBarHeight = 44`：全站 `AppBar`（`AppBarTheme.toolbarHeight`）与 `TabAppBar` 统一 44，页面顶部 `TabBar`（资讯频道等）44；比 Material 默认 56/48 紧凑，缩短标题与下方标签/首屏内容的视觉间距。页面首屏顶部内边距统一 `AppSpacing.sm`(8)（市场 / 设置 / 自选 / 资讯列表）。

---

## 3 通用组件（真实类名）

| 组件 | 位置 | 约定 |
| --- | --- | --- |
| `TabAppBar` | `lib/app/app_shell.dart:52` | 标题 + 可选搜索入口；高 `AppLayout.appBarHeight`(44)；禁止再放「更多」 |
| `SectionCard` / `SectionActionButton` | `state_views.dart` | 卡片统一：`panel` 底 + `lgAll` 圆角 + `panel` 内 padding `lg`；标题行走 `AppTitleRow`，trailing 只放文字按钮或受约束的小控件 |
| `AppTitleRow` | `state_views.dart` | 标题 + 可选右侧操作；右侧最多占可用宽度 42%，标题占剩余宽度可换行；trailing 为 `Row` 时内部文字需 `Flexible`，避免窄屏溢出 |
| `AppButtonWrap` | `app_button.dart` | 按钮组横向 `Wrap`，间距 `AppSpacing.sm`、行距 `AppSpacing.sm`；用于弹窗操作与数据管理按钮，避免固定 `Row` 在窄屏/大字号下溢出 |
| `SectionLabel` | `lib/shared/widgets/section_label.dart` | 分组小标题：14/w600、`textSecondary`、上 `AppSpacing.lg` / 下 `AppSpacing.xs`；用于「更多市场数据」三组标题 |
| `AppTextStyles` | `lib/shared/tokens/app_text_styles.dart` | 字号/字重/尺寸 Token 唯一来源（§2.6）；新代码禁止写 fontSize 字面量 |
| `CollapsibleCard` | `lib/shared/widgets/state_views.dart` | `SectionCard` 的可折叠版：点击标题行收起/展开，收起时隐藏 trailing 与内容并显示 chevron；`onToggle == null` 时等同普通 `SectionCard`；点击区 ≥ `AppSpacing.tapTarget`（48） |
| `StaggeredEntry` | `lib/shared/widgets/staggered_entry.dart` | 列表项进入动效：淡入 + 轻微上移，按 `index` 以 `AppMotion.stagger`（40ms）错峰、最多累计 8 项；`disableAnimations` 时直接呈现；用于资讯列表、搜索结果与市场入口 |
| `AutoRefreshMixin` | `lib/shared/widgets/auto_refresh.dart` | 页面级定时刷新混入：交易时段按 `AppConfig.quoteAutoRefreshInterval`（10 秒）调用 `onAutoRefresh`，仅 `TickerMode` 可见且应用前台时运行，后台/不可见停表；可用 `autoRefreshNow` 注入时间源供测试 |
| `OptionField` | `option_sheet.dart` | 名称与内容分离：始终左右布局并两端对齐（值框贴行尾）；值必须带描边框且可换行，不单行截断；取值最多占行宽 62%，保证中文标签与取值同一行 |
| `InfoRow` | `quote_widgets.dart` | 标签左、值右对齐并按内容自适应；长文本换行不省略 |
| `QuoteRow` / `ChangeBadge` | `quote_widgets.dart` | 行情行固定布局：名称/代码 + 价 + 涨跌胶囊 |
| `AppButton` | `app_button.dart` | 三级：primary 每屏≤1、secondary 行内、text 卡头；`loading` 时禁用并显示 `AppSpinner`；主题统一 `tapTargetSize: padded` + `VisualDensity.standard`，视觉高度 44/40/32、点击区 ≥48×48；有界宽度下标签可收缩换行 |
| `AppTabBar` | `shared/widgets/app_tab_bar.dart` | 页面级 TabBar 唯一封装：≤4 项等分铺满；5–6 项铺满并收紧左右内边距（320 宽不溢出）；>6 项左对齐可滚动；标签 `FittedBox` 缩放不省略、不淡出 |
| `AppFilterChip` | `app_filter_chip.dart` | 筛选/分段唯一胶囊实现（标签+选中态），禁止 `FilterChip/ActionChip`；选中为实心 `brand` 底、`colorScheme.onPrimary` 文字、`w600`，未选为 `panel2` 底 + `textSecondary`；标签文字保持居中（等宽铺满拉伸胶囊时仍居中），支持紧凑 `horizontalPadding` |
| `MaxContentWidth` | `shared/widgets/max_content_width.dart` | 宽屏正文限宽（`AppLayout.maxContentWidth = 720`），包在滚动区外层 |
| `AppSearchField` | `app_search_field.dart` | 搜索框唯一实现（防抖、清除、返回键） |
| `EmptyIllustration` | `empty_illustration.dart` | 空态插图（CustomPainter，无网络依赖） |
| `SkeletonBox` / `SkeletonDetail` | `skeleton.dart` | 首屏骨架；列表翻页用 `AppSpinner`，不重复骨架 |
| `AppSpinner` / `LoadingView` / `ErrorView` / `EmptyView` / `InfoBanner` | `state_views.dart` | 全站唯一定义；错误态带 `AppError` 文案映射 + 重试；说明/告警统一 `InfoBanner`（中性 / warning，文字用 `textSecondary` / `warningText`） |
| `AppDialog` / `NameInputDialog` | `app_dialog.dart` / `name_input_dialog.dart` | 确认/输入弹窗唯一实现；按钮宽度跟随文字，底部弹层内例外 |
| `showAppSheet` / `AppSheetTitle` | `app_sheet.dart` | 底部弹层唯一入口；统一 drag handle、内边距、键盘避让；标题行一律用 `AppSheetTitle`（18/w600，可带 12 号副标题与右侧操作），禁止用 `ListTile` / `Text` 自绘弹层标题 |
| `showAppNotice` | `top_toast.dart` | 轻提示唯一入口（顶部 toast）；`SnackBar` 仅 Undo/多行错误等 5 处例外 |
| `showShareSheet` / `shareSummary` / `LongScreenshotSurface` | `lib/shared/share/`、`lib/shared/widgets/long_screenshot_surface.dart` | 分享唯一入口（无系统分享面板，U-19）：弹层复制摘要（`stockShareSummary` / `fundShareSummary` / `newsShareSummary`）与可选的长截图保存；操作项使用零水平缩进、图标置于行尾，使复制 / 保存 / 取消正文与 `AppSheetTitle` 左对齐；行情摘要按上游实际字段补充今开 / 最高 / 最低 / 昨收与成交量 / 成交额，缺失不占位；`LongScreenshotSurface` 为滚动正文的固定行情头 / 当前页签整页内容提供统一背景与拉伸布局，`saveLongWidgetScreenshot` 按块绘制并纵向拼接为 PNG，默认 2 倍、单边不超过 12000px，每次弹系统保存框选择位置 |
| `ThrottledImage` | `throttled_image.dart` | 网络图（头像、新闻图）统一缓存与占位 |
| `TradeDatePicker` | `features/market/presentation/trade_date_picker.dart` | 需要用户选交易日的区块共用（null=自动） |
| `KlineRangeStatsBar` | `kline_chart.dart:1111` | K 线可见区间统计（单行横向滚动，不换行） |

---

## 4 页面规格

> 通用骨架：`Scaffold` + `TabAppBar`（或带返回的 AppBar）+ `SafeArea`；页面左右边距统一 `AppSpacing.page`；卡片间距 `md`。

### 4.1 市场（`/`，`market_page.dart`）

- 结构：大盘指数（3 列卡片 + 卡片下方「全部大盘指数 · 指数总览」细链接）→ 市场数据（热门 4 项 2×2 宫格 + 「更多市场数据」折叠）→ 关于数据（默认收起）。
- 热门入口：涨跌停专题、同花顺热榜、龙虎榜、集合竞价；「更多市场数据」按三组展开：**资金与席位**（异动、期货仓单）、**发行与基金**（新股与募资、QDII 额度）、**工具**（批量对比、基金回测）。
- 更多分组：组标题用 `SectionLabel`（14/w600 次要色，上 `AppSpacing.lg`、下 `AppSpacing.xs`），字号不小于正文、上下留白明显；分组卡片与首页其他卡片同一视觉（`panel` 底 + `line` 描边 + `AppShadow.card`）。
- 标题「大盘指数 / 市场数据」18 号；指数细链接 16 号主题色；卡片内数据时间在标题行右侧、紧挨配置图标（窄屏轻微缩放不换行、不省略）。
- 自动刷新：交易时段每 10 秒刷新一次行情；仅页面可见（`TickerMode`）且应用前台时运行，后台/不可见自动停表；「仅 Wi-Fi 刷新」只拦截下拉与手动刷新，不限制自动刷新。
- 状态：指数加载失败用区块级 `ErrorView`（保留入口）；「关于数据」默认收起，点开展示缓存与免责说明。
- 入口项：图标 40 圆角 `md` + 标题 14 + 副标题 12 次要色 + 右侧 chevron；每项可点击整行。

### 4.2 指数与板块

- 大盘指数页：涨跌排序网格 + 状态文案；板块列表行含板块名、涨跌幅、领涨股。
- 板块详情复用个股详情骨架（除交易类操作）；指数详情隐藏复权/周期以外不支持的项，K 线标注「无复权」（U-2）。
- 自动刷新：指数总览四 Tab 与成分股行情在交易时段每 10 秒刷新一次；指数总览仅刷新当前板块（`TabBarView` 保活的非当前板块不刷新），成分股仅在页面可见且应用前台时刷新；指数 / 个股详情行情头也每 10 秒刷新（估值 / K 线 / 财务不自动刷新）；失败静默保留旧值；「仅 Wi-Fi 刷新」不限制自动刷新。

### 4.3 自选（`/watchlist`）

- 顶部：`TabAppBar('自选')`，右侧为「调整分组顺序」（组数 ≥2 时出现，进入/退出排序模式）与常驻「管理分组」（弹层：新建分组 / 排序分组 / 重命名当前 / 删除当前，头部用 `AppSheetTitle`）。分组不再用胶囊切换，改为单页纵向长列表平铺全部分组。
- 列表：每组一个可折叠组头（分组名 + 条数 + 箭头，折叠状态持久化到本地设置，长按组头弹出该分组快捷操作）；组内 `QuoteRow` 行高 64；空分组用 `EmptyView('该分组暂无标的')`；置顶项固定在前，拖拽排序不跨置顶边界，排序只改当前组的 `sortOrder` 并保留类别/净值快照。
- 搜索：有自选标的时顶栏提供搜索入口（`AppSearchField`，自动聚焦）；按名称或代码（大小写不敏感）跨分组过滤并强制展开匹配分组，顶部显示「匹配 N / 共 M 只」、组头显示匹配数；过滤态隐藏拖拽手柄（避免过滤下标与真实排序错位）、不改写已持久化的分组折叠状态；无匹配显示 `EmptyView('没有匹配的自选')`；清空或关闭搜索后恢复原折叠状态。
- 排序模式：右上角按钮切换为「完成排序」，分组以可拖拽列表纵向排列，拖拽后写回 `watchlist_lists.sort_order`；不足两个分组时按钮隐藏。
- 交互：点行进详情；滑动删除用 `Dismissible` + 顶部 toast「已移出自选 · 撤销」（`showAppNotice` 仅此处保留 Undo）；侧滑只从当前分组移除，撤销恢复原分组、类别、置顶状态与位置并同步分组计数；组内长按拖拽手柄或行拖拽排序。
- 刷新：下拉刷新期间保留旧列表（顶部 2px 进度）；失败时顶部提示「刷新失败，显示上次数据」+「重试」，不整页切错误态；仅首次加载无数据时用 `LoadingView` / `ErrorView`。
- 自动刷新：交易时段每 10 秒刷新一次各分组行情（只刷新 A 股 / 指数 / 场内基金 / 场外基金净值等有行情接口的类型，债券/期货/期权/外汇跳过），在页面可见且应用前台时运行；失败静默保留旧值；「仅 Wi-Fi 刷新」不限制自动刷新。
- 宽屏双栏：视口宽度 ≥1024（`AppLayout.dualPaneBreakpoint`）时左列表固定 360（`AppLayout.watchlistPaneWidth`）、右侧直接显示所选标的详情（基金进 `FundDetailPage`，个股/指数进 `StockDetailPage`，页键 `watchlist-detail-<category>-<thscode>`）；未选中显示引导 `EmptyView('选择标的查看详情')`；点击左侧条目切换右侧详情，选中行加 `brand` 淡底；详情可用 `detailBuilder` 注入（测试）；窄屏仍按原路由跳转。
- 「我的自选」空态：`EmptyIllustration` + 「去搜索添加」主按钮 + 三行引导。

### 4.4 资讯（`/news`）

- 两个 Tab：**快讯 / 热门深度专题**（[news_page.dart:102](../lib/features/news/presentation/news_page.dart#L102)）；顶栏 44 + 频道 TabBar 44（§2.9）；公告列表按个股维度开放（U-9 已关闭），不设独立公告 Tab。
- 内容最大宽度 720（`MaxContentWidth`，§2.8）；两个子页均支持：下拉刷新、首屏失败 `ErrorView` / 空列表 `EmptyView` 外层可下拉刷新、滚动到底自动加载下一页。
- 快讯：时间轴列表（时间 + 标签 + 标题 + 摘要 2 行 + 来源，卡片配图）；顶部六个栏目胶囊 **A 股 / 港股 / 美股 / 期货 / 异动 / 公告**（`AppFilterChip`）——屏宽与字体允许（每项 ≥ `AppSpacing.tapTarget` 且字体缩放 ≤1.1）时等宽铺满一整行，窄屏（如 280/320）或大字体时 `Wrap` 左对齐自动换行，不溢出、不滚动；点击切换栏目重置游标与分页状态、列表回到顶部并保留旧列表，顶部显示 2px 细进度条直到新数据返回。
- 热门深度专题：单流卡片列表（封面/标题/摘要/来源·时间，保留置顶与自定义标签）；置顶标签优先显示 `pinLabel`，否则显示「置顶」；「仅重要」筛选胶囊左对齐，切换时保留旧列表、显示细进度条并回到顶部；点击仅可进入密文快讯（`/news/view`）或 http(s) 链接（`/news/web`，受网络节流限制），其余链接不可点击。
- 已读/收藏（本地 `app_settings`，`news_read_ids` / `news_favorite_ids`，各最多保留最近 300 条）：点击可打开的热门卡片进入正文 / 外链时记录已读，标题淡化并显示「已读」标签；卡片右侧收藏图标切换收藏（不触发打开 / 已读）；「只看收藏」胶囊只展示已加载列表中的收藏条目，无收藏时 `EmptyView`「暂无收藏」并提示点收藏图标；本地写入失败不阻断会话内展示（`NewsMarksStore` / `NewsMarksController`）。
- 分享：详情页顶栏「分享」按钮打开 `showShareSheet`，复制「标题｜链接｜来源」摘要（`newsShareSummary`）并给出「已复制资讯摘要」轻提示；不提供截图。
- 分页与刷新：翻页失败保留现有条目并在列表底部显示「加载更多失败」+「重试」；加载中底部 `AppSpinner`；到底显示「没有更多了」。快讯 60 秒无感增量刷新仅在页面可见（`TickerMode`）且应用前台时运行，后台/不可见自动停表；刷新结果按 `seq/id` 去重前置到列表顶部。

### 4.5 搜索（`/search`）

- `AppSearchField` 自动聚焦；空查询显示历史（可清空）；输入防抖 300ms。
- 空查询：展示最近搜索（本地 `app_settings`，最多 8 条、可清空）与「热门标的」内置清单（A 股 / 指数 / ETF 共 10 个，点击后直接以带交易所后缀的代码检索并写入最近搜索）；无历史时同样展示热门标的。
- 无结果：`EmptyView` 提示无匹配；存在交易所 / 类型筛选时展示「清空筛选」按钮并提示筛选无结果；下方展示「试试这些热门标的」。
- 结果行：名称 + 代码 + 交易所 + 类型胶囊（`typeLabel`，覆盖 10 个 wire 类型）；A 股先于指数、ETF、LOF、REITs、其余。类型标签始终展示，不受是否可点击影响。
- 资产过滤胶囊：全部 / A 股 / 指数 / ETF / LOF / 场外基金 / REITs / 期货 / 商品指数 / 期权 / 外汇（与服务端 10 个 `asset_type` leaf 值一致，不含 `bond`）。
- 点击规则：仅客户端已有详情页的类型可点击并写入最近搜索——A 股 / 指数 → `/stock/:thscode`，基金四类（ETF / LOF / 场外基金 / REITs）→ `/fund/:thscode`；期货 / 商品指数 / 期权 / 外汇行置灰、副标题带「暂无详情页」、不可点击（`Instrument.hasDetailPage`，API 能力见 `api-inventory.md` §6）。

### 4.6 个股详情（`/stock/:thscode`）

- 三个 Tab：**行情 / 资讯 / 基本面**；`TabBarView` 禁用横滑（K 线横向拖动优先，切 Tab 走点击）。
- 行情 Tab 顺序：板块卡（行业/地域/概念）→ 集合竞价（仅 A 股）→ K 线卡（含区间统计）→ 最近日 K → 热榜排名 → 龙虎榜机构 → 异动解读 → 所属板块入口（[stock_detail_page.dart:240](../lib/features/stock_detail/presentation/stock_detail_page.dart#L240)）。
- 折叠：热榜排名 → 龙虎榜机构 → 异动解读三个次要区块默认收起（只显示标题行，点标题行展开/收起，chevron 指示，收起隐藏 trailing 与内容）；展开状态按 `thscode:key` 记在 `stockSectionExpandedProvider`，离开页面（autoDispose）恢复默认收起；顺序不变（[stock_special_sections.dart:17](../lib/features/stock_detail/presentation/stock_special_sections.dart#L17)）。
- K 线卡：默认日 K、不显示复权选择（列表页只做快速浏览）；右上「全屏」双击/按钮进入；支持周期/区间/副图/MA 开关的设置全部在全屏或弹层内完成（§5）。
- 除权除息标记：A 股日 K 命中复权事件（`ex_date_ms`，与基本面「复权事件」同源）时在对应蜡烛下方显示「除」胶囊；tooltip 追加「除权除息：每股派息 / 每股送转」说明，图表语义摘要补充事件数；指数不请求复权事件，周/月 K 等非日 K 不对齐。
- 资讯 Tab：公司新闻 → 公告列表 → 免责提示。\n- 基本面 Tab：资料卡（公司/行业/股本等）→ 估值卡 → 财务指标（按「盈利 / 成长 / 偿债 / 运营」分组，分组标题带品牌色竖条；窄屏单列）。
- 自动刷新：交易时段每 10 秒仅刷新行情头（`StockDetailController.refreshQuotes` 强制绕过快照 TTL）；估值、K 线、财务与龙虎榜 / 热榜不自动刷新；失败保留旧行情。
- 分享：顶栏「分享」按钮（刷新 / 自选前）打开 `showShareSheet`：复制行情摘要（名称、代码、现价、涨跌、数据时间，指数标注指数，`stockShareSummary`；若上游返回再附今开、最高、最低、昨收与成交量、成交额，各占一行、缺失项不占位）或保存当前页签的整页长截图（`LongScreenshotSurface` + `saveLongWidgetScreenshot`，文件名 `fenmark_<thscode>_<名称>_<毫秒时间戳>.png`，弹系统保存框选位置，取消静默返回）；行情未加载时提示稍后重试。弹层的复制 / 保存 / 取消三项正文与弹层标题左对齐、图标在行尾。A 股长图 = 固定行情头 + 当前「行情 / 资讯 / 基本面」页签完整正文，指数长图包含全部正文；均按整页高度绘制（不受当前滚动位置影响），其他页签、顶栏与页签栏导航不入图；默认 2 倍密度，长边超过 12000px 等比缩小，超长正文分段绘制拼接。

### 4.7 基金详情与经理（`/fund/:thscode`、`/fund/:thscode/manager/:id`）

- 五个 Tab：**概览 / 持仓 / 评价 / 财务 / 资料**（[fund_detail_page.dart:96](../lib/features/fund/presentation/fund_detail_page.dart#L96)）。
- 概览：净值头卡（净值/日涨跌/区间收益）→ 业绩走势（区间切换）→ 资产配置 → 行业配置 → 重仓持仓（前 10）→ 分红 → 新闻。
- 持仓：前十持仓/总持仓切换（按占净值比排序）、持仓明细行（名称可点进个股）、多报告期胶囊。
- 财务：利润表 / 资产负债表（多期胶囊 + 冻结首列横向滚动）、分红记录（行点击开弹层，展示权益登记日/派息日）。
- 资料：基本资料（含经理引用列表）、费率（申购/赎回/定投，标准→优惠，`/年` 管理费）与交易规则。
- 经理页：头像/姓名/公司/学历/年化与最大收益 → 投资风格（规模、投资理念、行业偏好）→ 从业经历/重仓资产/获奖 → 业绩（区间切换）。
- 场内基金（`.SH/.SZ`）有 K 线与行情；场外基金（`.OF`）以净值兜底、不请求场内价格（U-21）。
- 场外基金最新净值日期超过 3 个自然月时，头部显示警示条「最新净值已超过 3 个月，数据可能过时」；场内基金有实时行情不显示该提示。
- 自动刷新：场内基金（`.SH/.SZ`）行情头在交易时段每 10 秒刷新（`FundSnapshotController.refreshQuotes`）；场外基金（快照 `null`）不发自动请求；失败保留旧行情。
- 分享：顶栏「分享」按钮（刷新前）打开 `showShareSheet`：复制基金摘要（名称、代码、场内价或最新单位净值、涨跌、净值日期；超过 3 个月标注过时，`fundShareSummary`；场内基金若上游返回再附今开、最高、最低、昨收与成交量、成交额，场外基金净值摘要保持原样）或保存当前页签的整页长截图（文件名 `fenmark_<thscode>_<名称>_<毫秒时间戳>.png`，弹系统保存框选位置，取消静默返回）；长图 = 固定净值头 + 当前「概览 / 持仓 / 评价 / 财务 / 资料」页签完整正文，不受当前滚动位置影响，其他页签与顶栏 / 页签栏导航不入图；默认 2 倍密度、长边超过 12000px 等比缩小，超长正文分段绘制拼接。

### 4.8 批量对比与基金回测

- 批量对比 `/compare`：三个 Tab **A 股 / 指数 / 场内基金**；标的多选 ≤10（到上限提示「已满 10」）；预设区间 + 自定义起止；A 股可选日/周/月线（指数、基金固定日线）；归一化 100 开关；图例为上方颜色胶囊，图内不再重复图例；标的胶囊与图表内图例超过 6 条时默认折叠为前 6 条（胶囊显示「展开全部（N）」/「收起」，图内图例显示「+N 条」/「收起」，两处独立展开）；tooltip 日期 `YYYY-MM-DD`。
- 基金回测 `/fund-backtest` → 选择基金后进入 `/fund/:thscode/backtest`：区间、初始资金、买卖条件（对象或数组，支持多条与卖出）、运行后展示收益指标/交易明细（含交易收益）/收益曲线。

### 4.9 特色数据族（共用约定）

- 页面骨架一律：`TabAppBar(标题)` + `TabBar`（3–5 项，按内容等分或左对齐）+ 筛选行（`AppFilterChip`，左对齐）+ 日期行（`TradeDatePicker`，需要时）+ 列表/网格 + 无限滚动。
- 涨跌停专题 `/limit-up`：统计 / 连板天梯 / 涨停池 / 跌停池 / 炸板池；池子行含封板/炸板时间与换手，行点击开详情弹层；日期选择作用于统计与池子（自动=最近交易日）。
- 龙虎榜 `/dragon-tiger`：全部 / 机构榜 / 游资榜；游资榜为机构分组折叠（营业部名 + 买入额），行点开个股/营业部详情；无游资的日子提示「今日暂无游资数据」。
- 同花顺热榜 `/hot-stocks`：飙升榜 / 热股榜 / 历史排行；日榜/小时榜切换；历史页日期选择；前三名用品牌色排名徽标。个股详情热榜排名走势卡的「30天 / 1年」使用紧凑 `AppFilterChip`（`horizontalPadding: AppSpacing.sm`）并置于不换行 `Row`，`CollapsibleCard.trailingWidthFactor` 调至 0.58，窄屏英文仍保留两枚按钮同行（中文 / 英文标题与窗口名不得拆行）。
- 异动 `/anomaly`：监控中 / 当日解读 / 历史回顾；标签胶囊横向滚动；监控空态说明「暂无严重异动」。
- 集合竞价 `/auction`：基准 / 竞价机会 / 自选快照；机会页按强转弱/弱转强等标签分组，行点开弹层；快照盘前 `data_status=final/live/ready/''` 才算就绪（U-18）。基准与自选快照在交易时段每 10 秒自动刷新：仅当前 Tab（竞价机会 Tab 不刷新），盘前 / 盘后不刷新，失败静默保留旧值；09:25 进入结算后快照切终态并补刷一次。
- 新股与募资 `/new-shares`：A 股申购 / 港股新股 / 基金募集；港股含认购中/待上市/递表记录与发行详情弹层。

### 4.10 设置（`/settings`）

- 分组顺序（9 组）：**账户与连接** → **显示与外观** → **网络与刷新** → **本地缓存** → **本地全量 thscode 索引** → **数据管理** → **软件更新** → **清空与重置** → **关于**。
- 区块头统一 18 号标题（与市场页一致），重点操作放标题行右侧（如「更换 / 去配置」）；设置页不再出现按钮组式设置项。
- 账户与连接：API Key 掩码展示（`Redact.apiKey`：前 3 位 + `****` + 后 4 位）；token 读取中显示「读取中…」并禁用按钮；「测试连接」为行内按钮 + 最近校验时间（持久化 `last_token_check_at`）。
- 显示与外观：主题模式用 `OptionField` 弹框（跟随系统 / 浅色 / 深色）；应用语言用 `OptionField` 弹框（跟随系统 / 简体中文 / English，默认跟随系统、系统非 en 回退 zh，仅影响界面文案）；主题色六档用 `OptionField` 弹框（金融蓝 / 深海青 / 稳健紫 / 暖金 / 石墨 / 玫红，带色点，选中即生效）；三项设置行内标签与取值两端对齐；「国际配色（绿涨红跌）」用统一开关行 `_SettingSwitch`。
- 网络与刷新：仅 Wi-Fi 刷新与网络节流合并一张卡，开关行统一 `_SettingSwitch`。
- 本地缓存：`InfoRow` 展示行情快照条数、K 线根数、数据库占用（SQLite 文件大小）与最近写入；「清除缓存」统一 `showAppNotice` 反馈，分表清除按钮无数据时禁用并带 tooltip。
- 本地全量索引：构建中显示 `LinearProgressIndicator` 进度与「构建中 N% · M 条」；开关行与构建按钮（按钮 loading 与进度同源）同行保留。
- 数据管理：导出 CSV / 导出数据库（每次弹系统保存框选择目录与文件名，说明内容范围）；导入 CSV / 导入数据库（文件选择、校验与覆盖前确认）；导出按钮在空自选 / 导出中禁用，导入中禁用。
- 软件更新：`InfoRow` 展示当前运行时版本（Android 经原生通道读取 versionName / versionCode，格式 `x.y.z (build N)`）；Android 下提供「自动检查更新」开关（默认开）与「检查更新」按钮；发现更新时展示新版本号、安装包大小、可滚动的纯文本更新说明，操作「下载并更新 / 跳过此版本」；下载中显示 `LinearProgressIndicator`、已下载/总大小与百分比，可取消；校验后显示「安装更新」；缺少未知来源权限时展示说明与「去开启权限 / 继续安装」；失败时展示错误与「重试下载 / 重新检查」；非 Android 仅显示版本与「应用内更新目前只支持 Android」说明，不渲染开关/检查按钮。
- 清空与重置：清空自选独立为危险区（失败色文字按钮 + 二次确认）。
- 关于：提供方 / App / 免责声明常显（版本移入「软件更新」）；「开发者信息与缓存口径」默认折叠（接口地址、行情/K 线缓存、技术栈、隐私）。
- 行样式：只读信息用 `InfoRow`；可选项用 `OptionField`（名称框外、值带框）；开关用 `_SettingSwitch`；失败/警示文字用 `palette.dangerText`（独立 token，满足对比度）。

### 4.11 全屏 K 线（`/stock/:thscode/kline`）

- 进入即横屏（`SystemChrome.setPreferredOrientations`），退出先恢复竖屏再 pop（避免列表页先渲染）。
- 自适应布局：所有视口统一左侧竖向配置栏 + 右侧图表。配置栏宽 108–112（按视口宽度 14% 伸缩并夹在上下限内，宽屏不再扩张挤压图表），顶部为 40dp 高的「配置」标题与 32dp 紧凑退出图标按钮，周期 / 范围 / 主图指标 / 副图 /「指标」/ 复权自上而下竖排；「指标」按钮只带一个行首 `Icons.add_rounded` 图标与文字，不再把加号写进文案。侧栏滚动区、取值框与选项行使用紧凑内边距和间距，选项行最小高度 40dp。窄屏仍保留左栏，高度不足时配置项在栏内纵向滚动，标题与取值做省略保护不产生布局溢出。右侧 K 线图占满剩余宽高，主图自适应高度；底部区间统计单行横向滚动。
- 键盘与矮屏：全屏 `Scaffold` 禁止随键盘收缩（`resizeToAvoidBottomInset: false`），编辑参数时底层主图 / 副图尺寸和位置不变；键盘避让完全交给弹出的编辑层。指标管理底部弹层外框允许占满屏幕，正文高度限制为 `min(86% 视口高度 - 拖拽柄高度, 视口高度 - 键盘高度 - 拖拽柄高度)`，标题与关闭按钮固定、正文可滚动；长按参数弹窗沿用 `Dialog` + `AppDialog` 避让键盘与内部滚动，输入框和保存按钮在键盘上方可达。
- 周线概览：日 K 且 ≥10 根、视口高度 ≥ 420（`kKlineFullscreenWeeklyMinHeight`）时显示在图表下方；点选/拖动某周聚焦主图窗口并高亮该周，捏合缩放清除高亮。
- tooltip：日期、OHLC、涨跌幅、成交量/额；十字线长按拖动；双击返回。
- 指标设置持久化（v2 独立 key）：主图单选（MA / EMA / BOLL / 无，MA 整套周期统一显示）、副图有序多选（最多 2 个）及各指标参数；旧 v1 参数自动迁移，旧 v2 遗留的逐线可见字段宽容忽略且不再写回。列表紧凑图固定 MA + 成交量，不跟随 v2 的主图 / 副图选择。
- 指标交互：主图与副图选项保留选中态。主图选中时侧栏只显示一行同名按钮（MA / EMA / BOLL）：单击关闭主图叠加，长按打开整套参数弹窗；MA 编辑 1–4 条周期（2–250 且不重复），全部已配置周期始终绘制，不再逐条占行或逐线开关；EMA / BOLL 编辑自身参数。已启用副图单击关闭、长按编辑完整参数。侧栏「指标」打开管理弹层：主图单选、副图有序多选（超 2 个提示）、每行显示名称 + 本地化指标释义 + 当前参数摘要、行内参数合法即保存 / 非法报错不保存、恢复默认重置整套布局与参数、保存失败回滚。长按参数弹窗采用 `AppDialog(keyboardCompact: true)` 紧凑外框与内边距，多字段可自动并排或单列，键盘弹起时底层图表不变形、输入框与保存按钮仍在键盘上方可达。默认 MA5/10/20 + 成交量。

---

## 5 图表规范

| 图表 | 规格 |
| --- | --- |
| K 线主图 | 内嵌紧凑图高 300（`kKlineChartHeight`），固定 MA5/10/20 + 成交量；全屏主图权重 4，可在 MA / EMA / BOLL / 无之间单选，主图 y 轴纳入可见叠加线，完整历史不足所需根数时不绘制叠加线且图例显示 `--`；蜡烛间距 3px、涨跌用 `up/down`、空数据不画轴 |
| K 线副图 / 通用指标窗格 | 全屏可从成交量、MACD、KDJ、RSI、WR、ATR、OBV、DMI、CCI、BIAS、ROC、TRIX、PSY 中有序选 0–2 个；0 个时主图占满，空间充足时 1 个为 4:1、2 个为 4:1:1；矮屏按保底高度分配（`kKlineManagedPaneMinPlotHeight = 72`，双副图时 `kKlineManagedPriceMinPlotHeight = 96`），为副图预留可读绘图区、主图仍占最大区域，预算极紧时先保主图；线 / 柱、参考线、固定 0–100（RSI/WR/PSY）、至少 0–100 并容纳 J 越界（KDJ）、零轴 / 自动量程；顶部紧凑图例显示所选值，预热不足时显示「需至少 N 根 K 线」占位 |
| 区间统计 | 可见窗口的涨跌幅、最高/最低、振幅、成交量/额、交易日数；随缩放/平移更新 |
| 周线概览 | 全屏底部迷你周线（近 30 周），点击/拖动定位主图窗口 |
| 对比图 | 归一化 100 为默认；基准可多选（默认大盘 3 指数）；无数据序列在图下方给出提示而不是空图 |
| 净值/业绩曲线 | 单调折线 + 渐变填充；区间 chips 切换；tooltip 显示日期 + 数值 + 同类/基准 |
| 排名走势 | 折线（排名越小越靠上）+ 悬停 tooltip「日期 · 第 N 名」；空区间提示「近 N 日未进入热榜」 |
| 空态 | 图表区块统一「暂无数据」小字，不显示坐标轴 |

图表交互：默认支持横向拖动与双指缩放（`PannableKlineChart` 用 3px 提前接受的水平识别器，避免与列表滚动竞争）；禁用整页横滑的详情页优先保证图表手势。

图表无障碍：K 线主图、对比走势图、周线概览、排名走势与基金指标走势提供整图 `Semantics` 摘要（序列/根数/周数/区间或最新值），内部自绘与逐柱/逐线内容用 `ExcludeSemantics` 排除；网格与零轴统一用 `chartGrid`（弱于 `muted`）。

---

## 6 状态与反馈

### 6.1 选项与信息行

- 选项字段：名称与内容分离；内容加描边框；宽度随内容但不省略；标签左、取值贴右两端对齐。K 线中文选项宽屏一行两个，窄屏（每格不足 132dp）或大字体（>1.2×）时单列，英文始终单列，避免标签 / 取值换行。
- 信息行：标签左、值右，值按内容自适应并可换行；数字列右对齐。
- 提示条：说明与弱告警统一 `InfoBanner`（`neutral` / `warning` 两档；`warning` 只用于背景与描边，文字用 `warningText`）；不再自绘 `_HintCard` / `_Hint` / `_StaleHint` / `_TruncatedHint`。

### 6.2 加载

- 首屏：`SkeletonDetail` / `SkeletonIndexGrid`（按页面类型）；局部：`LoadingView`；按钮/翻页：`AppSpinner`（16–20）。
- 禁止裸 `CircularProgressIndicator`（`lib/` 已统一为 `AppSpinner`）。
- 刷新/切筛选保留旧列表：顶部 2px 细进度条表示加载中，不整页切 Loading；失败且无旧数据才整页错误态。

### 6.3 空态

- 组件：`EmptyView(title, description, action)` + `EmptyIllustration`。
- 文案：说明「为什么空」+ 下一步动作；列表底部「没有更多了」用 12 号 `muted`。

### 6.4 错误

- 组件：`ErrorView`（图标 `warning`/`down`，不使用不存在的 `red`）；文案由 `AppError` 映射（网络/鉴权/限流/上游限制/未知）。
- 可重试区块保留重试按钮；不可恢复（如 U-13 `5003`）改成「当前区间不可用，已切换为单日」等可执行提示。
- 列表翻页失败不清空列表，底部显示「加载更多失败」+「重试」；`ErrorView` 与空态外包可下拉刷新的滚动容器。

### 6.5 轻提示与弹层

- 轻提示：`showAppNotice`（顶部 toast，2 秒，最多 2 行）；`SnackBar` 仅 5 处例外（撤销删除、多行导出错误等）。
- 弹窗：`AppDialog`（居中，最多 3 个按钮；按钮宽度跟随文字；底部弹层内按钮除外）。
- 弹层：`showAppSheet`（统一 drag handle / 内边距 / 键盘避让）；标题行一律用 `AppSheetTitle`（18/w600 + 12 号次要色副标题，右侧可放关闭或辅助操作）；操作按钮固定在底部或随内容排列。全站弹层包括管理分组、加自选选组、基金经理/公司/持仓/分红详情、K 线指标与对比基准、日期选择、竞价与涨跌停详情、港股发行详情、批量对比选择等统一使用 `AppSheetTitle`。
- 确认：破坏性操作一律二次确认，主按钮用 `down` 色文字而非整块红底。

### 6.6 撤销与恢复

- 自选删除支持 5 秒内「撤销」（轻提示内动作），恢复后回到原分组末尾。

---

## 7 响应式与适配

- 手机基准 390；**320 宽回归**是硬门槛（设置、详情、龙虎榜、自选、涨跌停、对比、持仓均有 320 盲测）。
- 窄屏优先级：先换行（标题/指标胶囊），再缩放（`FittedBox` 只用于数值），最后省略（仅路径类文本）。
- 表格类（财务报表 / 基金收益表）：冻结首列 + 横向滚动；同一表多行横向滚动同步；英文长文案下首列与单元格设最小宽度，表头可换行。
- Tab 规则：所有页面 TabBar 统一用 `AppTabBar`（`lib/shared/widgets/app_tab_bar.dart`）：≤4 项等分铺满；5–6 项铺满并收紧左右内边距（`sm` 外距 / `xs` 标签距，320 宽不溢出）；>6 项 `isScrollable` + 左对齐滚动；标签最多 6 字，超出自动缩字号（`FittedBox.scaleDown`），不省略成「…」、不淡出；页面不再单独覆盖 `labelPadding` / `padding` / `isScrollable`。
- 宽屏（桌面/平板）：页面正文统一按 `AppLayout.maxContentWidth`（720）居中封顶（`MaxContentWidth` 包在各页面 `Scaffold.body`，AppBar 保持满宽；例外：`kline_fullscreen_page.dart`、`splash_page.dart`、`app_shell.dart`），图表高度可提升；不新增第五 Tab。
- 宽屏壳层与双栏：宽度 ≥840（`AppLayout.railBreakpoint`）时主导航由底部 `NavigationBar` 切为左侧 `NavigationRail`（四项标签常显、品牌淡底选中指示）；自选页 ≥1024（`AppLayout.dualPaneBreakpoint`）为左列表 360 + 右详情双栏（§4.3）；其余页面仍按 `MaxContentWidth` 限宽。
- 字体缩放：关键行（报价、选项卡）用 `maxLines: 1 + FittedBox` 或固定行高 + 换行；禁止在 `OptionField`/`InfoRow` 内用省略号截断名称。
- 英文界面：320dp / 1.3× 长文案不溢出——`InfoRow`、基金经理风格行在宽 <280 或字体 >1.2× 时上下排；`AppButton` 有界宽度时标签可收缩换行，Row 内无界场景不强制 flex；`OptionField` 取值区可收缩换行；`AppTitleRow` 统一卡片/区块标题行并限制右侧操作宽度，`CollapsibleCard` trailing 的 `Row` 内部文字用 `Flexible`，`AppButtonWrap` 让弹窗与数据管理按钮组换行；市场卡片文案、集合竞价金额、基金详情进度标签、涨跌停池加载提示、热榜筛选/排名行可换行；`AppTabBar` 按标签测量宽度，最小缩至 0.85 后改为滚动；设置说明行高 1.6；宽屏 `NavigationRail` minWidth 88。

---

## 8 无障碍

- 颜色对比：见 §2.1；新增颜色必须过对比度测试。
- 语义：所有 `IconButton`/图片按钮提供 `tooltip`；图表提供 `Semantics(label)` 摘要（如「K 线，近 60 个交易日」）。
- 触控：目标 ≥48×48（`AppSpacing.tapTarget`）；`AppButton` 视觉高度 44/40/32，主题按钮统一 `tapTargetSize: MaterialTapTargetSize.padded` + `VisualDensity.standard`，桌面与移动端点击区均 ≥48×48（布局高度含点击区为 48）。
- 不只靠颜色：涨跌同时给 +/− 号与「涨/跌」文案；状态标签带文字（「已加载」「失败」）。
- 动态字体：1.3 倍不溢出（主要页面已纳入回归：市场/自选/资讯/设置/搜索/基金详情/批量对比/指数总览/涨跌停专题/新股/集合竞价，320–360 宽；`EmptyView` 空态支持滚动兜底）。

---

## 9 验收清单

- [x] `lib/` 内魔法色 0（`Colors.*` 仅 3 处白/黑/透明例外）
- [x] 浅色/深色对比度测试通过（`test/shared/tokens/palette_contrast_test.dart`）
- [x] 全站 `SnackBar` 收敛至 5 处例外
- [x] 弹窗/弹层/轻提示三统一（`AppDialog` / `showAppSheet` / `showAppNotice`）
- [x] 全站 `showAppSheet` 头部统一 `AppSheetTitle`（18/w600），管理分组、加自选、基金/K 线/竞价/涨跌停/批量对比弹层及回归断言（2026-12-16）
- [x] 全部异步区块具备加载/空/错三态（320 盲测覆盖主要页面）
- [x] 全量测试 717 例通过、`flutter analyze` 0 issue（覆盖率 77.6%，17050/21970，不含生成的 `lib/l10n/generated`；含生成 72.4%，18513/25557）
- [x] 界面对比度与对齐：`AppFilterChip` 选中实心 `brand` + `colorScheme.onPrimary` 浅深主题守护（3 例）；热榜排名走势 30 天 / 1 年在英文 1.3× 窄屏同行；分享弹层选项正文与标题左对齐；个股 / 指数 / 场内基金摘要补开高低收与量额、缺失字段不占位（2026-12-20，新增 / 扩充 4 例回归）
- [x] 国际化 i18n：zh/en 两套 ARB、设置页应用语言切换（跟随系统 / 简体中文 / English）与自选默认分组名 / 搜索热门类型标签本地化（2026-12-17）
- [x] 英文窄屏布局：320dp / 1.3× 下设置、财报、基金详情与经理页、搜索、市场、热榜卡片、详情页 K 线选项（每行一个）、快讯栏目筛选（横向滚动）、共享按钮/选项/信息行/标签栏/卡片标题行/确认弹窗不溢出；日期按语言格式化（2026-12-18，新增 21 例英文布局与格式回归）
- [x] 资讯页 280/320 窄屏胶囊换行、390 等宽铺满与交互回归（2026-12-15，11 例）
- [x] 自选页刷新失败保留、分组管理入口、删除撤销恢复回归（2026-12-16，9 例）
- [x] 自选页改为可折叠分组的长列表 + 分组排序模式（2026-12-16）
- [x] 自选页搜索：名称/代码跨分组过滤、过滤态禁拖拽且不改折叠状态、无结果空态（2026-12-16，新增 2 例回归）
- [x] 搜索空态与无结果补充：最近搜索 + 热门标的（内置 10 个）、筛选无结果可清空筛选、点击热门直接检索并记录（2026-12-16，新增 2 例回归）
- [x] 批量对比图例折叠：标的胶囊与图表内图例 >6 条默认只显示前 6 条，可分别展开/收起（2026-12-16，新增 2 例回归）
- [x] 市场页 / 自选页交易时段 10 秒自动刷新（仅可见 + 前台，自选按支持类型刷新）回归通过（2026-12-16）
- [x] 指数总览 / 指数成分股交易时段 10 秒自动刷新（仅当前板块 / 当前页面）回归通过（2026-12-16）
- [x] 场外基金最新净值超过 3 个自然月显示过时警示条，未超不显示（2026-12-16）
- [x] 个股 / 指数详情行情头与场内基金详情行情头交易时段 10 秒自动刷新回归通过（2026-12-16）
- [x] 集合竞价基准 / 自选快照交易时段 10 秒自动刷新（仅当前 Tab；09:25 后补刷一次）回归通过（2026-12-16）
- [x] 批次 1 UI 基础规范：状态文字 Token 收口（自选星标「已自选」文字 `warningText`、`down/warning` 仅图形/背景）、`AppButton` 48 点击区（含桌面平台）、`AppTabBar` 统一规则并替换全站页面 TabBar、`InfoBanner` 统一提示条并替换自绘提示组件（2026-12-16，新增 7 例回归）
- [x] 字号 Token 收口：`AppTextStyles` 九级样式与尺寸常量、共享组件/卡片标题/信息行/选项字段/基金与财务表格/近期 K 线替换，新增 `app_text_styles_test.dart`（3 例，2026-12-16）
- [x] 个股详情行情 Tab 次要区块可折叠：热榜排名 / 龙虎榜机构 / 异动解读在详情页默认收起，点标题行展开再收起并隐藏 trailing；`CollapsibleCard` 无 `onToggle` 退化为 `SectionCard`（2026-12-16，新增 3 例回归）
- [x] 全屏 K 线左侧竖向配置栏（所有视口，现行宽 108–112 随视口 14%，窄屏保留、矮屏栏内滚动，标题「配置」与退出按钮在栏顶）、右侧图表占满剩余区域、周线概览按高度条件显示、点选聚焦与指标长按 / 管理弹层配置（2026-12-20 多指标扩展：MA / EMA / BOLL 主图单选、最多两个副图、P0/P1 十六指标与 v2 持久化，新增管理弹层与预热占位回归；同日体验修复：双副图保底高度、指标按钮仅单个＋图标、侧栏收窄、禁用底层图表随键盘缩放并修复管理弹层键盘避让，新增布局与键盘回归；随后界面精简：配置栏 14% / 108–112dp，标题与关闭按钮紧凑化，MA 多线合并为单个「MA」入口且全部配置周期统一绘制，长按编辑整套周期，管理列表增加指标释义，参数弹窗采用紧凑键盘避让外框与自适应字段布局）
- [x] 设置页外观两端对齐与主题色弹窗、市场展示设置正文无额外缩进（2026-12-19，新增 / 更新 2 例回归）
- [x] 资讯热门卡已读/收藏：点开记录已读（标题淡化 + 「已读」标签）、卡片收藏切换、「只看收藏」过滤与空收藏提示（2026-12-16，新增 5 例回归）
- [x] 宽屏正文限宽 720 居中：全站页面 `Scaffold.body` 统一接入 `MaxContentWidth`，AppBar 满宽；例外：全屏 K 线、启动页与壳层（2026-12-16，新增 `max_content_width_test.dart` 3 例与批量对比页宽屏回归）
- [x] 暗色图表对比守护：新增 `AppPalette.chartGrid`（浅 `#C0C8D5` / 深 `#3A4457`，≥1.5 且弱于 `muted`），K 线网格/零轴、对比图与基金指标图改用 `chartGrid`；新增 `chart_contrast_test.dart` 3 例守护（2026-12-16）
- [x] 图表无障碍 Semantics：K 线主图（含所选主图指标与副图名称 / 数量）、对比走势图、周线概览、排名走势、基金指标走势提供整图语义摘要并排除内部绘制；新增 4 处 widget 语义断言（2026-12-16）
- [x] 列表项进入 40ms 错峰动效：新增 `StaggeredEntry`（淡入 + 轻微上移，最多累计 8 项，关闭动画直出），接入资讯热门/快讯、搜索结果、市场热门入口宫格与更多入口；新增 3 例 widget 断言（2026-12-16）
- [x] 大字体（1.3×）全页面回归：主要页面 320–360 宽 1.3× 不溢出（市场/自选/资讯/设置/搜索/基金详情/批量对比/指数总览/涨跌停专题/新股/集合竞价，2026-12-16；`test/support/text_scale.dart` 统一 `useTextScale13`）
- [x] 平板/桌面双栏布局：宽屏 ≥840 主导航切换为左侧 `NavigationRail`（窄屏仍为底部 `NavigationBar`）；自选 ≥1024 为左列表（360）+ 右详情双栏，点击左侧标的右侧切换详情（未选中显示引导，基金进基金详情，其余进个股/指数详情；窄屏保持路由跳转）（2026-12-17，新增 5 例回归：壳层 3 + 自选双栏 2）
- [x] 图表 tooltip/区间统计的 widget 断言补全：抽出纯函数 `klineTooltipText` / `compareTooltipData` 供绘制与断言共用，补 K 线 tooltip（日期/涨跌/OHLC/量额与缺字段退化）、区间统计（精确文本/越界夹取/起止相同收窄/涨跌着色/少于 2 根隐藏）与对比图点按选中、tooltip 数据断言（2026-12-17）
- [x] 分享替代：个股 / 指数 / 基金详情与资讯详情顶栏「分享」弹层——复制摘要（行情 / 基金 / 资讯），个股 / 指数 / 基金可保存当前页签整页 PNG 长截图并弹系统保存框选择位置；无系统分享面板（U-19 登记）。2026-12-19 起导出/截图保存统一走系统保存框。2026-12-20 长截图升级为固定行情头 + 当前页签完整正文（含视口外内容），默认 2 倍密度、单边 ≤12000px，超长正文分块绘制纵向拼接；摘要仍为独立复制入口
- [x] K 线除权除息日标记：A 股日 K 命中复权事件显示「除」胶囊，tooltip / 语义摘要含派息送转说明（指数不显示、非日 K 不对齐）（2026-12-17，新增 3 例纯函数/渲染回归）

---

## 10 维护约定

1. 改 UI 必须同步本文：新增组件写进 §3，新增页面写进 §4，新增 Token 写进 §2。
2. 本文引用的类名必须能在 `lib/` grep 到；改名/删除同步修订。
3. 新增「规划」项先放附录 A，实现后再移入正文。
4. 每季度对照代码审计一次（本次审计记录见 §9 与 git 历史）。

---

## 附录 A 已废弃 / 规划中的约定（历史）

> 以下内容来自 2026-12-04 目标态稿，**当前代码未实现**，保留作设计背景，不得作为验收依据。

- 5 Tab（首页/行情/自选/资讯/我的）；首页 4 个大卡；我的页 5 个组件。
- 行情页「A 股/指数/板块/基金/期货」标的 Tab；`MarketTabBar`、`InstrumentListTile`、`FilterSheet`、`PortfolioSummaryCard`。
- 资讯 4 Tab（快讯/公告/专题/异动）；公告独立频道。
- K 线高度 240；指标色 `sky/amber`；`ErrorState` 图标 `red`；全局 48px 触控目标；系统分享面板。
- 组件名 `QuoteHeader`、`FundNavHeader`、`FinancialCard`、`ValuationCard` 等历史命名。
- 原 §6.1 双标题（选项按钮 / 加载）已合并为现 §6.1、§6.2。
