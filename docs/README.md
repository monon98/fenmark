# 文档索引

本目录是 Fenmark（A 股行情 · K 线 · 自选 · 基金）的设计与实现文档。
2026-12-13 做过一次合并：同一主题只保留一份，过时草稿删除，未完成事项集中到 [`todo.md`](todo.md)。
2026-12-19 做了一次过时信息清理：设置页结构、发布检查、品牌落地、历史规划与未验证项均按当前代码/文档收敛；当前能力以本索引「当前状态」与根 [`README.md`](../README.md) 为准。

## 目录树

```
docs/
├── README.md                        本索引：目录树 + 阅读顺序 + 项目现状与开发参考
├── api-contract.md                  同花顺接口契约：端点、参数、字段、实测边界、错误码（附录 A 为全量端点表）
├── api-inventory.md                 股票/指数/基金 API 梳理（按资产类别归类 + 客户端接入状态）
├── feature-catalog.md               功能可实现性分析（API 能力 → 可做的功能、P0/P1/P2、受限清单）
├── unsupported-features.md          不支持/受限能力登记（U-x：现象、证据、绕过）；未完成项见 todo.md
├── todo.md                          待办与未完成事项（功能/上游受限/平台发布/质量/UI 优化）统一登记
├── architecture.md                  架构规格 + Mermaid 架构图（分层、数据域与资产类型、依赖、数据流、导航、构建流程）
├── product-architecture-spec.md     产品范围与信息架构基线（2026-12-03 初始规划；现状以本索引与 architecture 为准）
├── routing-and-state-management.md  路由表、守卫与 Riverpod 状态管理约定
├── data-model-and-storage.md        数据模型、SQLite 表结构、缓存 TTL 与迁移策略
├── ui-design-spec.md                UI 规格（2026-12-14 现状对齐版）：设计 Token、组件清单、页面结构与状态、图表、响应式与无障碍
├── kline-indicators-design.md       K 线多指标扩展设计（2026-12-19 设计，2026-12-20 已实现）：全 16 指标口径、v2 设置、管理弹层与通用副图窗格
├── brand.md                         品牌设计（Fenmark：命名、标志、色板、文案与落地清单）
├── settings-page-api-token.md       设置页九组结构（现状）与 API Key 流程（校验、脱敏、存储、引导）
├── security-privacy.md              安全与隐私：Key 存储、脱敏、日志红线、合规
├── observability.md                 可观测性：日志分级、错误采集边界、性能监控指标
├── testing-plan.md                  测试计划：分层、用例分布、CI 门禁与当前基线
├── derived-data.md                  派生数据与手工计算登记（算法、来源、风险、维护约定）
├── compat-and-legacy-inventory.md   兼容性代码 / 一次性方案登记（后续统一清理批次）
├── development-plan.md              开发计划与 2026-12 落地记录（历史波次仅作参考）
├── project-init-run-build.md        环境、初始化、运行与日常构建（初始化步骤为历史参考；现行命令见根 README / AGENTS）
├── release.md                       正式版构建（签名、R8、AAB/分 ABI APK）与发布检查清单
├── push-probe.md                    实时数据探针方案与实测记录
├── debug-records.md                 开发调试与实测记录（Key 探针、错误码定位等过程留档）
├── screenshots/                     README 界面示例截图（真实接口快照离线回放生成）
├── llms.txt                         同花顺官方 API 文档（精简版，随接口更新；外部副本不手改）
└── llms-full.txt                    同花顺官方 API 文档（完整版，随接口更新；外部副本不手改）
```

## 阅读顺序

1. 新同学：[`product-architecture-spec.md`](product-architecture-spec.md) → [`architecture.md`](architecture.md) → [`ui-design-spec.md`](ui-design-spec.md) → [`brand.md`](brand.md)。
2. 改接口：[`api-contract.md`](api-contract.md)（先看「已知限制」）→ [`unsupported-features.md`](unsupported-features.md)。
3. 排期/收尾：[`development-plan.md`](development-plan.md) 的落地记录 → [`todo.md`](todo.md)。
4. 发布：[`release.md`](release.md)（构建 → 清单 → 回滚）。

## Agent 入口

