# 功能可实现性分析（同花顺数据 API 调研）

> 调研日期：2026-12-06 · 方法：真实 Key 直连 `https://fuyao.aicubes.cn` 实测 + `docs/api-contract.md` 附录 A / `docs/llms-full.txt` 交叉核对。
> 口径：**实测**=本轮真实调用返回 `code=0` 并确认字段；**未验证**=文档公开但本轮未调用；**受限**=返回 `2004` 端内专用或端点缺失。
> 本文件回答「这些接口能做出什么产品功能」，不替代接口契约（参数以契约 §3 为准）。
> 状态说明（2026-12-19）：本文是功能调研记录；§2.7 已列出后续落地版本，当前功能状态以 [`README.md`](README.md) 能力矩阵为准，§6 只保留仍需复核的项。

## 1. 结论摘要

- 公开 Key 已能覆盖四类完整产品线：**A 股情绪/打板/龙虎榜**、**基金深度**、**期货/期权行情**、**港股 IPO 与全量数据下载**。
- 最划算的新增功能集中在三个方向（每个 1–3 个接口即可成页）：
  1. **市场情绪**：涨停统计 + 连板天梯 + 涨停/跌停/炸板池 + 封板率/晋级率；
  2. **资金与热门**：龙虎榜（全榜/机构榜/游资榜 + 营业部战绩 + 个股机构明细）、热股榜、异动监控；
  3. **基金深度**：净值/区间收益/回撤/持仓历史/资产与行业配置/持有人/经理/诊断/分红/申购状态。
- 真正的硬缺口只有少数：**分时/资金流/筹码/ETF 资金流/期货基本面是端内专用（2004）**、**指数历史 K 线仅日线**、**无 A 股公司资料/一致预期**。

## 2. 已接入 vs 可直接新增

### 2.1 A 股：行情之外的高价值数据（全部公开，已实测）

> **v1 已实现（2026-12-06）**：市场情绪（涨停统计 + 连板天梯）、龙虎榜、热股榜、异动监控、新股日历、集合竞价，入口在市场页「市场数据」，见 `lib/features/market/presentation/special_data_pages.dart`。
>
> **入口整理（2026-12-07）**：市场页入口按「行情与资金 / 发行与募集 / 期货与衍生」分组；新股发行与申购、港股新股、基金募集合并为「新股与募资」入口 `/new-shares`。
>
> **入口重组（2026-12-14）**：热门 4 项（涨跌停专题/同花顺热榜/龙虎榜/集合竞价）改 2×2 宫格，其余入口收进「更多市场数据」折叠（资金与席位 / 发行与基金 / 工具）；基金回测移至「工具」组；指数入口为卡片下方「全部大盘指数 · 指数总览」。

