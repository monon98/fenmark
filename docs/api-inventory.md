# 股票 / 指数 / 基金 API 梳理
> 想快速看「这些接口能做什么产品功能」，见 [`feature-catalog.md`](feature-catalog.md)。

> 按「资产类别 → 能力」重排同花顺接口。**唯一事实来源**是 [`api-contract.md`](api-contract.md)（参数/字段/实测边界）（附录 A 是 124 个 GET 端点的全量清单）；本页只做归类、状态标注和客户端接线索引。无法支持的场景见 [`unsupported-features.md`](unsupported-features.md)。

## 图例

| 标记 | 含义 |
|---|---|
| ✅ 已接入 | 客户端已调用、有测试/实测记录 |
| ⚪ 公开未接入 | 清单标注「公开」，但客户端尚未使用（参数未逐一实测，接入前先按契约核对） |
| 🟡 端内专用 | 清单标注「端内专用」，公开 Key 调用返回 `code=2004`，不可用 |
| ❌ 不可用 | 已实测为硬限制，登记在 `unsupported-features.md`（U-x） |

---

## 1. 股票（A 股）

### 1.1 行情与 K 线

| 能力 | 端点 | 关键参数 | 限制 | 状态 |
|---|---|---|---|---|
| 实时快照 | `GET /api/a-share/prices/snapshot` | `thscodes`（逗号）或 `limit/offset` | 批量受 URL ≈8KB 限制：600 个成功、650 个 HTTP 400（非业务码）；客户端按 500 分片 | ✅ `fetchQuotes` |
| 单标的日 K | `GET /api/a-share/prices/historical` | `thscode`、`interval=1d`、`start/end`(ms)、`adjust` | 单标的仅 `1d`；窗口 ≤10 年；超限 `code=1003` | ✅ `fetchHistory` |
| 批量 K 线（周/月兜底） | `GET /api/a-share/prices/historical-batch` | `thscodes` ≤10、`interval=1d/1w/1mo`、`start/end`、`adjust` | 批量 ≤10 个代码；窗口 ≤10 自然年 | ✅ `fetchHistoryBatch` |

- 字段：快照 `timestamp + item[]`（`thscode/last_price/price_change/price_change_ratio_pct/open/high/low/prev_price/volume/turnover`）；K 线 `timestamp + item[]`（`date_ms/open/high/low/close/volume/amount` 等，详见契约 §3.2）。
- 复权：`none / forward / backward`，默认 `forward`；指数无复权（U-2，接口不提供复权数据）。
- 分时：❌ 无公开端点（U-3）；盘中高频 🟡 端内专用。

### 1.2 估值

| 能力 | 端点 | 参数 | 状态 |
|---|---|---|---|
| 估值快照 | `GET /api/a-share/valuations/snapshot` | `thscodes` ≤10（逗号） | ✅ `fetchValuations` |

字段：`pe_ttm / pe_mrq / pb_mrq / ps_ttm / pcf_ttm`（全可空）。**无总市值/流通市值字段**（U-5），UI 不臆造。

### 1.3 财务

| 能力 | 端点 | 参数 | 状态 |
|---|---|---|---|
| 财务指标 | `GET /api/a-share/financials/indicators` | `thscode` + 报告期选项 | ✅ `fetchFinancials`（最近一期；5 组 23 项全展示） |
| 利润表 | `/api/a-share/financials/income-statements` | `thscode` + `period=annual\|quarterly` | ✅ `fetchIncomeStatement`（最近 20 期，`limit=20`） |
| 资产负债表 | `/api/a-share/financials/balance-sheets` | 同上 | ✅ `fetchBalanceSheet`（最近 20 期，`limit=20`） |
| 现金流量表 | `/api/a-share/financials/cash-flow-statements` | 同上 | ✅ `fetchCashFlowStatement`（最近 20 期，`limit=20`） |
| 三表批量 | `.../income-statements-batch` 等 3 个 | `thscodes` ≤10 + `period` | 🟡 实测可用（返回 `item[].item[]` 嵌套），本轮不接入、后续扩展 |

- 详情页「基本面」Tab 当前拼装：**公司概览**（代码表静态字段：名称/代码/交易所/类型/币种/上市日期）+ **估值** + **财务指标**。
- 公司资料（主营/简介）、一致预期：端点清单中**没有**对应公开接口，未验证、未接入；不要按想象补数据。

### 1.4 检索与代码表（股票/指数/基金共用）