AI agent 请先读根目录 [`AGENTS.md`](../AGENTS.md)：目录速查、命令、编码/取数约定、文档更新清单与已知限制。
维护约定保持不变：接口结论进 `api-contract.md`、上游受限进 `unsupported-features.md`（U-x）、客户端算数进 `derived-data.md`、一次性调试过程进 `debug-records.md`、
未完成/待办进 `todo.md`；功能状态变化同步本文件「当前状态」与 `CHANGELOG.md`；根 README 只保留产品介绍与功能概览。

## 维护约定

- 同一主题只保留一份；合并时在文件头写「由 X 与 Y 合并（日期）」，并清理旧链接。
- 历史规划/调研文档（`product-architecture-spec.md`、`development-plan.md`、`feature-catalog.md`、`project-init-run-build.md`）只保留决策与调研记录，正文注明「现状以当前文档为准」；维护时优先更新本索引「当前状态」、根 README、architecture、ui-design-spec、testing-plan 与 todo，避免多处口径分叉。
- 流程类内容优先用 Mermaid 流程图（` ```mermaid ` 代码块），与正文结论同处一节。
- 新增/改名文档时同步本文件目录树；`llms*.txt` 为外部文档副本，不手改。

---

> 以下内容迁移自原根目录 `README.md`（2026-12-18）；根目录 README 已精简为项目介绍与功能概览。

## 亮点

- **标的覆盖广**：A 股、指数、ETF / LOF / 场外基金、期货、期权等统一搜索（A 股 / 指数 / 基金可进详情，期货、期权、外汇等暂仅展示类型标签），最近搜索本地保存。
- **行情与 K 线**：快照、分时不可用（见限制）、日 / 周 / 月 K 线，前 / 后复权；全屏左侧配置栏支持主图 MA / EMA / BOLL 单选、最多两个有序副图（成交量、MACD、KDJ、RSI、WR、ATR、OBV、DMI、CCI、BIAS、ROC、TRIX、PSY）及逐项参数与布局持久化，
  区间统计、捏合缩放、拖动续拉、趋势图对比基准、双击横屏全屏。
- **市场特色数据**：涨跌停专题、龙虎榜、同花顺热榜、异动监控与解读、集合竞价、新股与募资、期货仓单。
- **基金全链路**：档案、净值与场内行情、持仓与资产配置、持有人结构、业绩诊断、经理/公司、
  在线回测、批量对比、财务指标与三表。
- **资讯**：快讯（六栏目）、热门深度专题、个股公告，支持正文内嵌阅读。
- **多语言**：界面支持简体中文与 English，设置页可切换应用语言并持久化；行情、公司名称等上游数据保持原文；英文界面在窄屏与大字体下自适应（表格同步横向滚动、信息行上下排、筛选与标签换行）；英文适配初步完成，详情页需真机逐页实测后继续改进。
- **工程质量**：统一设计 Token、Riverpod 分层、SQLite 缓存、本地全量索引、
717 例单测 / Widget 测试 + 覆盖率门槛 + GitHub Actions CI。

```
Flutter 3.47 · Dart 3.13 · Riverpod 2.x · go_router · fl_chart · sqflite
```

---

## 当前状态

| 模块 | 状态 |
| --- | --- |
| 设计 Token（色板/间距/圆角/动效/阴影） | ✅ |
| 网络层（Dio + `X-api-key` + 重试 + 信封/错误码） | ✅ |
| SQLite Schema（7 表 + 索引）与安全存储 | ✅ |
| 缓存优先 Repository（行情 / 日 K / 标的检索） | ✅ |
| Riverpod 依赖注入、go_router 路由、四 Tab 导航（市场 / 自选 / 资讯 / 设置；窄屏底部 `NavigationBar`，宽屏 ≥840 为左侧 `NavigationRail`） | ✅ |
| 页面：市场 / 搜索 / 详情 / 自选 / 设置 / 引导 | ✅ 全链路可用（行情→详情→加自选→刷新）；**A 股详情分「行情 / 资讯 / 基本面」三个 Tab**（行情=盘口→集合竞价→K线→近期数据→龙虎榜机构/排名走势/异动→所属板块，资讯=个股新闻（4 条）+ 公告（4 条，可进公告页），基本面=公司概览+估值+财务） |
| K 线图（列表页紧凑图为日 K 快速浏览：周期范围 / 图形（蜡烛图 / 趋势图）/ 复权 + 全屏入口，固定 MA5/10/20 + 成交量，区间统计 / 周线概览 / 多指标收进全屏；双击图表进入横屏全屏，退出先转回竖屏再关闭。全屏左侧竖向配置栏（「配置」标题与退出按钮在栏顶并紧凑排布，周期 / 范围 / 主图指标 / 副图 / 「指标」（行首单个＋图标）/ 复权自上而下竖排，配置栏宽 108–112 随视口 14% 伸缩，窄屏保留左栏、矮屏栏内滚动），右侧图表占满剩余宽高。全屏主图 MA / EMA / BOLL / 无单选：选中时侧栏只显示一行同名按钮，单击取消主图叠加、长按编辑整套参数；MA 多线合并为单个「MA」入口，所有已配置周期统一绘制，长按编辑整套 1–4 条周期；EMA / BOLL 长按编辑自身参数；副图从成交量、MACD、KDJ、RSI、WR、ATR、OBV、DMI、CCI、BIAS、ROC、TRIX、PSY 中有序多选最多 2 个，单击关闭、长按改参数；「指标」管理弹层行展示名称、本地化指标释义与参数摘要，行内校验并即时保存，参数弹窗采用紧凑键盘避让外框与自适应字段布局；v2 独立设置支持旧版迁移与失败回滚，默认 MA5/10/20 + 成交量。副图共用通用窗格（线 / 柱、参考线、固定 0–100 或自适应量程），图例显示选中值，历史不足显示预热占位；指标按完整历史计算，缩放平移只切片重绘，空间充足时副图数量 0/1/2 对应主图与副图高度权重 4:1（单副图）/ 4:1:1（双副图）；矮屏为副图绘图区保底 72dp、双副图主图至少 96dp（预算紧先保主图），主图仍占最大区域。全屏页禁止底层图表随键盘缩放，管理弹层外框避开键盘并保持正文可滚动，长按参数弹窗内部可滚动。区间是缩放预设而非数据上限：日 K 近1月/3月/半年/1年、周 K 半年/1年/3年/5年、月 K 1年/3年/5年/10年，切换时把视窗缩放到该跨度并默认一屏；双指捏合缩放 8 根~全量、单指左右拖动、滑到最早自动续拉更早；点按 OHLC tooltip，区间统计（涨跌 / 高低 / 振幅 / 量额 / 根数）随窗口刷新；红涨绿跌、成交量柱按涨跌分色。趋势图对比个股与沪深300 / 上证 / 深证 / 创业板指（高开低收 / 4 代表价），指数也可切换；图例显示当前标的，涨跌幅按可见区间计算；基准配色与品牌蓝、涨跌色可区分；同样支持捏合缩放 / 拖动 / 点按当天各线涨跌幅；对比基准可编辑（8 个宽基，最多选 4 个），支持归一化 100；日 K 下方周线概览点选 / 横拖聚焦该周；指数自动隐藏周期 / 复权；纵轴只标内部刻度；周 / 月走批量接口兜底） | ✅ |
| 自选长列表（分组纵向平铺、组头折叠/展开并持久化、长按分组操作、右上「调整分组顺序」排序模式、多分组新建/重命名/删除、组内置顶（schema v2）与拖拽排序（乐观更新）、侧滑删除撤销、搜索过滤（名称/代码）、清空自选、CSV 导出；设置页可导入 CSV 到当前分组）；**宽屏 ≥1024 双栏：左列表 360 + 右详情（点击左侧切换，未选中显示引导）** | ✅ |
| 首屏骨架屏（市场头部 / 4 张指数卡 / 展开按钮 / 各入口卡 / 关于卡，与真实布局一致）、页面加载不再整屏 spinner | ✅ |
| 近期数据（行情 Tab 内默认 10 个交易日，弹框切换 10/20/30/60、卡片内滚动；「查看全部」进「最近日 K」独立页，无限滚动向上加载全部历史日 K） | ✅ 复用日 K 窗口，不额外请求 |
| 所属板块（行情 Tab，位于近期数据之后：行业/地域/概念 ≤6 个 chip，点击跳转对应指数详情；一次请求、进程内缓存） | ✅ |
| 数据缓存（行情快照按 TTL、财务指标/三表/所属板块/个股新闻进程内保留，切 Tab 或下拉刷新不重复请求；指数成分股 SQLite 7 天） | ✅ |
| 缓存概览（行情快照 / K 线条数、最近写入）、分表清理与过期自动清理 | ✅ |
| 财务指标（最近一期，5 组 23 项：成长 / 盈利 / 偿债 / 营运 / 现金流；指数隐藏；位于详情页「基本面」Tab） | ✅ `financials/indicators` 全展示 |
| 财务报表（利润表 / 资产负债表 / 现金流量表，年报或季报最近 20 期） | ✅ 基本面 Tab「查看完整报表」→ `/stock/:thscode/financials` |
| 资讯（**默认快讯**；快讯 / 热门深度专题两频道，频道选择记忆；快讯支持栏目切换（A 股 / 港股 / 美股 / 期货 / 异动 / 公告）与下拉刷新 + 60s 无感增量（`flash/refresh`）、卡片配图+标签、`encoded_url` 进入正文；非密文/专题链接用 WebView 内嵌阅读（`webview_flutter`）；热门深度专题单流 + `cursor` 翻页（栏目 `tab_id` 已被上游移除，U-20）、「仅重要」筛选（`important_only`）、卡片封面/重要/置顶；公告以个股为维度，已迁到个股详情「资讯」Tab：`notice/list` 分类+分页 → `notice/detail` 要点与解读；切栏目/仅重要保留旧列表并显示细进度条与回顶、翻页失败底部重试、置顶/自定义标签、非 http 链接不可点、窄屏栏目自动换行、正文限宽 720、已读（标题淡化 + 「已读」标签，覆盖热门卡 / 快讯 / 个股新闻 / 公告 / 基金新闻，按内容类型命名空间存储）与热门收藏（卡片收藏图标、「只看收藏」过滤）） | ✅ `news/topic/hot-list`(单流、cursor)、`article/detail`（仅新版密文 id）、`flash/list`、`stock/timeline-list`、`notice/list`（个股维度 + `ctime` 游标）、`notice/detail`（seq 来自列表）；密文 id 取自 URL 末段，旧版/专题走 WebView |
| 指数成分股（详情页入口，位于 K 线 / 近期数据之后 → 全量列表 + 名称/代码搜索 + 实时价格/涨跌 + 点进个股） | ✅ `a-share-index/constituents` + 一次快照（交易时段每 10 秒刷新） |
| 首页大盘指数自定义（默认 11 个、全量 19 个：勾选弹窗、至少保留 1 个、恢复默认、每行 2/3 列；「展开全部大盘指数」独立页展示 19 个） | ✅ 本地清单 + 一次批量快照 |
| 市场数据（市场页四组入口「行情与资金 / 发行与募集 / 期货与衍生 / 工具」：涨跌停专题、龙虎榜、同花顺热榜、异动、集合竞价、新股与募资、QDII 额度、期货仓单、批量对比、基金回测；当日快照，下拉刷新） | ✅ |
| 涨跌停专题 | ✅ `/limit-up` 五 Tab（涨停统计 / 连板天梯 / 涨停池 / 跌停池 / 炸板池），共享交易日选择器（默认 09:00 边界取最近交易日）；`/limit-pool`、`/sentiment` 旧路由重定向 |
| 龙虎榜 | ✅ `/dragon-tiger` 三 Tab（全部 / 机构榜 / 游资榜），行详情弹层 + 股票名/代码跳转；个股机构买卖 `/dragon-tiger/:thscode`（一日/三日）；营业部战绩/历史 `/department/:id` |
| 同花顺热榜 | ✅ `/hot-stocks` 三 Tab（飙升榜 / 热股榜 / 历史排行），日榜/小时榜；个股详情新增「排名走势」卡（30 天 / 1 年切换） |
| 异动 | ✅ `/anomaly` 三 Tab（监控中 / 当日解读 / 历史回顾）；自选页与个股详情就地展开解读，详情卡支持标签过滤；`/abnormal`、`/anomaly-insight` 重定向 |
| 集合竞价 | ✅ `/auction` 三 Tab（基准 / 竞价机会 / 自选快照）；基准可按交易日筛选，与机会列表共用日期；快照支持自选/手动代码；基准与快照交易时段每 10 秒自动刷新（仅当前 Tab，09:25 后快照切终态补刷一次，机会不刷新）；`data_status` 为 `final/live/ready/''` 均判就绪（U-18） |
| 新股与募资 | ✅ `/new-shares` 三 Tab（A 股申购 / 港股新股 / 基金募集）；基金募集按「当前募集（`active`）/ 即将募集（`upcoming`）」切换；`/fund/offerings`、`/fund/managers/:managerId` 保留独立页 |
| 基金在线回测 | ✅ 市场数据 → 工具 → 基金回测 `/fund-backtest`（选基金后进入 `/fund/:thscode/backtest`；指标 + 阈值 + WEEKLY/MONTHLY，展示指标/曲线/交易） |
| 批量对比 | ✅ 市场数据 → 工具 → 批量对比 `/compare`（A 股 / 指数 / 场内基金三类 Tab，各最多 10 只（接口上限）；A 股 10 年 + 日/周/月线，指数与场内基金 5 年 + 日线；预设区间 + 自定义区间；搜索与全部分组自选添加；归一化走势 + 区间涨跌幅；图例 >6 条折叠为前 6 条，可展开/收起） |
| 复权事件 / K 线除权除息标记 / 期货仓单 | ✅ 个股基本面 Tab「复权事件（近 20 次）」；A 股日 K 命中除权除息日时对应蜡烛显示「除」标记（tooltip 与语义摘要含派息/送转）；市场数据「期货仓单」→ `/futures/receipts` |
| 指数总览（市场页入口 → 行业/概念/地域/特色四板块 Tab：320/390/33/105 只，名称/代码搜索 + 涨跌幅/成交额/名称排序（可切换正/逆序） + 一次批量快照（交易时段每 10 秒刷新当前板块） + 点进指数详情 + 使用说明/关于数据） | ✅ `catalog/ths-index-list?tag=` + 一次快照 |
| 基金详情（搜索基金直接进入，头部无行情快照时展示最新净值日期，五 Tab：概览=净值/场内价格走势 + 区间收益 8 档（对比同类均值/排名）+ 最大回撤 8 档 + 历史日线行情（仅 ETF，含 `/fund/:thscode/daily-k`）；持仓=重仓持仓（按资产类型分组，持仓市值 / 占比 / 排名，点行弹层看全字段）、资产配置与行业配置（多报告期胶囊）、股票/债券历史持仓（季度/年报切换，前十大按排名、其余按持仓占比排序）、持有人结构（合并/独立口径全字段）与前十大持有人；评价=1/3/5 年五维诊断 + 同类对比/韧性、指标历史；财务=财务指标全字段、利润表、资产负债表、分红记录；资料=档案（含基金经理引用与任职明细）、公司、交易规则与费率、基金资讯；`/fund/:thscode`） | ✅ `fund/profile|holdings|market|performance|portfolio|diagnostics|holders|managers|companies|financials|offerings|news` |
| 空态插画（市场/自选/详情；搜索空态保留图标） | ✅ 纯绘制，随主题取色 |
| 搜索（代码/名称模糊检索，结果标注「代码 · 交易所」与细分类型标签，最多 50 条，支持按交易所 / 资产类型筛选（覆盖服务端 10 个 leaf 值）；仅 A 股 / 指数 / 基金可点击进入详情并记入最近搜索，期货 / 商品指数 / 期权 / 外汇置灰并标注「暂无详情页」；空查询与无结果展示最近搜索 + 内置热门标的推荐，无结果且带筛选时可一键「清空筛选」；最近搜索本地保存、可清空） | ✅ `meta/tickers/search` |
| 导出 / 导入：自选 CSV + 整库 SQLite（VACUUM INTO） | ✅ 导出自选 CSV 与整库备份时弹系统保存框选择目录与文件名（Android `ACTION_CREATE_DOCUMENT` / iOS 系统导出 / Windows·macOS·Linux 原生另存为；Web 不支持）；取消保存不提示失败；默认文件名带时分避免重名；导入 CSV 到当前分组（表头校验、代码格式校验、文件内去重与已存在跳过）；导入 SQLite 备份经完整性/表结构/版本校验后确认覆盖，失败自动回滚；暂无系统分享面板 |
| 分享替代 | ✅ 个股 / 指数 / 基金 / 资讯详情顶栏「分享」弹层：复制摘要（行情 / 基金 / 资讯）与复制提示；个股 / 指数 / 基金可保存当前页签的整页 PNG 长截图（固定行情头 + 当前页签完整正文，含视口外内容；其他页签与顶栏 / 页签栏不入图）并弹系统保存框选择位置；默认 2 倍、长边 ≤12000px，超长正文分块绘制纵向拼接；未使用系统分享面板（U-19） |
| 盘中自动刷新（交易时段每 10 秒：市场页 / 指数总览当前板块 / 指数成分股 / 自选页 / 个股与指数详情行情头 / 场内基金详情行情头 / 集合竞价基准与自选快照（仅当前 Tab；09:25 后快照切终态补刷一次，机会不刷新）；场外基金与估值/K 线/财务不刷新）与「仅 Wi-Fi 刷新」开关（移动网络跳过下拉与手动刷新并提示；自动刷新不受限） | ✅ |
| 设置页信息架构（账户与连接 / 显示与外观 / 网络与刷新 / 本地缓存 / 本地全量 thscode 索引 / 数据管理 / 软件更新 / 清空与重置 / 关于 九组；区块头统一 18 号；API Key 掩码与「测试连接」合并一张卡；关于下移且开发者信息默认折叠） | ✅ |
| Android 应用内更新（启动 3 秒检查 + 设置 → 软件更新；GitHub Release `latest.json`、Dio 前台下载与 SHA-256 校验、未知来源权限、原生复核包名/版本/签名后唤起系统安装器；默认开启、24 小时冷却、失败静默、可跳过版本；非 Android 仅展示版本） | ✅ 实现与单测/Widget 回归完成；真机下载安装待带 `latest.json` 的下一次发布后验收 |
| 外观（设置 → 显示与外观：主题模式、应用语言、主题色均为 `OptionField` 居中弹窗（主题色六档：金融蓝/深海青/稳健紫/暖金/石墨/玫红，只换品牌色，选中即生效），行内标签与取值两端对齐；国际配色 绿涨红跌；持久化 `app_settings.theme_mode` / `theme_accent` / `rise_fall_inverted`） | ✅ |
| 国际化（i18n：简体中文 / English 两套界面文案，ARB 位于 `lib/l10n`，共 1462 条文案，zh 文件含 `@` 元数据共 1679 项；设置 → 显示与外观 → 应用语言：跟随系统 / 简体中文 / English，`app_settings.app_language` 持久化，默认跟随系统、系统非 en 回退中文；自选默认分组名、搜索热门类型标签按语言展示；CSV 表头与上游数据保持原文；英文窄屏布局适配：表格同步横向滚动、信息行上下排、按钮/标签换行，日期按语言格式化；英文适配初步完成，基金详情、财报、K 线、资讯等详细页面待真机实测改进） | ✅ 初步完成，详细页面待真机实测改进 |
| 交互统一（选项一律居中弹框 `OptionField`；筛选胶囊统一 `AppFilterChip`；按钮统一 44 高/圆角/内边距） | ✅ |
| 网络节流（设置 → 网络与刷新 → 网络节流，默认关：开启后列表封面/配图不自动下载（点按加载）、网页不在 App 内打开；行情/K 线不受影响；`app_settings.throttle_mode`） | ✅ 节流开启时详情页「原文」与快讯/热门链接只提示，不发起请求 |
| 无障碍与容错（K 线语义标签、WCAG 对比度测试、点击区 ≥48dp、401 直达「检查 API Key」） | ✅ 语义/对比度自动校验；TalkBack 真机待验收 |
| 单测与冒烟（AppButton 三级 / 模型 / 信封 / 格式化 / 脱敏 / K 线渲染与区间 / 趋势图单指横滑 / 多均线与副图 / 对比图与量柱 / 板块解析 / 成交量分色 / CSV 解析与导入 / 缓存路由与统计 / 分组与置顶 / 设置存储 / 主题与配色 / 错误态 / 财报解析 / 三表解析与渲染 / 库导出与导入 / 节流图片与弹窗选项 / 日 K 涨跌补算 / 指数卡片列数 / 交易日历与时钟判定 / 基金全接口解析 / 本地全量索引 / 涨跌停池 / QDII 额度 / 拦截器与令牌 / 集合竞价与竞价机会 / 异动监控与解读 / 热榜与排名走势 / 新股与募资 / 资讯已读 / 国际化与语言切换 / 英文布局与日期本地化 / 按钮卡片与弹性布局 / 英文 K 线选项与快讯筛选 / 全屏左侧竖向配置栏（窄屏 / 矮屏 / 英文 1.3×）与多指标管理 / 双副图保底高度·侧栏宽度收敛·键盘避让回归 / 十六项指标公式、注册表与逐项参数 / v2 配置迁移、非法回退与保存失败回滚 / 主图预热占位与图例点按值 / 系统保存框导出与整页长截图分块拼接 / 应用内更新清单·下载·桥接·启动弹窗 / 限流秒·日限额区分 / 换 Key 重置限流 / 交易日 09:00 规则 / 筛选胶囊对比度、热榜窗口按钮同行与分享摘要字段） | ✅ 717 例全绿（`test/` 139 个测试文件，按域拆分）；行覆盖率 77.6%（17050/21970，不含生成的 `lib/l10n/generated`；含生成 72.4%，18513/25557；CI 门槛 60%）；`flutter analyze` 0 issue |
| 本地全量标的索引（设置 → 本地全量 thscode 索引：开关「闲时自动构建（7 天刷新）」+ 立即构建/重新重建；约 79,072 条，构建中搜索仍走接口，完成后搜索优先本地模糊匹配、离线可用；`app_settings.instrument_index_enabled` / `instrument_index_built_at`） | ✅ 迁移 v5 增 `instruments.source_asset_type`；8 页 × 10000 构建 |

**已知限制（详见 [`unsupported-features.md`](unsupported-features.md)）**

- 指数只有日 K、无复权（U-1/U-2）；分时图不可用（U-3）；公告列表按个股维度开放（`news/notice/list`）；资讯正文：新版密文站内解析，旧版/专题用 WebView 或浏览器打开。
- 异动解读历史区间上游 `5003` 不稳定（U-13），客户端按单日/≤30 天查询。
- 龙虎榜只有最近交易日（盘后发布，盘前回退最近交易日）；热榜排名走势最多近一年；集合竞价盘前无数据，`data_status` 为 `final/live/ready/''` 才算就绪（U-18）。
- 游资榜机构字段多为 null（常见仅 `org_net_value`），展示前判空；异动监控接口忽略日期参数（U-14）。
- 无系统分享面板（U-19）：详情页「分享」弹层提供复制摘要与当前页签整页长截图保存（固定行情头 + 完整正文，系统保存框选择位置）；导出与截图保存不再固定落点；Web 不支持导出与截图保存；macOS 已声明 `user-selected.read-write`，无需 Downloads entitlement。
- 数据仅供参考，不构成投资建议。



---

## 架构与分层

```mermaid
flowchart LR
  UI["presentation\n页面 / 组件"] --> CONTROLLER["application\nRiverpod providers"]
  CONTROLLER --> REPO["data\nRepository（缓存优先）"]
  REPO --> CLIENT["core/network\nHithinkFinanceClient"]
  REPO --> DB[("SQLite\n缓存 / 本地索引")]
  CLIENT --> API[("同花顺 REST API")]
  UI --> SHARED["shared\ntokens / widgets"]