| 能力 | 端点 | 实测结果 | 可做功能 |
|---|---|---|---|
| 龙虎榜榜单 | `special-data/dragon-tiger-list` | ✅ `stock_items` 76 只：`net_value/net_rate/hot_rank/buy_value/sell_value/concept_list/limit_reason/hot_money_net_value`，`board_type=all` | 龙虎榜页：按净买额/热度排序，标签（概念/上榜原因），点击进个股 |
| 个股机构交易 | `special-data/dragon-tiger-stock-institution` | ✅ `org_buy/sell/net_value`、买卖席位数、`buy_departments/sell_departments` | 个股详情「龙虎榜机构」卡 |
| 营业部战绩/历史 | `special-data/dragon-tiger-department-*` | ⚪ 公开（未调） | 游资/营业部档案页（进阶） |
| 涨停统计 | `special-data/limit-up-statistics` | ✅ `seal_rate`、`limit_up_stock_count`、`open_stock_count`、`page_boards[]`（晋级率）、`exact_boards[]` | 市场情绪卡：封板率、涨停数、连板高度、晋级率 |
| 连板天梯 | `special-data/limit-up-ladder` | ✅ `item[30]`，`boards` | 连板梯队图（几进几） |
| 涨停/跌停/炸板池 | `limit-up-pool` / `limit-down-pool` / `limit-break-pool` | 🟡 公开；`limit-up-pool` 用 `date=2026-12-04` 返回 `total=0`，参数（板块/类型）待核实 | 打板复盘列表（需先定参数） |
| 热股榜 | `special-data/hot-stock-list`、`skyrocket-list` | ✅ `rank/heat/rank_change/rank_trend`，`limit` 取 100；热度可能带小数 | 同花顺热榜页（飙升榜/热股榜/历史排行）+ 排名变化箭头 |
| 个股排名走势 | `special-data/hot-stock-rank-trend` | ✅ 近一年日线排名点位，无排名日期跳过 | 个股详情排名折线（30 天/1 年切换） |
| 个股公告列表 | `news/notice/list` | ✅ `thscode` 必填、`classify` 分类、`ctime` 游标分页 | 个股详情「资讯」Tab 公告（4 条 +「查看全部」→ 公告页，分类筛选 + 加载更多 → `notice/detail`） |
| 异动 | `special-data/abnormal-monitor-list` + `special-data/anomaly-analysis-list` + `news/anomaly/analysis` | ✅ 监控列表分页、当日解读、历史资讯（≤30 天） | 统一入口 `/anomaly`：监控 / 当日解读 / 历史回顾；自选页「异动解读」卡可在当前页展开全文；个股详情异动卡支持按标签过滤 |
| 集合竞价 | `auction/snapshot`、`auction/short-term-benchmark`、`special-data/auction-stock-opportunities`、`auction-opportunity-dates` | ✅ 快照完整字段（含 `open_price/turnover/yesterday_ratio/float_market_cap`、`auction_phase/data_status`）+ 风向标基准 + 机会筛选/日期 | 集合竞价页 3 Tab：短线风向标基准（可按日期筛选） / 竞价机会 / 自选快照 |
| 复权因子 | `corporate-actions/adjustment-factors` | ✅ `ex_date_ms/dividend_per_share/per_share_bonus` | 分红送转时间线（个股基本面补充） |
| 新股日历 | `ipo/calendar-list` | ✅ 公开（当天空列表）；`market` + `status` 必填 | 新股与募资页（A 股申购 / 港股新股 / 基金募集） |
| 批量财务（三表） | `financials/*-batch` | ✅ 已记录（`thscodes` ≤10） | 多股财务对比（进阶） |

### 2.2 指数 / 板块

| 能力 | 端点 | 状态 | 可做功能 |
|---|---|---|---|
| 板块目录（4 类） | `catalog/ths-index-list?tag=` | ✅ 已接入 | 指数总览四 Tab |
| 板块成分 | `constituents/ths-stock-list` | ✅ 已接入 | 成分股 |
| 板块快照 / 批量日 K | `prices/snapshot`、`historical-batch` | ✅ 已接入（仅 1d） | 涨幅对比、趋势图 |
| 个股反查板块 | `constituents/ths-index-list-by-stock` | ✅ 已接入 | 所属板块跳转 |
| 板块轮动 | 由目录 + 快照组合 | ✅ 可做（1 次快照 390 码） | 行业/概念/地域涨幅榜、轮动热力图 |
| 新概念（端内） | `baseinfo/new-concepts` | 🟡 端内 | 不可用 |

### 2.3 基金（公开接口非常完整，已抽样实测）

