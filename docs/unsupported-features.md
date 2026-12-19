# 能力缺口与「不支持功能」登记

> 一句话规则：**遇到「不支持 / 做不了」先查接口契约与实测，确认是不是 API 硬限制；没确认的一律登记到本文件，标注证据与后续优化，不当成永久阻塞。**

## 1. 登记流程

1. **先排查，再下结论**
   - 查 `docs/api-contract.md` 的参数表与 `docs/api-contract.md` 附录 A 的 Availability（`公开` / `端内专用，客户端可用`）；
   - 有真实 Key 时实测一次（记录请求、错误码、响应片段）；没有 Key 就把状态标为 **待验证**，不要写成「接口不支持」。
2. **按三类归档**
   - **明确不支持**：契约或实测给出否定结论，附证据（文档小节 / `code=...`）；
   - **未承诺 / 待验证**：契约没写、或只写了「结构与 A 股一致」这类含糊表述；
   - **客户端待办**：与 API 无关，是我们自己没实现。
3. **每条必须写清**：现象与影响、证据、当前绕过方案、后续优化项（可执行的一句话）。
4. **唯一事实来源**：结论写在本文件；README / `docs/development-plan.md` 只放链接，不重复结论。
5. **关闭即删除**：能力补齐 / 确认无缺口 / 用户决定不做（如快讯本地缓存）时，直接删除条目，编号不复用；
   实测过程挪到 [`debug-records.md`](debug-records.md)，产品口径进 `api-contract.md` / `feature-catalog.md`。

## 2. 登记表

### U-1 指数周/月 K 线 —— ✅ 已确认不支持（2026-12-04 实测）

| 项 | 内容 |
| --- | --- |
| 现象 | 指数详情固定日 K，周期与复权选择器都不展示 |
| 证据 | 实测 `GET /api/a-share-index/prices/historical?thscode=000300.SH&interval=1w`（及 `1mo`）→ `code=1003`，`message="Parameter value out of range: interval (only 1d is supported)"`；`interval=1d` 正常返回 137 根。与 §3.2「单标的 historical 仅支持 1d」一致 |
| 影响 | 指数只能看日 K，无法看周/月 |
| 绕过 | 用日 K 观察；周/月需求暂缺 |
| 后续 | 维持「指数仅日 K」，不引入客户端聚合（2026-12-04 产品决定：只做 API 支持部分）。若产品坚持要指数周/月，只能重新评估本地聚合 |

### U-2 指数复权 —— ✅ 接口不提供（2026-12-14 复核）

| 项 | 内容 |
| --- | --- |
| 现象 | 指数历史行情没有复权数据：`/api/a-share-index/prices/historical` 只支持 `1d`，未定义 `adjust` 参数 |
| 证据 | 2026-12-14 实测：`adjust=forward/backward/none` 与省略 `adjust` 均 `code=0`、227 根，`close_price` 序列 md5 完全相同（`6e1a1be5…`）；返回字段仅 `date_ms/volume/turnover/open_price/high_price/low_price/close_price`，无复权标记与「前收盘」字段。`api-contract.md` §3.2 也未列指数 `adjust` |
| 影响 | 指数详情不展示复权选择器，K 线固定不复权（`AdjustType.none`） |
| 绕过 | 指数非可交易证券，复权无业务含义；直接用不复权日 K 观察 |
| 后续 | 若上游新增指数复权字段/参数，再评估接入并同步 `api-contract.md` |

### U-3 分时图 —— ✅ 已确认不可用（2026-12-04 实测）

| 项 | 内容 |
| --- | --- |
| 接口 | `GET /api/a-share/high-frequency/intraday`（另见 `/historical`），清单标「端内专用」 |
| 实测 | `GET .../intraday?thscode=600519.SH` → `code=2004`，`message="该数据为同花顺AI客户端专用…"`；REST + 公开 Key 不可用 |
| 影响 | 详情页暂无分时折线，只能看日 K 蜡烛 |
| 后续 | 需要分时只能接入同花顺 AI 客户端 / 其 SDK，或换数据源；在拿到可用通道前不排期 |

### U-5 估值缺总市值/流通市值 —— 接口字段缺失

估值接口只返回 `pe_ttm / pe_mrq / pb_mrq / ps_ttm / pcf_ttm`，没有总市值、流通市值字段；不臆造，估值卡只展示实际返回的 5 个比率。

