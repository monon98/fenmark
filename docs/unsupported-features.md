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

## 2. 登记表

### U-1 指数周/月 K 线 —— ✅ 已确认不支持（2026-12-04 实测）

| 项 | 内容 |
| --- | --- |
| 现象 | 指数详情固定日 K，周期与复权选择器都不展示 |
| 证据 | 实测 `GET /api/a-share-index/prices/historical?thscode=000300.SH&interval=1w`（及 `1mo`）→ `code=1003`，`message="Parameter value out of range: interval (only 1d is supported)"`；`interval=1d` 正常返回 137 根。与 §3.2「单标的 historical 仅支持 1d」一致 |
| 影响 | 指数只能看日 K，无法看周/月 |
| 绕过 | 用日 K 观察；周/月需求暂缺 |
| 后续 | 维持「指数仅日 K」，不引入客户端聚合（2026-12-04 产品决定：只做 API 支持部分）。若产品坚持要指数周/月，只能重新评估本地聚合 |

### U-2 指数复权 —— 产品规则（非接口限制）

指数不是可交易证券，复权没有业务含义；详情页隐藏复权下拉，provider 侧强制 `AdjustType.none`。若将来产品要求，再单独评估。

### U-3 分时图 —— ✅ 已确认不可用（2026-12-04 实测）

| 项 | 内容 |
| --- | --- |
| 接口 | `GET /api/a-share/high-frequency/intraday`（另见 `/historical`），清单标「端内专用」 |
| 实测 | `GET .../intraday?thscode=600519.SH` → `code=2004`，`message="该数据为同花顺AI客户端专用…"`；REST + 公开 Key 不可用 |
| 影响 | 详情页暂无分时折线，只能看日 K 蜡烛 |
| 后续 | 需要分时只能接入同花顺 AI 客户端 / 其 SDK，或换数据源；在拿到可用通道前不排期 |

### U-4 K 线跨区间分页 —— ✅ 已实现（2026-12-04，保留记录）

| 项 | 内容 |
| --- | --- |
| 现象 | 查询固定 240 天，视窗内可平移；滑到最早一根后不再拉取更早数据 |
| 证据 | 纯客户端实现范围：`QuoteRepository.loadHistory` 已支持任意 `start/end` 并有缓存，接口无限制 |
| 影响 | 回看历史只有约一年 |
| 绕过 | 无；视窗内平移已缓解「240 根挤一屏」 |
| 后续 | 已实现：`PannableKlineChart.onLoadEarlier` + 详情页 `_loadEarlier` 按 earliest-1d 向前拉 240 天，按 timestamp 去重并拼到头部；视窗按右端时间戳定位，不跳；连续不足 40 根视为到底 |

### U-5 估值缺总市值/流通市值 —— 接口字段缺失

估值接口只返回 `pe_ttm / pe_mrq / pb_mrq / ps_ttm / pcf_ttm`，没有总市值、流通市值字段；不臆造，估值卡只展示实际返回的 5 个比率。

### U-6 真实 Key 探针记录（2026-12-04）

| 项 | 内容 |
| --- | --- |
| 请求 | `GET https://fuyao.aicubes.cn/api/a-share/prices/snapshot?thscodes=600519.SH` |
| 结果 | `HTTP 200`，`code=2003`，`message="Invalid or revoked API key"`；把同一 Key 放进 `Authorization: Bearer` 时返回 `code=2003 "Missing X-api-key"` |
| 结论 | 服务端只认 `X-api-key` 头；首个 Key 被判定为无效/已吊销（已换新 Key，探针通过） |
| 契约核对（新 Key） | 快照 / 单标的日线 / 批量周·月线 / 估值 / 搜索 / 指数快照全部 `code=0`，返回字段与 `api-contract.md` 一致；指数历史仅 `1d`（见 U-1），分时 `code=2004`（见 U-3） |
| 代码侧动作 | 业务码 2003 统一映射为 `AuthError`（此前会落成 `BusinessError`，UI 不给「检查 API Key」入口） |