| 能力 | 端点 | 实测 | 可做功能 |
|---|---|---|---|
| 场内基金历史日线 | `fund/market/historical` | ✅ 仅 ETF；LOF/封闭式/REITs 返回 `3004`（批量静默省略）；详情概览「历史日线行情」（最新在上、滚动回补）+ `/fund/:thscode/daily-k` 全量页 | 历史日线行情 |
| 净值走势 | `performance/nav` | ✅ `nav_date/unit_nav/adj_nav`，`range` 8 档、`nav_type` 单位/复权；无场内价格（场外基金无场内行情） | 基金净值曲线；场外基金最新净值超 3 个自然月显示过时提示 |
| 区间收益 | `performance/returns` | ✅ 周/月/季/半年/1/2/3/5 年/今年/成立以来 + 同类均值 + 排名 + 同类总数；最大回撤并入同表第 3 列（首列冻结、横向滑动） | 收益对比表 |
| 回撤 | `performance/drawdowns` | ✅ 各周期回撤 | 风险卡 |
| 持仓（股/债历史） | `portfolio/holdings|stock-history|bond-history` | ✅ 已接入（先取 `*-report-dates` 再按报告期拉；`report_type=quarter|year` 季度/年报切换） | 「历史持仓」：前十大按 `rank` 1–10，其余按持仓占比降序 |
| 资产配置 | `portfolio/asset-allocation` | ✅ 股/债/现金/其他占比 | 配置饼图 |
| 行业配置 | `portfolio/industry-allocation` | ✅ 已接入（最新报告期 Top10） | 行业暴露 |
| 持有人 | `holders/top`、`holders/detail` | ✅ 已接入（全字段 + 合并/独立口径 + 前十大持有人） | 持有人结构 / 前十大持有人 |
| 基金经理 | `managers/detail|performance|experience|investment-style` | ✅ 已接入（档案卡经理姓名进经理页；经理页含性别/学历/头像/雷达对比/行业偏好/业绩区间切换，代表持仓含重仓/从业/获奖） | 经理档案页 |
| 基金诊断 | `diagnostics/detail` | ✅ `dimensions/peer_dimensions/probabilities/ranges/resilience` 全量，子标题分组（五维/同类/上涨概率/盈利区间/韧性） | 诊断评分卡 |
| 历史业绩指标 | `performance/indicators-historical` | ✅ 默认近3月（可切近1月/近1年/近5年）；最新一日三项指标全称数值 + 净值波动（RSI）/趋势强弱（唐奇安通道）/估值百分位（跟踪指数 PE TTM 五年分位）三条归一化折线，点按/拖动显示 tooltip | 评价 Tab |
| 基金公司 | `companies/detail` | ✅ 名称/类型/成立日/基金数/规模（点公司名称底部弹层展示） | 公司页 |
| 基金基本资料 / 经理引用 / 交易与费率 | `profile/detail` | ✅ 顺序：基金公司 → 基金规模 → 成立日期 → 单位净值 → 基金经理引用（任职回报 / 任职天数 / 任职起止，多位经理可弹层切换）→ 交易规则 → 费率；`trade_rule[]`、`rate_info[]`（front→买入时收取、back→后端收费，管理/托管追加 `/年`） | 资料 Tab |
| 财务指标 / 三表 / 分红 | `financials/indicators|income-statements|balance-sheets`、`corporate-actions/dividends` | ✅ 全字段展示（指标可切报告期；三表含期初/期末/发布日；分红含全部日期与税前/税后） | 财务 Tab |
| 分红 | `corporate-actions/dividends` | ✅ 已接入：`dividend_total` 累计汇总、每 10 份税前/税后、进度、发布/登记/除息/派息/再投资/收益基准日 | 财务 Tab |
| 申购状态/基金募集 | `quota/summary|list`、`offerings/list` | ✅ 基金募集已接入（`subscribe`=`active` 当前募集 / `upcoming` 即将募集，仅代码/募集期、无名称）；申购状态未接入 | 申购状态、基金募集 |
| 基金新闻 | `news/article-list` | ✅ 已接入（基金详情资料 Tab「基金资讯」3 条 + 查看全部，全量页 `/fund/:thscode/news` 游标滚动加载） | 基金资讯 |
| 回测 | `backtest/result|indicators` | ✅ 已接入（买入/卖出各支持多条条件；指标说明含 state_rules） | 定投/条件回测（进阶） |

### 2.4 期货（公开，已实测核心链路）