| 能力 | 端点 | 参数 | 限制 | 状态 |
|---|---|---|---|---|
| 关键词搜索 | `GET /api/meta/tickers/search` | `q`（必填）、`asset_type`、`exchange`、`limit` | `limit` ≤50；非法 `asset_type` → `1003` | ✅ `searchTickers` |
| 全量代码表 | `GET /api/meta/tickers/list` | `asset_type`、`limit/offset` | `limit` ≤10000；全表 79072 条（8 页） | ⚪（仅排行探索用过） |
| 交易日历 | `GET /api/a-share/calendar/trading-days` | `start_date`/`end_date`（成对，yyyyMMdd） | 跨度 ≤10 年；省略 = 近一年；未来日期也返回 | ✅ `fetchTradingDays`（缓存 `trading_days_cache`） |

`asset_type` 枚举（10 个 leaf 值）：`a-share`、`a-share-index`、`fund-otc`、`fund-etf`、`fund-lof`、`fund-reits`、`forex`、`futures`、`futures-commodity-index`、`options`。**不含 `bond`**（搜索传 `bond` 返回 `1003`；债券仅作为基金持仓 `asset_type=stock|bond|fund` 出现）。

### 1.5 其他 A 股能力

| 能力 | 端点 | 状态 |
|---|---|---|
| 龙虎榜 / 涨停统计 / 连板天梯 / 异动 / 热股 | `/api/a-share/special-data/*` | ✅ 已接入（市场 → 市场数据；异动监控支持当前/历史，异动解读支持当日/历史区间） |
| 集合竞价 / 竞价机会 | `/api/a-share/auction/*`、`special-data/auction-*` | ✅ 已接入（市场 → 集合竞价，3 个 Tab：基准（可按日期筛选） / 机会 / 快照） |
| 涨跌停池 | `/api/a-share/special-data/{limit-up,limit-down,limit-break}-pool` | `date_ms` 必填（交易日毫秒，缺省 total=0）、page/size/sort | ✅ `fetchLimitUpPool/fetchLimitDownPool/fetchLimitBreakPool` |
| 龙虎榜机构详情 | `/api/a-share/special-data/dragon-tiger-stock-institution` | `thscode` + `date=yyyy-MM-dd`（可省略） | ✅ `fetchDragonTigerInstitution`（龙虎榜行「机构买卖」） |
| 个股公告列表 | `/api/news/notice/list` | `thscode` 必填、`classify` 分类、`ctime` 不透明游标 | ✅ `fetchStockNotices`（个股详情「资讯」Tab 公告列表） |
| 营业部战绩 | `/api/a-share/special-data/dragon-tiger-department-{classic-record,history}` | 经典按 `department_id`；历史 `page/size≤30/min_net_buy_amount` | ✅ `fetchDragonTigerDepartmentClassic/History`（`/department/:id`） |
| 期货仓单 | `/api/futures/warehouse-receipts/historical` | 只有在库合约可用（`CU2612.SHF` 等）；`start_date/end_date` | ✅ `fetchWarehouseReceipts`（`/futures/receipts`） |
| 复权因子 | `/api/a-share/corporate-actions/adjustment-factors` | 单只代码；仅除权除息事件 | ✅ `fetchAdjustmentFactors`（基本面 Tab「复权事件」，接口默认返回全部历史，客户端不截断） |
| 资金流 | `/api/a-share/capital-flow/*` | 🟡 端内专用 |
| 高频（分时） | `/api/a-share/high-frequency/*` | 🟡 端内专用 |

---

## 2. 指数