### U-7 基金净值区间查询 —— 参数无效（2026-12-04 实测）

| 项 | 内容 |
| --- | --- |
| 请求 | `GET /api/fund/performance/nav?thscode=510300.SH&start=<30 天前 ms>&end=<now ms>` |
| 结果 | `code=0`，但无论区间都只返回 1 条（`nav_date/unit_nav/adj_nav`） |
| 结论 | 服务端不支持区间批量，只能逐日单点取；净值曲线暂不做（成本高、无批量） |
| 绕过 | 基金详情只展示档案里的 `unit_nav` 与实时快照；若后续要曲线，需按交易日逐点拉取并落库 |
| 代码侧动作 | `fetchFundProfile/Holdings/Snapshot` 已接入；未实现 nav 批量 |

## 3. 与其它文档的关系

- 接口事实：`docs/api-contract.md`（含附录 A）
- 排期：`docs/development-plan.md`（D-1 待办与 Wave 3 收口）
- 已知限制的用户口径：`README.md`「已知限制」段

### U-8 快照批量上限 —— 文档写 ≤10，实际由 URL 长度决定（2026-12-04 实测）

| 项 | 内容 |
|---|---|
| 现象 | `a-share/prices/snapshot`、`a-share-index/prices/snapshot` 传 600 个 `thscodes` 返回 `code=0` 且条数与请求一致；传 650 个返回 HTTP 400（Tomcat HTML 页，无业务码）。`api-contract.md` 只写「批量 ≤10」，未说明快照的真实上限。 |
| 证据 | 真实 Key（2026-12-04）：20/30/50/100/300/500/600 全成功；650、700 → HTTP 400，URL 长度约 7.9KB/8.5KB（600 时约 7.3KB）。基金快照 `fund/market/snapshot` 单次超过 100 个返回 `code=1003`。 |
| 绕过 | 客户端 `AppConfig.snapshotBatchLimit=500`（A 股/指数）、`fundSnapshotBatchLimit=100`（基金），超出自动分片；成分股 300 只、自选常规规模均一次请求完成。 |
| 后续 | 若服务端调整 URL 限制需重测；不要把 10 当作快照上限（历史/估值的 `thscodes` 仍为 ≤10）。 |
### U-9 公告列表 —— 已接入（2026-12-09 复核关闭）

| 项 | 内容 |
| --- | --- |
| 现象 | 平台已开放 `GET /api/news/notice/list`（个股维度，`thscode` 必填，`ctime` 游标），`notice/detail` 的 `seq` 由列表给出 |
| 证据 | 2026-12-09 实测 `notice/list?thscode=300033.SZ&ctime=0&limit=2&classify=all` 返回 `code=0`、真实公告与 `total/types/next_ctime`；无效 `seq` 仍返回 `3001` |
| 影响 | 已无此限制；公告以个股为维度浏览，资讯页不再保留公告频道 |
| 处理 | 个股详情「资讯」Tab：分类 chips + 游标分页 → `notice/detail`；`docs/llms-full.txt` 已同步说明 |
| 后续 | 公告正文仍走 HTML 解读；PDF 渲染不在本缺口内 |

### U-10 快讯栏目词表 —— 已关闭（2026-12-14 复核）

| 项 | 内容 |
| --- | --- |
| 现象 | 早期判断 `tag_id` 无公开词表、客户端固定使用 21103 单一栏目 |
| 证据 | 2026-12-14 用真实 Key 实测六个栏目均返回 20 条：`21103` A股 / `21105` 港股 / `21107` 美股 / `33775` 期货 / `21111` 异动 / `34843` 公告；其他 id（`1`/`100`）返回 `code=0` 空列表。`docs/api-contract.md` §3.4 已公开词表 |
| 处理 | 客户端六栏目切换已实现（`news_page.dart` 的 `_ChannelTabBar` + `flashTagProvider`），无需改动 |
| 后续 | 上游新增/调整栏目时，同步 `api-contract.md` 与客户端栏目常量 |