| 能力 | 端点 | 实测 | 可做功能 |
|---|---|---|---|
| 品种列表 | `futures/varieties/list` | ✅ 品种/交易所/夜盘/保证金/主力合约/最小变动 | 期货品种页 |
| 主力/连续合约 | `contracts/main-list|main-continuous-list` | ✅ 90 条主连 | 品种→合约切换 |
| 日线 | `prices/daily`（`time_period=day_1`） | ✅ OHLC/量/额/持仓量 | 期货 K 线 |
| 分钟线（端外） | 同上 `min_1` 等 | 🟡 端外仅 day_1 | 分时不可用 |
| 品种/合约/会员持仓 | `positions/variety-daily|contract-daily|company-variety-daily` | ✅ 多空持仓/净持仓/变化；`contract-daily` 按公司拆分 | 持仓分析、龙虎榜式会员榜 |
| 基差 | `basis/main-continuous-latest|historical` | ✅ 现货价/收盘/结算基差/基差率 | 基差监控 |
| 仓单 | `warehouse-receipts/historical` | 🟡 抽样合约代码无效（`RB2601.SHF` 不存在），需用真实合约验证 | 仓单库存趋势 |

### 2.5 期权（公开，日线可用）

| 能力 | 端点 | 实测 | 可做功能 |
|---|---|---|---|
| 品种/合约 | `options/varieties/list`、`contracts/list` | ✅ 品种字段齐全；合约 100 条/页（`limit/offset`） | 期权链选择 |
| 日线 | `prices/daily` | ✅ 100 根 OHLC/量/额 | 合约 K 线 |
| 分时 | `prices/intraday` | ⚪ 公开（未调） | 分时（需再验证） |

### 2.6 港股 IPO 与全量数据下载

| 能力 | 端点 | 实测 | 可做功能 |
|---|---|---|---|
| 港股招股列表 | `hk-share/ipo/application-list` | ✅ `company_name/application_date` | 港股打新日历 |
| 招股详情/日历 | `ipo/issue-detail`、`ipo/calendar-list` | 🟡 公开（`status` 必填） | 招股详情 |
| 全量日 K parquet | `dump/market-dumps/daily-k/download-url` | ✅ 返回 300s 预签名 URL（10 年/10 日两档） | 离线数据仓库、批量回测 |
| 复权因子 parquet | `adjustment-factors/download-url` | ⚪ 公开 | 复权批量计算 |

### 2.7 2026-12 已落地（客户端）