| 能力 | 端点 | 关键参数 | 限制 | 状态 |
|---|---|---|---|---|
| 指数快照 | `GET /api/a-share-index/prices/snapshot` | `thscodes` | 与 A 股同一套 500 分片（URL 限制） | ✅ `fetchIndexQuotes` |
| 指数 K 线 | `GET /api/a-share-index/prices/historical` | `interval=1d`、`start/end` | **只支持日 K**（周/月 ❌ U-1）；无复权 | ✅ `fetchHistory`（指数分支） |
| 批量指数 K 线 | `GET /api/a-share-index/prices/historical-batch` | `thscodes` + `interval`(**仅 1d**) + `start/end`(毫秒) | 3 指数一次拉齐；1w/1mo → 1003 | ✅ `fetchIndexHistoryBatch`（K 线对比图基准） |
| 个股反查指数/板块 | `GET /api/a-share-index/constituents/ths-index-list-by-stock` | `thscode` | 返回 `type`：`tszs`/`cn_concept`/`industry`/`region`（实测 24 条） | ✅ `fetchStockIndexList`（详情页「所属板块」） |
| 成分股 | `GET /api/a-share-index/constituents/ths-stock-list` | 指数代码 | 一次 300 条；仅 `thscode/ticker/name`，行情需另拉快照 | ✅ `fetchIndexConstituents` |
| 指数目录 | `GET /api/a-share-index/catalog/ths-index-list` | `tag` | `cn_concept` 390 / `industry` 320 / `region` 33 / `tszs` 105；无分页；仅 `thscode/name` | ✅ `fetchIndexCatalog(tag:)`（指数总览三板块 Tab） |
| 新概念 | `GET /api/a-share-index/baseinfo/new-concepts` | — | — | 🟡 |

指数不展示估值/财务（接口无该能力）；详情页保持单列滚动（盘口 → 成分股 → K 线）。

---

## 3. 基金

| 能力 | 端点 | 限制 | 状态 |
|---|---|---|---|
| 基金档案（公司/经理/成立日/规模） | `GET /api/fund/profile/detail` | `thscode`（支持 .OF） | ✅ `fetchFundProfile` |
| 前十大持仓 | `GET /api/fund/portfolio/holdings` | 报告期可选 | ✅ `fetchFundHoldings` |
| 净值快照 | `GET /api/fund/market/snapshot` | 单值或逗号；批量 ≤100（超 `1003`）；仅场内 ETF/LOF，`.OF` → `3004` | ✅ `fetchFundSnapshot(s)` |
| 历史净值（场内价格，前复权） | `GET /api/fund/market/historical` | 单只；窗口 ≤5 自然年；仅场内 ETF，`.OF` → `3004` | ✅ `fetchFundPriceHistory` |
| 批量历史净值 | `GET /api/fund/market/historical-batch` | 同上；`thscodes` ≤10、`interval` 仅 `1d` | ✅ `fetchFundPriceBatch`（批量对比） |
| 区间收益（8 档 + 同类均值/排名） | `GET /api/fund/performance/returns` | `thscode` | ✅ `fetchFundReturns` |
| 最大回撤（8 档） | `GET /api/fund/performance/drawdowns` | `thscode` | ✅ `fetchFundDrawdowns` |
| 业绩指标历史（RSI/唐奇安/PE 分位） | `GET /api/fund/performance/indicators-historical` | `start`/`end` 毫秒 | ✅ `fetchFundIndicatorHistory` |
| 资产配置（股/债/现金/其他） | `GET /api/fund/portfolio/asset-allocation` | `thscode` | ✅ `fetchFundAssetAllocation` |
| 行业配置（报告期 + 占比） | `GET /api/fund/portfolio/industry-allocation` | `thscode` | ✅ `fetchFundIndustryAllocation` |
| 股债历史 | `/api/fund/portfolio/stock-history`、`bond-history` | 先取 `stock/bond-report-dates`，`end_date` 为 `yyyy-MM-dd` | ✅ `fetchFundStockHistory` / `fetchFundBondHistory` |
| 基金诊断（1/3/5 年五维评分） | `GET /api/fund/diagnostics/detail` | `thscode` | ✅ `fetchFundDiagnostics` |
| 持有人结构 / 前十大持有人 | `GET /api/fund/holders/{detail,top}` | `merge_scope=all`、`limit` | ✅ `fetchFundHolderSummary` / `fetchFundTopHolders` |
| 基金经理（资料/经历/风格/业绩） | `GET /api/fund/managers/{detail,experience,investment-style,performance}` | `manager_id`（来自 profile） | ✅ `fetchFundManagerProfile/Experience/Style/Performance` |
| 基金财务（指标/利润表/资产负债表） | `GET /api/fund/financials/{indicators,income-statements,balance-sheets}` | 85 期（季度） | ✅ `fetchFundFinancials` / `fetchFundIncomeStatement` / `fetchFundBalanceSheet` |
| 基金公司 | `GET /api/fund/companies/detail` | `company_id`（来自 profile） | ✅ `fetchFundCompany` |
| 净值曲线 | `GET /api/fund/performance/nav` | `range` 8 档、`nav_type=unit|adj`；`nav_date` 毫秒；场外 `.OF` 的唯一走势来源 | ✅ `fetchFundNav` |
| 净值快照（单日） | `GET /api/fund/performance/nav-snapshot` | 1–20 只；场内/场外均可 | ✅ `fetchFundNavSnapshots`（自选 `.OF` 净值兜底） |
| 历史分红 | `GET /api/fund/corporate-actions/dividends` | `thscode` | ✅ `fetchFundDividends` |
| 基金募集（募集列表） | `GET /api/fund/offerings/list?subscribe=active|upcoming` | 仅代码/募集起止日，**无名称字段** | ✅ `fetchFundOfferings`（按状态切换） |
| 基金资讯 | `GET /api/fund/news/article-list` | 游标分页（`has_more`） | ✅ `fetchFundNewsPage`（详情卡 3 条 + 全量页滚动加载） |
| 全量标的表 | `GET /api/meta/tickers/list` | 79072 条、8 页 | ✅ `fetchTickerCatalogPage`（后台构建本地索引） |
| 持仓报告期列表 | `GET /api/fund/portfolio/{stock,bond}-report-dates` | `report_type=quarter` | ✅ `fetchFundReportDates` |
| ETF 资金流 | `GET /api/fund/etf-flow/net-inflow-historical` | 公开 Key → `2004` | ❌ 端内专用（U-21） |
| 基金在线回测 | `GET /api/fund/backtest/{result,indicators}` | 条件 JSON；频率仅 WEEKLY/MONTHLY；指标 4 项 | ✅ `fetchFundBacktest/fetchFundBacktestIndicators`（基金详情「在线回测」） |
| QDII 额度 | `GET /api/fund/quota/{summary,list}` | summary tab 5 类（nazhi100/meigukeji/biaopu/yatai/ouzhou）；list tab 4 类（remen/meiguo/yatai/ouzhou）；金额为原样字符串 | ✅ `fetchQdiiQuotaSummary/fetchQdiiQuotaList` |