```

约束（详见 [`architecture.md`](architecture.md)）：UI 不直接发 HTTP，Provider 不拼 SQL，
所有接口经 `HithinkFinanceClient`、端点常量集中在 `ApiEndpoints`，模型手写 `fromJson`；
取数日期统一走 `MarketClock.tradeDate()`（09:00 前取上一交易日），派生计算登记在
[`derived-data.md`](derived-data.md)。

## 快速开始

```bash
# 1. 依赖
flutter pub get

# 2. 运行（先跑 Windows / Chrome，验 UI；再上 Android 真机）
flutter run -d windows
flutter run -d chrome
flutter run -d <android-device-id>

# 3. 质量门
flutter analyze
dart format --set-exit-if-changed lib test
flutter test

# 4. 真实接口契约冒烟（Key 只放环境变量，不落盘）
HITHINK_API_KEY=sk-xxx dart tool/api_contract_check.dart
```

首次启动会进入 `/onboarding`，粘贴你在同花顺金融数据平台申请的 API Key；Key 经
`flutter_secure_storage` 加密保存在本机，请求时以 `X-api-key` 头透传。

开发期可用 `--dart-define` 直传（仅 debug 生效，勿打包）：

```bash
flutter run --dart-define=HITHINK_API_KEY=your_key \
            --dart-define=API_BASE_URL=https://fuyao.aicubes.cn