| 能力 | 路由/入口 | 说明 |
| --- | --- | --- |
| 涨跌停专题（统计 / 天梯 / 三池） | `/limit-up` | 五 Tab 共享交易日；`/limit-pool`、`/sentiment` 重定向 |
| 龙虎榜三榜 + 行详情 | `/dragon-tiger` | 全部 / 机构榜 / 游资榜；游资行展开营业部明细；个股机构买卖 `/dragon-tiger/:thscode`、营业部 `/department/:id` |
| 同花顺热榜三 Tab + 个股排名走势 | `/hot-stocks`；个股详情 | 飙升 / 热股 / 历史排行，日榜/小时榜；走势 30 天 / 1 年 |
| 个股公告列表 | 个股详情「资讯」Tab（最近 4 条 +「查看全部」进公告页）/ `/stock/:thscode/notices` | 分类筛选、游标分页、点按进公告解读 |
| 搜索结果推荐 | `/search` | 空查询展示最近搜索（最多 8 条、可清空）与内置热门标的（10 个 A 股 / 指数 / ETF，点击直接以带后缀代码检索并写入最近搜索）；无结果 `EmptyView` + 有交易所/类型筛选时可「清空筛选」+ 热门标的推荐 |
| 自选长列表与分组排序 | `/watchlist` | 分组纵向平铺、组头折叠（持久化）、长按分组操作、右上角分组排序模式、管理分组弹层（`AppSheetTitle` 头部）；组内置顶/拖拽/侧滑撤销不变；顶栏搜索按名称/代码跨分组过滤（过滤态隐藏拖拽手柄、强制展开匹配分组、不改折叠状态，无匹配空态）；交易时段每 10 秒自动刷新（仅可见/前台，按支持类型刷新） |
| 指数总览 / 成分股自动刷新 | `/indices`、`/index/:thscode/constituents` | 交易时段每 10 秒刷新行情（指数总览仅当前板块、成分股仅可见页面）；失败保留旧值 |
| 详情行情头自动刷新 | `/stock/:thscode`、`/fund/:thscode` | 个股/指数详情与场内基金详情行情头交易时段每 10 秒刷新（仅可见/前台；估值/K 线/财务不自动刷新，场外基金不刷新）；失败保留旧值 |
| 集合竞价自动刷新 | `/auction` | 基准与快照交易时段每 10 秒刷新（仅当前 Tab；09:25 后快照切终态补刷一次；竞价机会不刷新）；失败保留旧值 |
| 异动（监控中 / 当日解读 / 历史回顾） | `/anomaly` | 自选页与详情页就地展开解读；`/abnormal`、`/anomaly-insight` 重定向 |
| 集合竞价（基准 / 机会 / 快照） | `/auction` | 基准按交易日；机会 ST 过滤 + 分页；快照自选/手输代码 |
| 新股与募资（A 股 / 港股 / 基金募集） | `/new-shares` | 港股：认购中 / 待上市 / 递表 + 招股详情；基金募集：当前募集 / 即将募集切换 |
| 批量对比 | `/compare` | A 股 / 指数 / 场内基金三类 Tab，各最多 10 只（接口上限）；A 股 10 年 + 日/周/月线，指数与场内基金 5 年 + 日线；预设区间 + 自定义区间；搜索与全部分组自选添加；归一化走势 + 区间涨跌幅；上方胶囊即颜色图例（>6 只折叠前 6 只并可展开）；图表内图例 >6 条同样折叠 |
| 个股 K 线（列表精简 + 横屏全屏） | 个股详情「K 线图」/ 双击或全屏按钮 | 列表页只做日 K 快速浏览：周期范围 / 图形（蜡烛/趋势）/ 复权 + 全屏入口，内嵌图保持固定 MA5/10/20 + 成交量；全屏左侧为竖向配置栏、右侧为 K 线图，主图 MA / EMA / BOLL 单选，副图从成交量、MACD、KDJ、RSI、WR、ATR、OBV、DMI、CCI、BIAS、ROC、TRIX、PSY 中最多选两个，进入沉浸式隐藏系统栏；趋势图只支持日线基准并全局缓存基准日 K；退出先转回竖屏再关闭（已修 PopScope 拦截导致退不出）；指标与参数见「全屏 K 线指标与配置」 |
| 个股 K 线跨区间分页 | 个股详情「K 线图」/ 全屏 | 纯客户端实现：视窗滑到最早一根后按 `earliest-1d` 向前续拉 240 天（`PannableKlineChart.onLoadEarlier` + 详情页 `_loadEarlier`），按 timestamp 去重拼到头部，视窗按右端锚点定位不跳；连续不足 40 根视为到底；`QuoteRepository.loadHistory` 支持任意 `start/end` 并缓存 |
| 个股详情次要区块折叠 | 个股详情「行情」Tab | 热榜排名 / 龙虎榜机构 / 异动解读默认收起，点击标题行展开/收起（按代码在会话内记忆，离开页面恢复默认收起）；收起隐藏 trailing 与内容，chevron 指示 |
| 全屏 K 线指标与配置 | 个股详情「K 线图」全屏 → 左侧配置栏 /「指标」（行首单个＋图标） | 所有视口统一左侧竖向配置栏（宽 124–148，按视口宽度 16% 伸缩，高度不足时栏内纵向滚动），右侧 K 线图占满剩余宽高；周期 / 范围 / 主图指标 / 副图 / 指标 / 复权自上而下竖排；默认 MA5/10/20 + 成交量，空间充足时副图一个占 4:1、两个占 4:1:1；矮屏副图绘图区保底 72dp、双副图时主图绘图区至少 96dp（预算不足先保主图），主图仍占最大区域；「指标」管理弹层即时保存，行内校验参数、保存失败回滚并提示，弹层高度避让键盘且正文可滚动；全屏页禁止底层图表随键盘缩放，参数弹窗内部可滚动；主图含 MA（1–4 条、MA 逐线开关、单条长按改周期）、EMA（1–3 条）、BOLL（N 20、K 2.0）；副图 VOL、MACD、KDJ、RSI、WR、ATR、OBV、DMI、CCI、BIAS、ROC、TRIX、PSY（P0 十个 + P1 六个全部接入）；完整历史计算、可视区切片，预热不足显示「需至少 N 根」，紧凑图例随点按显示当前值；配置使用独立 v2 存储并迁移旧版布局，非法单项回退默认；日 K 且高度 ≥420 显示周线概览，点选/拖动某周聚焦主图并高亮，捏合清除；详情页与全屏共用 `KlineWeeklyOverview` |
| 基金回测工具 | `/fund-backtest` | 市场数据 → 工具：选择基金后进入 `/fund/:thscode/backtest`，与详情页同一回测页 |
| 导出自选与整库（系统保存框） | 设置 → 数据管理 | 自选 CSV 与整库 SQLite 备份每次导出弹系统保存框选择目录与文件名（Android `ACTION_CREATE_DOCUMENT` / iOS 系统导出 / 桌面原生另存为）；取消保存静默返回；Web 不支持；无分享面板 |
| 数据导入 | 设置 → 数据管理 | 「导入 CSV」选择文件后校验表头与代码格式、跳过文件内重复及已存在 thscode，写入当前分组并保留名称/分类；「导入数据库」校验 SQLite 完整性、必要表与 schema 版本，确认后覆盖整库并刷新本地状态，失败回滚原库 |
| Android 应用内更新 | 启动后自动检查 / 设置 → 软件更新 | 清单固定读取 GitHub Release 稳定地址 `releases/latest/download/latest.json`（release workflow 在收集 AAB/APK 后由 `tool/gen_update_manifest.dart` 生成，含版本、tag、CHANGELOG 纯文本说明与 arm64-v8a / armeabi-v7a / x86_64 三个 APK 的 URL、大小、SHA-256）；按设备 ABI 顺序选包、仅比较 major.minor.patch；`Dio` 应用内前台下载并显示字节进度/百分比、支持取消与失败重试，下载后校验 SHA-256；安装前请求 `REQUEST_INSTALL_PACKAGES` / 未知来源权限，原生复核缓存路径、SHA-256、包名、versionName 与签名证书后通过 FileProvider 唤起系统安装器；启动首帧后 3 秒自动检查，默认开启，24 小时冷却（无论成功失败均记录），失败静默，「跳过此版本」只抑制自动检查；非 Android 仅展示版本与平台说明（运行时版本通过自有共享通道读取已安装 APK） |
| 国际化（i18n） | 设置 → 显示与外观 / 全站 | 简体中文 / English 两套界面文案（ARB，`lib/l10n`）；「应用语言」支持跟随系统 / 简体中文 / English，持久化 `app_settings.app_language`；默认跟随系统，系统非 en 回退 zh；自选默认分组名、搜索热门类型标签按语言展示；上游数据、CSV 表头与公告原文保持原文 |
| 英文窄屏布局 | 全站 | 英文长文案在 320dp / 1.3× 字体下自适应：基金收益表与财务报表首列固定、各行横向滚动同步；财报期间筛选与来源说明上下排；`AppTabBar` 按文案测量宽度，最小缩至 0.85 后改为滚动；`InfoRow` 与基金经理投资风格行在窄屏或大字体下上下排；市场区块标题/状态与基金详情头部/图例/净值切换换行；`SectionCard` / `CollapsibleCard` / `AppSheetTitle` / 设置区块头 / 基金回测标题统一使用 `AppTitleRow`（右侧操作最多占 42% 并可换行），`AppButtonWrap` 用于确认弹窗与数据管理按钮组；`OptionField` 标签左、取值贴右两端对齐，取值可换行（最多占行宽 62%）且中文标签与取值保持同一行；市场卡片文案、集合竞价金额、基金详情进度标签、涨跌停池加载提示、热榜筛选与排名行可换行；`AppButton` 标签可收缩换行；搜索筛选行横向滚动；详情页 K 线图选项英文下每行一个（`KlineOptionsLayout`；中文宽屏一行两个，窄屏或大字体单列）；快讯栏目筛选英文下横向滚动（`SingleChildScrollView`，中文保持等宽/换行）；日期按语言格式化（`Fmt.date` / `dateTime` / `fullDateTime` / `msDateTime`）；21 例英文布局与日期格式回归；当前为初步完成，详细页面需真机实测后继续改进 |
| 分享替代 | 个股 / 指数 / 基金 / 资讯详情顶栏「分享」 | 弹层复制摘要（`stockShareSummary` / `fundShareSummary` / `newsShareSummary`）与复制提示；个股 / 指数 / 基金可保存当前页签的整页 PNG 长图（固定行情头 + 当前页签完整正文，含视口外内容；A 股含行情 / 资讯 / 基本面，基金含概览 / 持仓 / 评价 / 财务 / 资料，指数为全部内容；其他页签与顶栏 / 页签栏导航不入图）。默认 2 倍清晰度，长边超 12000px 等比缩放，超长内容分段绘制后纵向拼接；仍每次弹系统保存框选择位置，取消静默返回；无系统分享面板（U-19） |
| 资讯已读/收藏 | `/news`、个股详情「资讯」Tab、公告页、基金详情「基金资讯」 | 热门卡、快讯、个股新闻、公告、基金新闻在打开正文/外链（或公告详情加载成功）时记录已读（标题淡化 +「已读」标签）；按内容类型命名空间存 `app_settings`（如 `flash:` / `stock_news:`），避免跨来源 id 冲突；热门卡收藏图标切换收藏；「只看收藏」过滤已加载列表，无收藏时「暂无收藏」提示；本地 `app_settings` 各最多 300 条 |
| 宽屏正文限宽 | 全站页面 | 宽屏（桌面/平板）下页面正文用 `MaxContentWidth` 限宽 720 居中，AppBar 保持满宽；窄屏占满；例外：全屏 K 线、启动页与壳层 |
| 图表对比度与无障碍 | 全站图表 | 网格/零轴用 `AppPalette.chartGrid`（浅 `#C0C8D5` / 深 `#3A4457`，浅深均 ≥1.5:1 且弱于 `muted`）；K 线主图/对比走势图/周线概览/排名走势/基金指标走势提供整图 `Semantics` 摘要并排除内部绘制；`chart_contrast_test.dart` 守护 muted/网格/序列/涨跌色对比度 |
| 个股 K 线除权除息标记 | 个股详情「K 线图」/ 全屏 | A 股日 K 命中复权事件（`ex_date_ms`，与基本面「复权事件」同源）时在对应蜡烛下方显示「除」胶囊；tooltip 追加「除权除息：每股派息 / 每股送转」说明，语义摘要含事件数；指数不请求复权事件，非日 K 不对齐 |
| 列表项进入动效 | 资讯列表、搜索结果、市场入口 | `StaggeredEntry`：淡入 + 轻微上移，逐项 +40ms 错峰（最多累计 8 项），系统关闭动画时直接呈现；仅在首次挂载播放一次 |
| 大字体回归 | 主要页面（320–360 宽） | 1.3× 字体缩放不溢出回归：市场/自选/资讯/设置/搜索/基金详情/批量对比/指数总览/涨跌停专题/新股/集合竞价；`EmptyView` 空态可滚动兜底；`test/support/text_scale.dart` 提供 `useTextScale13` |
| 宽屏 Rail 与自选双栏 | 壳层 / `/watchlist` | 宽度 ≥840（`AppLayout.railBreakpoint`）主导航由底部 `NavigationBar` 切换为左侧 `NavigationRail`（四项标签常显）；自选 ≥1024（`AppLayout.dualPaneBreakpoint`）为左列表 360 宽 + 右详情双栏，点击左侧标的右侧切换详情（基金进基金详情，其余进个股/指数详情；未选中显示引导；窄屏保持路由跳转） |