### 3.9 港股与期货（补充）

| 能力 | 端点 | 参数 | 状态 |
|---|---|---|---|
| 港股新股申购列表 | `GET /api/hk-share/ipo/application-list` | `page`（实测第 1 页 50 条 + `pagination`） | ⚪ 可接，未实现（暂无港股模块） |
| 期货仓单 | `GET /api/futures/warehouse-receipts/historical` | `thscode` 在库合约 + 日期区间 | ✅ `fetchWarehouseReceipts` |

> 注意：`docs/llms-full.txt` 中没有「招股详情 issue-detail」，只有 `ipo/calendar-list`（A 股）与港股 `application-list`/`calendar-list`；此前 catalog 里的「招股详情」不存在，已从计划里移除。

基金没有 K 线（走净值），详情页为独立页面 `/fund/:thscode`，不复用股票双 Tab。

---

## 4. 客户端接线索引

| 能力 | Client 方法（`lib/core/network/hithink_client.dart`） | Repository / Provider |
|---|---|---|
| A 股快照 | `fetchQuotes` | `QuoteRepository.loadQuotes` |
| 指数快照 | `fetchIndexQuotes` | `QuoteRepository.loadQuotes(isIndex: true)` |
| 单标的 K 线 | `fetchHistory` | `QuoteRepository.loadHistory` |
| 批量 K 线 | `fetchHistoryBatch` | 周/月兜底 |
| 估值 | `fetchValuations` | `QuoteRepository.loadValuations` |
| 财务指标 | `fetchFinancials` | `stockFinancialsProvider` |
| 成分股 | `fetchIndexConstituents` | `indexConstituentsProvider` |
| 指数批量 K 线 | `fetchIndexHistoryBatch` | `compareBenchmarksProvider`（K 线对比图） |
| 个股所属指数 | `fetchStockIndexList` | `stockIndexRefsProvider`（详情页「所属板块」） |
| 基金档案/持仓/快照 | `fetchFundProfile/fetchFundHoldings/fetchFundSnapshot(s)` | `fund_providers` |
| 基金收益/回撤/配置/诊断 | `fetchFundReturns/fetchFundDrawdowns/fetchFundAssetAllocation/fetchFundIndustryAllocation/fetchFundDiagnostics` | `fund_providers`（详情页三 Tab） |
| 集合竞价快照 | `fetchAuctionSnapshots` | `auctionSnapshotProvider`（集合竞价页 / 详情页竞价卡） |
| 竞价基准 | `fetchShortTermBenchmark` | `auctionBenchmarkProvider`（集合竞价页） |
| 竞价机会 / 日期 | `fetchAuctionOpportunities` / `fetchAuctionOpportunityDates` | `AuctionOpportunitiesView`（集合竞价页 Tab）/ `auctionOpportunityDatesProvider` |