### U-13 日期区间异动解读 —— 上游数据源不稳定（2026-12-07 实测）

| 项 | 内容 |
| --- | --- |
| 接口 | `GET /api/news/anomaly/analysis` |
| 现象 | 部分日期区间返回 `code=5003 Data source unavailable`；单个交易日可正常返回，周末返回空列表 |
| 证据 | 2026-12-07 实测：`begin_date=2026-11-01&end_date=2026-11-15`、`11-20~12-06` 均 `5003`；`2026-12-01` 单日 1187 条、`2026-11-20` 1840 条。单日响应可达 1000+ 条长文本，接口无分页，曾出现响应过大被客户端 20s 超时截断 |
| 影响 | 历史异动解读只能按可用交易日展示；5003 时页面显示「数据源暂不可用」 |
| 绕过 | 默认只查单个交易日、单次跨度 ≤30 天；5003 时提示换日期或稍后重试 |
| 后续 | 若上游恢复稳定，评估按日期缓存可用性、相邻日期预取或官方分页参数 |

### U-14 异动监控接口忽略日期参数 —— 只做「监控中 / 历史」两态（2026-12-07 实测）

| 项 | 内容 |
| --- | --- |
| 接口 | `GET /api/a-share/special-data/abnormal-monitor-list` |
| 现象 | 传 `start_date`/`end_date` 后 `total` 仍为 750、内容不变；`state=history` 才有分页（`page`/`size`），`state=current` 仅 7 条 |
| 影响 | 异动页不做日期筛选，只能「监控中 / 历史」切换；历史页用无限滚动 |
| 绕过 | 客户端按 `state` 取数，历史用 `page/size` 翻页；日期筛选暂不做 |

### U-15 龙虎榜仅最近交易日 —— 盘前回退上一交易日（2026-12-07 实测）

| 项 | 内容 |
| --- | --- |
| 接口 | `GET /api/a-share/special-data/dragon-tiger-list`、`.../dragon-tiger-stock-institution` |
| 现象 | `date` 可省略（服务端取上一交易日）；显式传非交易日 → `code=1002`；只支持一年内；当日榜单收盘后才发布 |
| 影响 | 页面无日期选择器，只能看最近交易日；盘前/盘后/周末同一份数据 |
| 绕过 | `MarketClock.dragonTigerDate()`：盘前（09:00 前）回退最近交易日；机构详情同日期；页面标注交易日期 |

### U-17 游资榜机构字段稀疏（2026-12-08 实测）

| 项 | 内容 |
| --- | --- |
| 接口 | `GET /api/a-share/special-data/dragon-tiger-list?board_type=hot_money` |
| 现象 | `hot_money_items[].rows` 多数只有 `org_net_value`，`org_net_rate` / `org_buy_num` / `org_sell_num` 为 null |
| 影响 | 游资榜个股弹层的机构区只能展示有值的字段 |
| 绕过 | 逐字段判空；机构字段全空时不渲染区块 |

### U-18 集合竞价快照盘前无数据 —— 以 `data_status` 判就绪（2026-12-07 实测）

| 项 | 内容 |
| --- | --- |
| 接口 | `GET /api/a-share/auction/snapshot` |
| 现象 | 盘前（00:2x）`data_status=final` 但 `item` 为空 / `total=0`；文档写 `data_status` 取值 `final/live` |
| 影响 | 客户端曾只认 `ready`，出现「竞价数据未就绪」误报 |
| 绕过 | `final/live/ready/''` 均视为就绪；`total=0` 展示空态 |

### U-20 热门话题 `hot-list` 的 `tab_id` 已废弃（2026-12-08 实测；官方文档已移除该参数）

| 项 | 内容 |
| --- | --- |
| 接口 | `GET /api/news/topic/hot-list` |
| 现象 | 旧文档写 `tab_id` 必填（1–9），实测 2026-12-08 起**传任何 `tab_id`（含 `1`）都返回 `{"code":1002,"message":"Invalid parameter format"}`**；当前官方文档已移除 `tab_id`，仅保留 `cursor`、`limit` 1–10、`important_only`，`limit` 只约束普通条目、置顶条目额外返回，`next_cursor` / `has_more` 显式给出 |
| 影响 | 栏目过滤能力已下线，无法按栏目筛选；客户端单流列表与翻页正常 |
| 绕过 | 客户端不再传 `tab_id`，改用单流 + `cursor` 翻页（`NewsFeedController`），按 `has_more` / `next_cursor` 继续；栏目过滤无替代参数 |