## 3. 建议的功能清单（按投入产出排序）

### P0（1–2 天/项，接口现成、页面独立）

1. **市场情绪页**：涨停数/跌停数/封板率/连板高度/晋级率 + 连板天梯（1 天）。
2. **龙虎榜页**：净买额榜、机构/游资标签、上榜原因；点进个股（1 天）。
3. **热股榜页**：热度排名 + 排名变化（0.5 天）。
4. **异动监控页**：重点监控/严重异动区间列表（0.5 天）。
5. **新股日历页**：沪深/北交所 × 待申购/可申购/待上市（0.5 天）。
6. **集合竞价榜**：竞价涨幅/成交额/未匹配量（1 天，需盘中时点）。

### P1（3–5 天/项，需要新模型 + 页面）

7. **基金深度**：净值曲线、区间收益、回撤、资产/行业配置、分红、诊断（5 天）。
8. **期货频道**：品种→主连→日线 + 基差 + 品种持仓（4 天）。
9. **港股打新**：招股列表 + 招股详情（1–2 天）。
10. **个股龙虎榜 Tab**：机构买卖席位、营业部明细（1 天，接在现有详情页）。
11. **板块轮动**：四类板块涨幅/成交额榜 + 与个股对比（2 天，复用现有指数总览）。

### P2（探索型）