补充（`seq` 规则，与栏目词表无关）：首屏 `seq` 传字符串 `0`，其余非法值返回 `1002`；翻页传上一页最后一条 `seq`。

### U-12 快讯本地缓存 —— 暂缓（2026-12-04 用户决定）

| 项 | 内容 |
| --- | --- |
| 现象 | 快讯每次进入都重新拉取，离线时无内容 |
| 现状 | 用户明确「缓存优先级不高，先不做」，仅保留下拉 + 60s 定时刷新 |
| 后续 | 若做：统一 `news_cache(kind,key,payload,fetched_at)` 表，首屏缓存 + TTL 3–5 分钟，先渲染旧数据再后台刷新 |

### U-11 资讯正文 —— 接口设计边界（2026-12-05 结论）

| 项 | 内容 |
| --- | --- |
| 原因 | `hot-list` 是**热门深度专题聚合**接口：条目 `url` 指向 `news.10jqka.com.cn/deep-topic/...` 网页，不是文章；`article/detail` 只接受**资讯页密文 id**（`d99f...shtml` 末段），且需先有资讯页 URL；个股 `timeline-list.jump_url` 是旧版 `c...shtml`，旧 id 传 `encoded_seq` 返回 `1002`。三者之间没有「专题 → 子文章 id」的公开映射。 |
| 绕过 | 详情页展示接口原始 `code/message` + 摘要兜底；**专题页/旧版文章页已用 WebView 内嵌阅读**（`/news/web`，`webview_flutter`），另保留「浏览器打开」；HTML 抓取方案未采用。 |
| 后续 | 等端上/官方提供专题子条目 id 或 HTML 渲染接口 |

### U-11 资讯正文 —— 仅新版密文文章页可展开

| 项 | 内容 |
| --- | --- |
| 现象 | 点资讯「原文」只能看到标题/摘要；专题与旧版文章页没有站内正文 |
| 证据 | `hot-list` 的 `url` 全是 `https://news.10jqka.com.cn/deep-topic/topic/dt_...`（`type=DEEP_TOPIC`，无 summary/content 字段）；`timeline-list` 的 `jump_url` 是旧版 `c682566591.shtml`，喂 `article/detail` 返回 `1002 Invalid parameter format`；只有 `/d99f04512552460424c.shtml` 这类新版密文 id 能取到正文 |
| 影响 | 接口只对密文文章页给正文；专题/旧版页需网页渲染 |
| 绕过 | 密文 → `article/detail`；专题/旧版页 → WebView 内嵌（`/news/web`）或浏览器打开；正文接口失败时展示 `code/message` 原始原因 |
| 后续 | 若拿到新版 id 来源（如快讯 `encoded_url`），可逐步覆盖更多文章 |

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

### U-16 热榜排名走势窗口上限一年（2026-12-08 实测）

| 项 | 内容 |
| --- | --- |
| 接口 | `GET /api/a-share/special-data/hot-stock-rank-trend` |
| 现象 | `start_date`/`end_date` 跨度 ≤ 1 年；不截断 Top30；未入榜自然日缺 `rank` |
| 影响 | 个股详情「排名走势」只提供 30 天 / 1 年两档；缺 rank 的点跳过 |
| 绕过 | 默认近 30 天，可切 1 年；空窗不绘制并在页脚说明 |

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

### U-19 导出落点的平台差异（2026-12-08 实测）

| 项 | 内容 |
| --- | --- |
| 现象 | Android 10+ 才能写公共「下载」（MediaStore）；<10 只能落应用外部目录；macOS 沙盒默认无权写 `~/Downloads`；无系统分享面板 |
| 影响 | 各平台文件位置不同；macOS 未声明 entitlement 会写失败 |
| 绕过 | Android 走 `saveDownload`（29+ MediaStore、<29 应用外部目录）；桌面 Downloads；iOS 文件 App；macOS 已声明 `security.files.downloads.read-write`；重名自动编号 |