### U-21 基金行情覆盖范围（2026-12-08 / 2026-12-10 实测）

| 项 | 内容 |
| --- | --- |
| 接口 | `GET /api/fund/market/snapshot`、`GET /api/fund/market/historical`；A 股 `prices/snapshot\|historical` |
| 现象 | 场外基金 `.OF`（如 `000001.OF`）返回 `3004 This fund does not support market data`；A 股端点返回 `1002`（`Invalid parameter format: thscodes` / `Unknown thscode`）。批量混入 `.OF` 时被静默省略、其余目标 `code=0`；场内 ETF/LOF 正常（快照支持 ETF/LOF，日线仅 ETF） |
| 影响 | 场外基金无实时行情与历史 K 线，不能画场内价格走势；场内基金中仅 ETF 有历史日线 |
| 覆盖矩阵 | 快照 `market/snapshot`：ETF/LOF/封闭式可用，REITs `3004`；历史 `market/historical` 与批量 `historical-batch`：仅 ETF 可用（LOF/封闭式/REITs `3004`，批量静默省略）；`performance/nav-snapshot`：场内 ETF/LOF/REITs 与场外 `.OF` 均可用（净值口径，无净值日期） |
| 绕过 | 用 `performance/nav` 净值序列（`range` 8 档、`nav_type=unit\|adj`）代替；详情页头部以最新单位净值兜底并提示；`fundPriceHistoryProvider` 仅对 `.SH/.SZ` 发起 |

### U-22 基金资产配置 `report_date_ms` 恒为 null（2026-12-09 实测）

| 项 | 内容 |
| --- | --- |
| 接口 | `GET /api/fund/portfolio/asset-allocation` |
| 现象 | 文档要求返回多报告期 `report_date_ms`，实测（如 `510300.SH`）`item[]` 多行但 `report_date_ms` 全为 null，客户端无法区分报告期 |
| 影响 | 资产配置只能展示一个报告期，报告期胶囊切换无意义 |
| 绕过 | 模型仅在「多行且全部 `report_date_ms == null`」时保留首个报告期，胶囊自动隐藏；上游修复返回日期后自动恢复多期切换 |

### U-23 财报/业绩事件日历标记（未接入，2026-12-11 调研）

- 证据：新版 API 文档无「财报预约披露/业绩预告」结构化接口；`/api/news/notice/list` 只返回公告标题+日期（`classify` 仅 `all`），财报日需按标题文本匹配（如“季度报告/半年度报告/年度报告”），存在误报与缺报。
- 可用：`/api/a-share/corporate-actions/adjustment-factors` 提供结构化 `ex_date_ms`（除权除息，可作可靠标记）；公告列表已接入，可看发布日期。
- 现状：K 线已接入「除权除息」日标记与 tooltip 说明（2026-12-17）；财报/业绩事件标记仍不做。

### U-24 外汇无详情 / 行情端点、债券非独立资产类型（2026-12-15 调研）

- 证据：标的目录 `asset_type` 的 10 个 leaf 值含 `forex`，`meta/tickers/search` 可检索外汇代码；但公开 API 业务域只有 `a-share` / `a-share-index` / `fund` / `futures` / `options` / `hk-share` / `meta` / `news`，没有 `/api/forex/*` 的行情或详情端点。债券不在搜枚举中（传 `bond` → `1003`），`bond` 仅作为基金持仓 `asset_type=stock|bond|fund` 的字段值出现。
- 影响：外汇标的只能搜索出代码与类型标签，无法进入详情、无行情数据；债券不能作为独立标的搜索。
- 绕过：搜索结果仅对客户端已有详情页的类型开放点击（A 股 / 指数 / 基金，见 `docs/api-inventory.md` §6）；期货 / 商品指数 / 期权 / 外汇置灰并标注「暂无详情页」；类型过滤条不含 `bond`，新增「商品指数」与枚举对齐。

## 3. 与其它文档的关系

- 接口事实：`docs/api-contract.md`（含附录 A）
- 排期与未完成项：[`todo.md`](todo.md)；历史开发计划见 [`development-plan.md`](development-plan.md)（仅作过程记录）
- 已知限制的用户口径：`README.md`「已知限制」段