12. **期权简版**：品种→合约→日线（2–3 天）。
13. **全量数据下载**：parquet 拉取 + 本地 SQLite/回测骨架（5 天+）。
14. **财务对比**：三表批量 ≤10 只横向对比（2 天，已有单只基础）。

## 4. 不可用 / 受限清单

| 数据 | 现状 | 影响 |
|---|---|---|
| 分时、资金流、筹码、ETF 资金流、期货基本面、成交额预测、事件搜索、新概念 | `code=2004` 端内专用（实测资金流/分时/ETF 资金流） | 做不了「分时图/主力资金/筹码分布/ETF 资金流」 |
| 公告列表 | ~~无列表端点~~ 2026-12-09 已开放 `news/notice/list`（须 `thscode`） | 已接入个股详情「资讯」Tab |
| 指数历史 K | 仅 `1d`（批量同） | 指数周/月线需客户端聚合 |
| A 股公司资料/一致预期 | 无端点 | 概览只能展示代码表静态字段 |
| 快照实时性 | 指数/行情快照为最近交易日收盘（T-1 延迟说明） | 盘中「实时」不可承诺 |

## 5. 调用量估算（新增功能的稳态成本）

| 功能 | 首次/次刷新调用 | 说明 |
|---|---|---|
| 市场情绪 | 3（统计+天梯+涨停池） | 每个交易日 1 次即可 |
| 龙虎榜 | 1（榜单）+ 1（个股机构）/股 | 16:00 后更新 |
| 热股榜 | 1 | 盘中可 60s 轮询 |
| 异动监控 | 1 | 低频 |
| 新股日历 | 2（沪深/北交所） | 每日 1 次 |
| 集合竞价 | 1（批量 `thscodes`） | 仅 9:15–9:25 |
| 基金深度 | 6–8/只（净值/收益/回撤/配置/持有人/经理/诊断/分红） | 详情页按需并行 |
| 期货频道 | 2–4/品种（主连+日线+基差+持仓） | 日线可缓存 1 天 |
| 港股打新 | 2 | 低频 |

## 6. 未验证 / 待补测

> 2026-12-19 整理：原调研清单中的涨跌停池、营业部战绩/历史、基金历史持仓/额度/募集/经理业绩、期货仓单均已接入，接口契约见 [`api-contract.md`](api-contract.md)；仍需复核的项如下：

- 期权分时、港股招股详情 / 日历。
- 期货/期权分钟线是否真的端外不可用（官方文档写「端外仅 day_1」，尚未实测）。
- 上游限制仍以 [`unsupported-features.md`](unsupported-features.md) 登记为准：龙虎榜仅最近交易日（U-15）、热榜排名走势 ≤1 年、异动监控忽略日期参数（U-14）、游资榜机构字段稀疏（U-17）、集合竞价盘前无数据（U-18）。

> 结论（2026-12-06 调研）：当时建议的 **P0 + P1** 项多数已落地（见 §2.7 与 README 能力矩阵）；仍做不了的主要是端内专用接口（分时/资金流/筹码/ETF 资金流）。