### U-20 热门话题 `hot-list` 的 `tab_id` 已废弃（2026-12-08 实测）

| 项 | 内容 |
| --- | --- |
| 接口 | `GET /api/news/topic/hot-list` |
| 现象 | 文档写 `tab_id` 必填（1–9），实测 2026-12-08 起**传任何 `tab_id`（含 `1`）都返回 `{"code":1002,"message":"Invalid parameter format"}`**；不带参数 `code=0`，`limit` 最大 10 且服务端多返 1 条探测 `has_more`，`next_cursor` 可用 |
| 影响 | 客户端按 10 个栏目并发拉取全部失败，热门话题列表显示「发生未知错误」 |
| 绕过 | 改为单流 + `cursor` 翻页（`NewsFeedController`）；栏目过滤不可用，等上游恢复后再评估 |

### U-21 基金行情覆盖范围（2026-12-08 / 2026-12-10 实测）

| 项 | 内容 |
| --- | --- |
| 接口 | `GET /api/fund/market/snapshot`、`GET /api/fund/market/historical`；A 股 `prices/snapshot\|historical` |
| 现象 | 场外基金 `.OF`（如 `000001.OF`）返回 `3004 This fund does not support market data`；A 股端点返回 `1002`（`Invalid parameter format: thscodes` / `Unknown thscode`）。批量混入 `.OF` 时被静默省略、其余目标 `code=0`；场内 ETF/LOF 正常（快照支持 ETF/LOF，日线仅 ETF） |
| 影响 | 场外基金无实时行情与历史 K 线，不能画场内价格走势；场内基金中仅 ETF 有历史日线 |
| 覆盖矩阵 | 快照 `market/snapshot`：ETF/LOF/封闭式可用，REITs `3004`；历史 `market/historical` 与批量 `historical-batch`：仅 ETF 可用（LOF/封闭式/REITs `3004`，批量静默省略）；`performance/nav-snapshot`：场内 ETF/LOF/REITs 与场外 `.OF` 均可用（净值口径，无净值日期） |
| 绕过 | 用 `performance/nav` 净值序列（`range` 7 档、`nav_type=unit\|adj`）代替；详情页头部以最新单位净值兜底并提示；`fundPriceHistoryProvider` 仅对 `.SH/.SZ` 发起 |

### U-23 财报/业绩事件日历标记（未接入，2026-12-11 调研）

- 证据：新版 API 文档无「财报预约披露/业绩预告」结构化接口；`/api/news/notice/list` 只返回公告标题+日期（`classify` 仅 `all`），财报日需按标题文本匹配（如“季度报告/半年度报告/年度报告”），存在误报与缺报。
- 可用：`/api/a-share/corporate-actions/adjustment-factors` 提供结构化 `ex_date_ms`（除权除息，可作可靠标记）；公告列表已接入，可看发布日期。
- 现状：K 线暂不加财报/业绩标记；如需「除权除息」标记可后续单独实现（数据已在 client）。

### U-22 基金资产配置 `report_date_ms` 恒为 null（2026-12-09 实测）

| 项 | 内容 |
| --- | --- |
| 接口 | `GET /api/fund/portfolio/asset-allocation` |
| 现象 | 文档要求返回多报告期 `report_date_ms`，实测（如 `510300.SH`）`item[]` 多行但 `report_date_ms` 全为 null，客户端无法区分报告期 |
| 影响 | 资产配置只能展示一个报告期，报告期胶囊切换无意义 |
| 绕过 | 模型仅在「多行且全部 `report_date_ms == null`」时保留首个报告期，胶囊自动隐藏；上游修复返回日期后自动恢复多期切换 |