---

## 5. 硬限制速查

1. 批量代码：历史 K 线 / 估值 ≤10；A 股/指数快照按 500 分片（600 成功、650 HTTP 400，URL ≈8KB）；基金快照 ≤100。
2. 历史窗口 ≤10 年；单标的 `interval` 仅 `1d`。
3. 指数周/月 K 线 ❌（U-1）；指数批量 K 线仅 `1d`；分时 ❌（U-3）；估值无市值字段（U-5）。
4. 搜索 `limit` ≤50；代码表 `limit` ≤10000。
5. 资讯：公告按个股维度可列表、正文按链接类型分流：密文走 `article/detail`，旧版/专题走 WebView 或浏览器；`hot-list` 的 `tab_id` 已废弃（传即 `1002`，U-20），只能单流 `cursor` 翻页。

---

## 6. 资产类型 × 详情能力矩阵（2026-12-15 调研）

> 标的检索 / 代码表只有 10 个叶子 `asset_type`，**没有「大类」字段**；「三大类」仅指行情快照的三个数据域（A 股 / 指数 / 基金）。下表按叶子类型记录 API 层可取的详情能力与客户端详情页现状；客户端仅对已有详情页的类型开放点击（`Instrument.hasDetailPage`）。

| `asset_type`（wire） | 中文 | 行情 / K 线 | 档案 / 基本面 / 特色 | 客户端详情页 | 说明 |
|---|---|---|---|---|---|
| `a-share` | A 股 | 快照；单标的日 K、批量日/周/月 K；前/后复权 | 估值快照、财务指标与三表、公告、龙虎榜/热榜机构、集合竞价、所属板块、复权因子等 | ✅ `/stock/:thscode`（行情 / 资讯 / 基本面三 Tab） | 已接入 |
| `a-share-index` | 指数 | 快照；仅日 K；批量仅 `1d`；无复权 | 成分股、指数目录、个股反查、所属板块 | ✅ `/stock/:thscode`（个股详情指数分支） | 已接入（U-1 / U-2） |
| `fund-etf` | 场内 ETF | 行情快照、历史日线（仅 ETF）、批量日线；净值曲线/快照 | 档案、持仓与配置、诊断、持有人、经理、公司、财务、回测、资讯、募集、分红 | ✅ `/fund/:thscode` | 已接入 |
| `fund-lof` | 场内 LOF | 快照可用；历史日线 `3004`；净值可用 | 同上 | ✅ `/fund/:thscode` | 已接入（U-21：历史日线仅 ETF） |
| `fund-reits` | REITs | 快照与历史日线 `3004`；净值曲线/快照可用 | 同上 | ✅ `/fund/:thscode` | 已接入（走势走净值，U-21） |
| `fund-otc` | 场外基金（`.OF`） | 无行情（`3004`）；净值曲线/快照可用 | 同上 | ✅ `/fund/:thscode` | 已接入（U-21） |
| `futures` | 期货 | 分时与日 K（端外分时仅当日、K 线仅日 K；端内全周期）；主力/连续/次级合约 | 合约详情/列表、持仓、基差、仓单、交易日历；F10 端内专用 | ❌ 未建详情页 | 行情公开可接，客户端未接入；搜索结果置灰 |
| `futures-commodity-index` | 期货商品指数 | 同期货行情（如 `850002.TI`） | 商品指数合约列表 | ❌ 未建详情页 | 同上 |
| `options` | 期权 | 分时与日 K（端外分时仅当日、K 线仅日 K） | 合约详情/列表、品类、交易日历 | ❌ 未建详情页 | 公开可接，客户端未接入；搜索结果置灰 |
| `forex` | 外汇 | 无行情 / 详情端点 | 无 | ❌ | 仅代码表/搜索可见（U-24） |

- 客户端点击规则：`a-share` / `a-share-index` → `/stock/:thscode`，`fund-*`（ETF / LOF / 场外基金 / REITs）→ `/fund/:thscode`，点击同时写入最近搜索；其余类型展示细分标签但置灰、副标题「暂无详情页」、不写最近搜索。
- 债券不是独立资产类型，不在搜索枚举中，无独立详情页。