```

> ⚠️ 本机环境注意：在受限 shell 里 `flutter.bat` 可能因写 SDK `bin/cache` 被拒而挂起，
> 可改用 `dart.exe` 执行 `pub get / analyze / test`，`flutter run/build` 请在普通终端或
> IDE 执行。细节与绕法见 [`development-plan.md`](development-plan.md) §7。

---

## 构建、发布与 CI

```bash
flutter build apk --debug     # 调试包
flutter build apk --release   # 未配置 keystore 时回退 debug 签名，可侧载
```

- 正式发布（AAB / 分 ABI APK / mapping / SHA256）：`scripts/release_build.ps1`，
  步骤与风险见 [`release.md`](release.md)。
- GitHub Actions：`quality`（format / analyze / test / 覆盖率门槛）与 `build-android`
  （**免 Key、免 keystore** 构建 release APK 并上传 Artifact `fenmark-release-apk`）。
- 自动发布：推送 `vX.Y.Z` 标签会触发 [`release.yml`](../.github/workflows/release.yml)，
  使用 Secrets 注入正式 Android 签名，构建 AAB / 分 ABI APK / 符号表 / SHA256 并创建 GitHub Release；
  Secrets 配置与版本规则见 [`release.md`](release.md) §3.2。
- 侧载注意：debug 签名不能上架商店，换签名后同包名不能覆盖安装；公开分发前请阅读
  `release.md` §3.1 的风险说明。

## 质量与测试

| 项 | 现状 |
| --- | --- |
| 单测 / Widget 测试 | 717 例（按域拆分，`test/` 139 个测试文件） |
| 行覆盖率 | 77.6%（17050/21970 行，不含生成的 `lib/l10n/generated`；含生成 72.4%，18513/25557；CI 门槛 60%） |
| 静态检查 | `flutter analyze` 0 issue；`dart format --set-exit-if-changed lib test` |
| 契约冒烟 | `HITHINK_API_KEY=... dart tool/api_contract_check.dart` |

CI 配置见 [`.github/workflows/ci.yml`](../.github/workflows/ci.yml)，测试策略见
[`testing-plan.md`](testing-plan.md)。

## 目录结构

```
lib/
├── app/                 # 入口、路由、主题、底部导航壳
│   ├── app.dart
│   ├── app_shell.dart
│   ├── router.dart
│   └── theme/app_theme.dart
├── core/                # 与 UI 无关的横切能力
│   ├── config/          # AppConfig、交易时段判断
│   ├── data/            # 缓存优先 Repository
│   ├── di/providers.dart# Riverpod 依赖图
│   ├── error/           # sealed AppError + AppException
│   ├── models/          # Quote / Instrument / Kline（手写 fromJson）
│   ├── network/         # Dio 客户端、拦截器、信封解析
│   ├── storage/         # SQLite、Token 安全存储
│   └── utils/           # 数字/日期格式化
├── l10n/                # ARB 文案（app_zh.arb / app_en.arb）、语言解析与生成代码
├── features/<feature>/  # 按功能分包：application / data / presentation
└── shared/              # 跨功能复用：tokens、widgets
```

分层规则（[`architecture.md`](architecture.md)）：
**UI（presentation）→ Controller（application）→ Repository（data）→ Client（core/network）**，
禁止 UI 直接调 HTTP、禁止 Controller 拼 SQL。

---

## 已知限制与能力缺口

「不支持 / 做不了」的结论不散落在代码注释里，统一登记在
[`unsupported-features.md`](unsupported-features.md)：先查接口契约与实测，明确不支持的标注证据；
没确认的标「未验证」，并写清绕过方案与后续优化。当前主要项：指数仅日 K（实测 `code=1003`，接口只支持 `1d`）、分时图不可用（实测 `code=2004`，
仅同花顺 AI 客户端）、估值无总市值/流通市值。

---

## 贡献

1. Fork 并基于 `master` 切分支，改动尽量小、一个提交只做一件事；
2. 提交信息用 `feat|fix|docs|chore|test(<模块>): 中文摘要`；
3. 提交前跑 `dart format lib test`、`flutter analyze`、`flutter test`；
4. 新增接口按「端点常量 → client → 模型 → provider → UI」顺序并同步
   [`api-contract.md`](api-contract.md) / [`api-inventory.md`](api-inventory.md)；新增能力同步根 README、CHANGELOG 与
   [`feature-catalog.md`](feature-catalog.md)；
5. 禁止提交 API Key、`tmp/`、`*.jks`、`key.properties`。

## 许可证

本项目采用 [MIT License](../LICENSE)，Copyright (c) 2026 monon98。

## 作者

- **monon98** — 设计与开发

## 数据与免责

- 数据来自同花顺金融数据接口，仅用于学习与个人研究。
- 本项目不提供投资建议；行情、K 线、估值数据可能存在延迟或缺失。
- API Key 属个人凭据，请勿提交到仓库或分享给他人（`.gitignore` 已忽略 `*.jks`、`key.properties`、`.env`）。
