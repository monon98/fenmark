# API 契约与字段映射（hithink-finance）

> 数据源：同花顺金融数据 REST API（Skill：`hithink-finance`，参考文档根目录 `.dsh/skills/hithink-finance/references/api/`）。
> 本文档是客户端与数据层的契约基线，所有字段名、类型、单位、限制均以 Skill 参考文档为准；本文档负责把它们映射到 App 的 DTO、Repository、缓存与 UI。

---

## 0. 基本约定

| 项 | 约定 |
|---|---|
| Base URL | `https://fuyao.aicubes.cn` |
| 认证 Header | `X-api-key: <HITHINK_FINANCE_API_KEY>` |
| 响应信封 | `ApiResponse`；业务错误通常 HTTP `200`，账户秒/日限额触发时 HTTP `429` |
| 业务错误 | 通过响应体 `code` 字段表达；`4001` 表示触发限流 |
| 价格币种 | A 股恒为 `CNY`（原始货币计价） |
| 时间戳 | 毫秒 Unix 时间戳（`long`） |
| 日期字符串 | `yyyy-MM-dd` |
| 接口可用性 | `公开` / `端内专用，客户端可用`；客户端只调用这两类，不调用未标记接口 |

---

## 1. 通用契约

### 1.1 ApiResponse 信封

```json
{
  "code": 0,
  "message": "success",
  "request_id": "7e25804be878464ba420037155f041e6",
  "data": { }
}
```

| 字段 | 类型 | 说明 |
|---|---|---|
| `code` | int | `0` 表示成功；非 `0` 为业务错误 |
| `message` | string | 成功为 `success`，失败为错误描述 |
| `request_id` | string | 追踪 ID，客户端日志必须记录 |
| `data` | object \| array \| null | 成功时为业务数据；失败时为 `null` |

**客户端处理规则**：
- HTTP 非 2xx（429 限流除外）或解析失败 → `NetworkException`；HTTP 429 → `RateLimitError` 并按 `message` 区分秒/日限额
- `code != 0` → 解析为 `ApiBusinessException(code, message, requestId)`；`4001`（兼容历史 `429`）→ `RateLimitError`
- HTTP 429 / `code=4001` 时读取 `message`：`rate_limited` 表示秒限额，退避重试；`daily_limited` 表示今日额度已尽，不自动重试，提示明日再试
- `data == null` 且 `code == 0` → 视为 `EmptyDataException`（仅在明确允许空结果的接口）

### 1.2 已知错误码

| code | 场景 | 客户端处理 |
|---|---|---|
| `1001` | 缺少必需参数（如 `start`/`end`） | 表单校验阶段拦截，不发请求 |
| `1003` | 时间窗口超过 10 年；或 `asset_type` 非法 | 前端校验 + 明确提示 |
| `3001` | 批量接口所有目标均无有效数据 | 显示“无数据”，不视为失败 |
| `3004` | 批量接口去重后仅一个目标且类型不支持 | 前端避免单代码走批量接口 |
| `4001` | 触发限流（秒限额或日限额，HTTP 429） | 读 `message`：`rate_limited` 退避重试，最多 2 次；`daily_limited` 停止自动重试并提示明日再试 |
| 非零其他 | 上游/协议错误 | 重试 + 错误页 + requestId |

### 1.3 分页

| 模式 | 参数 | 说明 |
|---|---|---|
| `limit` / `offset` | `limit`（默认 100）、`offset`（默认 0） | `prices/snapshot` 全市场遍历 |
| 代码表分页 | `limit` 最大 10000，默认 1000；`offset` | `meta/tickers/list`，循环直到 `item.length < limit` |
| 搜索上限 | `limit` 最大 50，默认 10 | `meta/tickers/search` |
| 无分页 | — | 单标的详情/财务/新闻等，由业务主键定位 |

### 1.4 限制与校验

| 限制 | 值 | 客户端校验 |
|---|---|---|
| 批量代码数（历史 / 估值 `thscodes`） | ≤ 10（按去重前数量计） | 超过拆分多次请求 |
| 批量代码数（快照 `thscodes`，A 股/指数） | 受 URL 约 8KB 限制：实测 600 个成功、650 个 HTTP 400（Tomcat 原始 400，非业务码） | 客户端按 `AppConfig.snapshotBatchLimit=500` 分片 |
| 批量代码数（基金快照 `thscode`） | ≤ 100（超出 `code=1003`） | 客户端按 `AppConfig.fundSnapshotBatchLimit=100` 分片 |
| 历史窗口（单标的） | ≤ 10 年 | 前端日期选择器限制 |
| 历史窗口（批量） | ≤ 10 个自然年 | 前端日期选择器限制 |
| K 线周期（单标的） | 仅 `1d` | UI 只展示日线 |
| K 线周期（批量） | `1d` / `1w` / `1mo` | UI 映射 |
| 复权方式 | `none` / `forward` / `backward` | 默认 `forward` |
| 搜索 `limit` | ≤ 50 | — |
| 代码表 `limit` | ≤ 10000 | — |

**已知限制速查（详见 `unsupported-features.md`）**

| 能力 | 限制 | 登记 |
| --- | --- | --- |
| 异动监控 | 日期参数无效，只有 `state=current/history` | U-14 |
| 龙虎榜 | 只有最近交易日（当日盘后发布），显式传非交易日 → 1002 | U-15 |
| 热榜排名走势 | 窗口 ≤ 1 年（官方限制），未入榜日无 `rank` | — |
| 游资榜机构字段 | 多为 null（常见仅 `org_net_value`） | U-17 |
| 集合竞价快照 | 盘前 `total=0`；`final/live/ready/''` 视为就绪 | U-18 |
| 异动解读 | 历史区间偶发 5003，单日响应可达 1000+ 条 | U-13 |
| 导出 | 每次弹系统保存框选择目录与文件名；Web 不支持；无系统分享面板 | — |

> `—` 表示官方接口或平台行为，不属于能力缺口登记。

### 1.5 重试与退避

- 网络错误 / 5xx / 超时：最多 3 次，指数退避（200ms, 400ms, 800ms）+ 抖动。
- `code != 0` 业务错误：不自动重试（除明确可重试的上游错误）。
- `rate_limited`（HTTP 429 + `code=4001`）：按 `Retry-After` 重试；无此头时从 200ms 起指数退避 + 抖动，最多 2 次。
- `daily_limited`（HTTP 429 + `code=4001`）：当日额度已尽，不自动重试；错误页不显示重试按钮，提示明日再试。
- 其他 429 限流提示：降低并发与频率后退避重试，最多 2 次。
- 所有请求记录 `request_id`、耗时、错误码到本地日志（不含 API Key）。

### 1.6 时间与时区

- 服务端时间戳为毫秒 Unix 时间戳，客户端统一转换为本地 `DateTime`。
- 交易日相关接口以服务端交易日为准；客户端不自行推算交易日，统一调用 `calendar/trading-days` 或由服务端返回。
- K 线 `date_ms` 为该根 K 线日期，升序排列。

### 1.7 交易日历

- `GET /api/a-share/calendar/trading-days`：返回区间内的交易日（`data.item[]{date:'yyyyMMdd', date_ms}`）。
- `start_date`/`end_date` 必须成对出现，跨度 ≤ 10 年；省略时服务端返回 `[今日-1 年, 今日]`。
- 支持未来日期（实测 2027 年区间可返回），可提前缓存。
- 客户端策略（`lib/core/calendar/trading_calendar.dart`）：启动时拉 `[今天-400 天, 今天+400 天]`，缓存到 `app_settings.trading_days_cache`；3 天过期、或覆盖不到「今天 + 7 天」才刷新。`MarketClock` 用日历判定开市日，未覆盖时回退「周一至周五」近似。

---

## 2. 客户端数据模型约定

- 主键：`thscode`（带交易所后缀），如 `600519.SH`。
- 纯代码：`ticker`，如 `600519`。
- 中文名： snapshot 不返回，必须通过 `meta/tickers/search` 或 `meta/tickers/list` 解析并缓存到本地 `instrument` 表。
- 金额/价格：服务端 `number` → Dart `double`；展示时按币种格式化。
- 空值：`null` 必须在 DTO 中显式建模为可空字段，UI 必须有空态。
- 序列化：统一手写 `fromJson`（`lib/core/models/json_utils.dart` 提供安全取数），不使用 `freezed` / `json_serializable` / `build_runner`；模型即领域对象，Repository 直接返回，不额外维护 DTO 层。

---

## 3. MVP 核心接口详细契约

### 3.1 A 股行情快照 `GET /api/a-share/prices/snapshot`

**用途**：自选股/持仓实时行情、全市场扫描。

**请求参数**

| 参数 | 位置 | 类型 | 必需 | 说明 | 默认值 |
|---|---|---|---|---|---|
| `thscodes` | query | string | 否 | 逗号分隔 thscode，如 `600519.SH,000001.SZ`；给定时忽略分页 | - |
| `limit` | query | int | 否 | 分页大小，仅 `thscodes` 省略时生效 | `100` |
| `offset` | query | int | 否 | 分页偏移，仅 `thscodes` 省略时生效 | `0` |

**响应字段 `data: SnapshotData`**

| 字段 | 类型 | 说明 |
|---|---|---|
| `timestamp` | long \| null | 数据就绪时间（ms），无有效数据时 `null` |
| `total` | int | 全市场代码表总数（分页估算页数） |
| `item` | array | 快照记录列表 |

**`item[]: PriceSnapshotItem`**

| 字段 | 类型 | 说明 |
|---|---|---|
| `thscode` | string | 完整 thscode |
| `ticker` | string | 纯代码 |
| `last_price` | number | 最新成交价 |
| `price_change` | number | 涨跌额 |
| `price_change_ratio_pct` | number | 涨跌幅（百分比数值，如 `1.74` = +1.74%） |
| `open_price` | number | 开盘价 |
| `high_price` | number | 最高价 |
| `low_price` | number | 最低价 |
| `prev_price` | number | 前收盘价 |
| `volume` | number | 成交量（股） |
| `turnover` | number | 成交额 |

**注意**：snapshot 不返回中文名，需配合 `meta/tickers/search` 或 `meta/tickers/list` 解析。

**DTO 映射**

```dart
class Quote {
  const Quote({
    required this.thscode,
    required this.ticker,
    required this.lastPrice,
    required this.priceChange,
    required this.priceChangeRatioPct,
    required this.openPrice,
    required this.highPrice,
    required this.lowPrice,
    required this.prevPrice,
    required this.volume,
    required this.turnover,
  });

  factory Quote.fromJson(Map<String, Object?> json) => Quote(
        thscode: json['thscode'] as String? ?? '',
        ticker: json['ticker'] as String? ?? '',
        lastPrice: asDouble(json['last_price']),
        priceChange: asDouble(json['price_change']),
        priceChangeRatioPct: asDouble(json['price_change_ratio_pct']),
        openPrice: asDouble(json['open_price']),
        highPrice: asDouble(json['high_price']),
        lowPrice: asDouble(json['low_price']),
        prevPrice: asDouble(json['prev_price']),
        volume: asDouble(json['volume']),
        turnover: asDouble(json['turnover']),
      );
}
```

### 3.2 A 股历史 K 线 `GET /api/a-share/prices/historical`

> 客户端按「展示区间」用 `start_date/end_date` 取窗口：近1月/近3月/近半年/近1年/近3年（默认近1月）。
> 同一接口只换窗口，不换语义；单标的返回升序日 K，图表整段一屏展示，不再做横向分页续拉。
> 指数端点 `/api/a-share-index/prices/historical` 参数同构，但只支持 `1d`、无复权（`adjust` 传任意值都被忽略，2026-12-14 复核，U-2）。

**用途**：个股详情页 K 线图。

**请求参数**

| 参数 | 位置 | 类型 | 必需 | 说明 | 默认值 |
|---|---|---|---|---|---|
| `thscode` | query | string | 是 | 单只 thscode，不接受逗号 | - |
| `interval` | query | string | 是 | 当前仅支持 `1d` | `1d` |
| `start` | query | long | 是 | 起始时间 ms；缺失 `code=1001` | - |
| `end` | query | long | 是 | 结束时间 ms；超 10 年 `code=1003` | - |
| `adjust` | query | string | 否 | `none` / `forward` / `backward` | `forward` |

**响应字段 `data: HistoricalData`**

| 字段 | 类型 | 说明 |
|---|---|---|
| `timestamp` | long | 数据就绪时间（ms） |
| `item` | array | K 线列表 |

**`item[]: PriceBarItem`**

| 字段 | 类型 | 说明 |
|---|---|---|
| `date_ms` | long | K 线日期（ms） |
| `open_price` | number | 开盘价 |
| `high_price` | number | 最高价 |
| `low_price` | number | 最低价 |
| `close_price` | number | 收盘价 |
| `volume` | number | 成交量（股） |
| `turnover` | number | 成交额 |

### 3.3 批量历史 K 线 `GET /api/a-share/prices/historical-batch`

**用途**：多标的对比、板块成分股走势。

**请求参数**

| 参数 | 位置 | 类型 | 必需 | 说明 | 默认值 |
|---|---|---|---|---|---|
| `thscodes` | query | string | 是 | 逗号分隔，最多 10 个 | - |
| `interval` | query | string | 是 | `1d` / `1w` / `1mo` | - |
| `start` | query | long | 是 | 起始时间 ms | - |
| `end` | query | long | 是 | 结束时间 ms；超 10 年 `code=1003` | - |
| `adjust` | query | string | 否 | `none` / `forward` / `backward` | `forward` |

**响应字段 `data`**

| 字段 | 类型 | 说明 |
|---|---|---|
| `interval` | string | 整批共用周期 |
| `adjust` | string | 与请求一致 |
| `item` | array | 按代码首次出现顺序返回的有效标的组 |

**`item[]` 组字段**

| 字段 | 类型 | 说明 |
|---|---|---|
| `thscode` | string | 该组完整 thscode |
| `timestamp` | long \| null | 该组数据时间；合法空组 `null` |
| `item` | array | 该标的 K 线列表；合法空组 `[]` |

**特殊返回**：未知/类型不匹配代码省略其组；全部无有效目标返回 `3001`；去重后仅一个目标且类型不支持返回 `3004`。

### 3.4 标的检索与代码表

#### `GET /api/meta/tickers/search`

**用途**：搜索框、代码解析、名称模糊搜索。

**请求参数**

| 参数 | 位置 | 类型 | 必需 | 说明 | 默认值 |
|---|---|---|---|---|---|
| `q` | query | string | 是 | 关键词：thscode / ticker / 中英文名称（子串） | - |
| `exchange` | query | string | 否 | 交易所过滤 | - |
| `asset_type` | query | string | 否 | 单值或逗号分隔多值；非法值 `code=1003` | - |
| `limit` | query | int | 否 | 最大 50 | `10` |

`asset_type` 枚举：`a-share`、`a-share-index`、`fund-otc`、`fund-etf`、`fund-lof`、`fund-reits`、`forex`、`futures`、`futures-commodity-index`、`options`。 `bond` 不在枚举中（传入返回 `code=1003`）；债券仅作为基金持仓 `asset_type` 字段值出现。

**响应 `data`**

| 字段 | 类型 | 说明 |
|---|---|---|
| `timestamp` | long | 代码表快照加载时间 |
| `item` | array | 标的列表 |

**`item[]: TickerItem`**

| 字段 | 类型 | 说明 |
|---|---|---|
| `thscode` | string | 完整 thscode |
| `ticker` | string | 纯代码 |
| `name` | string | 展示名称 |
| `exchange` | string \| null | 交易所后缀；场外基金 `null` |
| `asset_type` | string | 资产类型 |
| `currency` | string | 币种 |
| `list_date` | string \| null | 上市日期 |
| `end_date` | string \| null | 合约到期日 |
| `last_trade_date` | string \| null | 最后交易日 |
| `last_delivery_date` | string \| null | 最后交割日 |

#### `GET /api/meta/tickers/list`

**用途**：全量代码表同步、离线名称解析。

**请求参数**

| 参数 | 位置 | 类型 | 必需 | 说明 | 默认值 |
|---|---|---|---|---|---|
| `asset_type` | query | string | 否 | 单值或逗号分隔多值；省略返回全部 | 全部类型 |
| `limit` | query | int | 否 | 最大 10000 | `1000` |
| `offset` | query | int | 否 | 分页偏移 | `0` |

响应结构同 `TickerItem`；**不返回 `total`**，客户端循环到 `item.length < limit` 为止。

- 实测：全量 79072 条（a-share 5585 / a-share-index 1431 / options 28218 / fund-etf 1771 / fund-lof 403 / fund-otc 33881 / fund-reits 100），每页 10000 条约 12s → 全量 8 页约 1–2 分钟。
  - 客户端「设置 → 本地全量 thscode 索引」后台构建：写 `instruments` 表（v5 起带 `source_asset_type`），完成后搜索优先本地模糊匹配。

### 3.5 指数行情 `GET /api/a-share-index/prices/snapshot` / `historical` / `historical-batch`

**用途**：大盘/指数基准对比、首页指数卡片。

字段结构与 A 股价格接口一致（`PriceSnapshotItem` / `PriceBarItem`），`thscode` 为指数代码（如 `000300.SH`）。客户端按 `asset_type=a-share-index` 解析名称。

- 指数目录：`GET /api/a-share-index/catalog/ths-index-list?tag=...`，`tag` ∈ `cn_concept`（390 条，默认）/ `industry`（320）/ `region`（33）/ `tszs`（105）；非法值 → `1002 Invalid parameter format: tag must be one of ...`。字段仅 `thscode/name`，**无分页**（`limit/offset` 被忽略），客户端按板块一次取全量后本地搜索/排序；最大板块代码拼 URL ≈4.7KB，小于快照 URL 上限，可一次批量取行情。
- 指数快照的 `data.timestamp` 是**服务器当前时间**、`item[].timestamp` 为 null，价格是**最近交易日收盘**：盘前/休市不更新，客户端详情页标注「最近交易日收盘 · 可能延迟 1 个交易日」。
- 指数历史 K 线（single/batch）**只支持 `1d`**（`1w/1mo` → `1003 only 1d is supported`），周/月 K 由日线聚合。

- `historical-batch`：`thscodes`（逗号分隔）+ `interval`（**仅 `1d`**；`1w/1mo` → `1003 Parameter value out of range`）+ `start/end`（毫秒）；返回 `data.item[]{thscode, timestamp, item[]}`，每根字段 `date_ms/open_price/high_price/low_price/close_price/volume/turnover`，无复权。
- 概念/行业/地域指数（`881xxx.TI`/`885xxx.TI`/`886xxx.TI`）的 `snapshot`、`historical`、`constituents` 均可用，可做板块联动跳转。
- 个股反查所属指数：`GET /api/a-share-index/constituents/ths-index-list-by-stock?thscode=600519.SH` → `data.item[0].index_list[]{thscode,name,type}`，`type` ∈ `tszs` / `cn_concept` / `industry` / `region`（实测 24 条：14/8/1/1）。

---

### 3.6 资讯 `news/*`（2026-12-05 复测）

| 接口 | 参数 | 返回要点 | 限制 |
| --- | --- | --- | --- |
| `GET /api/news/topic/hot-list` | `cursor`、`limit` 1–10（只约束普通条目，置顶条目额外返回；`has_more` 显式返回）、`important_only`（`true` 只看重要）；`tab_id` 已废弃，官方文档已移除——**传任何值仍返回 `1002 Invalid parameter format`**（2026-12 实测，见 U-20） | `items`（`id/title/cover/url/type/propagation_chain/important_flag/pinned_flag/pin_label/source_created_at`）/ `next_cursor / has_more` | 分页靠 `cursor`，不是一次性全量；`cover` 为 `//` 协议相对地址 |
| `GET /api/news/article/detail` | `client_type`(WEB/WEB_ENCRYPTED/PC/PC_LIST)、`encoded_seq` | `title/author/summary/content(HTML)/source/publish_time_ms/is_kuaixun` | `encoded_seq` 来自文章 URL 末段（如 `/d99f04512552460424c.shtml`）；纯数字 id → `1002` |
| `GET /api/news/flash/list` | `tag_id`（六个公开栏目：21103 A股 / 21105 港股 / 21107 美股 / 33775 期货 / 21111 异动 / 34843 公告；其他返回空；2026-12-14 真实 Key 复核六栏目均返回数据）、`seq` | `items`（`seq/id/title/encoded_url/summary/tags/type/create_time_ms/pic_url/important_flag`） | 首屏 `seq='0'`，翻页传上一页最后一条 seq；无 `has_more`；`encoded_url` 末段密文可喂 `article/detail` |
| `GET /api/news/stock/timeline-list` | `thscode`、`offset`、`size` 1–100 | `items / has_more / offset` | 首屏 `offset='first'`，翻页用返回的 offset；数字 offset → `1002` |
| `GET /api/news/flash/refresh` | `tag_id`、`seq`（已知最新）、`create_time_ms`（须整除 1000） | `items`（同 `flash/list`，仅更新的条目） | 客户端 60s 无感增量，失败静默；重复记录由调用方按 `seq` 去重 |
| `GET /api/news/notice/list` | `thscode`（完整代码，必填）、`ctime`（不透明游标，首屏 `0`）、`limit`（1–100）、`classify`（`all` 或 `types[].value`） | `items[]{seq,guid,title,date,type,pc_url,note_type}`、`total`、`types[]{name,value,stat}`、`next_ctime`（回传 `ctime`） | 公告以个股为维度；`seq` 原样传 `notice/detail`；`ctime` 为空返回 `1002`；`items` 为空表示没有更多 |
| `GET /api/news/notice/detail` | `seq`（仅此参数） | `title/report_period/seq/guid`、`summary{notice_type,items[]}`、`monthly_report_interpretation{notice_type,has_findings,findings[].title/blocks[].sub_title,content_html,summary_html}` | `seq` 来自 `notice/list`；无效/不存在返回 `3001` |
| `GET /api/news/events/search` | — | — | 端内专用（`2004`） |
| `GET /api/fund/news/article-list` | `thscode`、`limit`、`offset`（不透明游标，原样回传） | `item[{id,content_type,title,summary,source,author,url,image_url,publish_time_ms,top}]`、`offset/has_more` | 单只基金单流；基金详情「基金资讯」卡片取前 3 条并跳 `/fund/:thscode/news` 游标分页 |

### 3.7 市场特色数据 `special-data/*`（2026-12-06 实测）

| 功能 | 端点 | 关键参数 | 返回要点 |
| --- | --- | --- | --- |
| 涨停统计 | `GET /api/a-share/special-data/limit-up-statistics` | `date`=`yyyy-MM-dd`（可选，一年内；客户端传 `MarketClock.tradeDate`） | `trade_date`、`seal_rate`(0–1)、`limit_up_stock_count`/`touched_limit_up_stock_count`/`open_stock_count`、`page_boards[{board_level,stock_count,promotion_rate}]`、`exact_boards[{board_num,stock_count}]` |
| 连板天梯 | `GET /api/a-share/special-data/limit-up-ladder` | 无 | `window.date_list`（新→旧 30 日）、`item[{date, boards{two_board..seven_over:[{thscode,name,board_num,seal_nextday,sign_level}]}}]` |
| 龙虎榜 | `GET /api/a-share/special-data/dragon-tiger-list` | `board_type`=all/org/hot_money，`date`=`yyyy-MM-dd`（可选，默认上一交易日；客户端按 `MarketClock.dragonTigerDate` 在交易日 15:30 后才传当天，盘中传上一交易日；当天榜单未发布时空结果回退上一交易日，页面红字声明「上一交易日数据」） | all/org：`trade_date/stock_count`、`stock_items[{thscode,name,change(0.1=+10%),net_value,net_rate,buy_value,sell_value,hot_rank,limit_reason,range_days,concept_list[{name}],hot_money_net_value,org_net_value,org_net_rate,org_buy_num,org_sell_num,amount}]`；hot_money：`hot_money_items[{name,buying,rows[]}]`，rows 同 stock_items |
| 热股榜 | `GET /api/a-share/special-data/hot-stock-list` | `period`=day/hour、`limit` 1–100（默认 30，客户端请求 100） | `item[]{thscode,name,rank,heat(字符串，可能带小数，客户端四舍五入),rank_change(可 null),rank_trend(up/down/flat/unknown)}` |
| 飙升榜 | `GET /api/a-share/special-data/skyrocket-list` | `period`=day/hour、`limit` 1–100（客户端请求 100） | 同热股榜 `item[]` |
| 历史热股 | `GET /api/a-share/special-data/hot-stock-list-history` | `date`=yyyy-MM-dd（必填，一年内） | `date/date_ms/item[]{thscode,ticker,name,rank}`（最多 30 只，无热度字段） |
| 个股排名走势 | `GET /api/a-share/special-data/hot-stock-rank-trend` | `thscode` 必填、`start_date`/`end_date`=yyyy-MM-dd（均必填，窗口一年内；客户端可切换近 30 天/近一年） | `timestamp`、`item[]{thscode,ticker,date,date_ms,rank(可 null，无排名日期跳过)}` |
| 异动监控 | `GET /api/a-share/special-data/abnormal-monitor-list` | `state`=current/history（默认 current）、`page`/`size`（默认 1/30） | `item[{thscode,name,start_date_ms,end_date_ms,monitor_type,monitor_label}]`、`pagination{page,size,total,has_next}`；`end_date_ms` 为 null 表示仍在监控中；日期区间参数被忽略 |
| 异动解读列表 | `GET /api/a-share/special-data/anomaly-analysis-list` | `tag_codes`（逗号多选，合法值：LIMIT_UP/LIMIT_DOWN/SHARP_RISE/SHARP_FALL/RAPID_RALLY/RAPID_DECLINE；省略=全部） | `timestamp`、`item[{thscode,stock_name,analysis_content,keyword_list,tag_name}]`；当日快照、无分页，数据不可用时 `code=3002` |
| 个股异动原因 | `GET /api/a-share/special-data/anomaly-analysis-stock` | `thscodes`≤50（逗号分隔） | 结构同列表接口；按请求顺序返回，无异动的代码静默忽略 |
| 日期区间异动解读 | `GET /api/news/anomaly/analysis` | `begin_date`/`end_date`=yyyy-MM-dd（跨度 ≤30 天） | `data{items[{analysis_id,domain,analysis_content,key_word_list,anomaly_type,tag_code,tag_name,link_url,create_time,last_anomaly_time,first_publish_time,tag_code_update_time}],was_truncated}`；上游偶发 `code=5003`，单日可 1000+ 条且无分页 |
| 新股日历 | `GET /api/a-share/ipo/calendar-list` | `market`=sh_sz/bj、`status`=upcoming/subscribable/awaiting_listing（均必填） | `item[{thscode,ticker,name,subscription_code,subscription_date,listing_date?,issue_price?}]` |
| 涨跌停池 | `GET /api/a-share/special-data/{limit-up,limit-down,limit-break}-pool` | `date_ms`（交易日零点毫秒，**必填**；缺省 `total=0`）、`page`、`size`、`sort_field`、`sort_dir` | `pagination{total,pages,page,size}`、`item[]`（涨停：`limit_up_time/continue_day_text/seal_money`；跌停：`first_limit_time/last_limit_time`；炸板：`open_times/first_seal_time/last_seal_time`） |
| 龙虎榜机构详情 | `GET /api/a-share/special-data/dragon-tiger-stock-institution` | `thscode`、`date`=`yyyy-MM-dd`（省略取最近交易日） | `range_days` ∈ {1,3}，`org_buy_value/org_sell_value/org_net_value/org_net_rate/org_buy_num/org_sell_num`、`buy_departments[{department_id,department_name}]`、`sell_departments[]` |
| 营业部战绩 | `GET /api/a-share/special-data/dragon-tiger-department-classic-record` / `.../dragon-tiger-department-history` | 经典：`department_id`；历史：`page`、`size`≤30、`min_net_buy_amount`、`sort_field`、`sort_dir` | 经典：`department_id/department_name/organization_id` + `classic_record{thscode,name,board_pattern}`（**可为 null**）；历史：`pagination{total,pages,page,size}` + `item[]{thscode,name,trade_date,net_buy_amount,rank_type,change_ratio}` |
| 复权因子 | `GET /api/a-share/corporate-actions/adjustment-factors` | `thscode`（单只，实测 `600519.SH`）、可选 `from`/`to`=`yyyy-MM-dd` | `count` + `item[]{ticker,ex_date_ms,dividend_per_share,per_share_bonus}`（**仅除权除息事件**，不含配股） |
| 集合竞价快照 | `GET /api/a-share/auction/snapshot` | `thscodes`≤100、`stage`=final/live | `data{timestamp,auction_phase(live/final),data_status(final/live/空；客户端把 final/live/ready/空均视为就绪),total,item[]{thscode,name,auction_price,auction_pct(百分数原值,0.33=+0.33%),auction_volume,auction_amount,auction_unmatched(正买负卖),auction_turnover_pct,auction_yesterday_ratio_pct,auction_volume_ratio,open_price,pre_close_price,last_price,float_market_cap}}` |
| 竞价基准 | `GET /api/a-share/auction/short-term-benchmark` | `date` 可选（非交易日不自动回退；客户端用共用交易日 `auctionTradeDateProvider`，`null` 时取 `MarketClock.tradeDate`，也可手动选日并回自动） | `item[]{thscode,ticker,name,auction_pct(百分数原值),tags[]}` |
| 竞价机会 | `GET /api/a-share/special-data/auction-stock-opportunities` | `date`、`warn_types`(68710–68727，逗号多选，省略查询全部)、`market`(a_share/sh_sz_main/sh_a/sz_a/gem/star)、`exclude_st`、`thscodes`≤50、`sort_by`(warn_time/warn_type)、`sort_order`、`page`、`size` 1–20 | `data{timestamp,trade_date,mode,item[]{thscode,ticker,name,warn_type,warn_name,warn_timestamp,bid_price,bid_change_ratio(小数),bid_amount,previous_amount,bid_volume(单位未定义),previous_volume,explain(原值),grade,related_block(JSON 原值)},pagination{page,size,total,has_next}}` |
| 竞价机会日期 | `GET /api/a-share/special-data/auction-opportunity-dates` | 无 | `dates[]`（升序）、`latest_date`（默认历史查询日）；客户端跨 Tab 缓存复用（`FutureProvider` 非 autoDispose） |

约定：以上都是「当日快照」，收盘后到下一交易日开盘前不变；客户端不做跨日缓存，页面下拉时 `invalidate`。带 `date`/`date_ms` 的「获取某一交易日数据」接口统一用 `MarketClock.tradeDate`：交易日 09:00 起取当天，09:00 前或休市取上一交易日；龙虎榜 T 日盘后发布，当天榜单为空时回退上一交易日并在页面提示。

### 3.8 基金在线回测 `fund/backtest/*`（2026-12-06 实测）

| 端点 | 参数 | 返回要点 |
| --- | --- | --- |
| `GET /api/fund/backtest/result` | `thscode`、`buy_conditions`/`sell_conditions`（JSON 字符串，必须是对象或数组：单条 `{indicator_code,operator,value}`，多条 `[{...},{...}]`）、`buy_frequency_type`（实测仅 `WEEKLY`/`MONTHLY`，`DAILY` → `1002 Invalid parameter format`）、`max_buy_times`、`per_buy_amount` | `start_date/end_date`、`metrics{...}`、`trade_count`、`trades[]{trade_date,type(BUY/SELL),price,amount,shares,profit(可为 null)}`、`curve_points`（形如 `[{"2023-09-08":0.0},...]`，值为相对起始日的累计收益率） |
| `GET /api/fund/backtest/indicators` | 无 | `item[]{id,indicator_code,indicator_name,type,value_kind,support_operation,unit,description,state_rules}`；`value_kind=0` 数值型、`1` 状态型；状态型 `state_rules` 为数组（`name/min/max/minInclusive/maxInclusive`，如 `donchianChannel` 的走强 `0<值<10`、走弱 `-10<值<0`、创新高 `值>10`、创新低 `值<-10`）；实测 4 项：`rsi_pct`/`donchianChannel`/`positionGain`/`track_index_pettm_fyear_pct` |

约定：`operator` 只接受 `>`/`<`/`=`；非法组合返回 `5003 Data source unavailable`；指标回测口径由上游口径页解释，客户端只做展示。

### 3.9 期货仓单 `futures/warehouse-receipts/historical`

| 参数 | 说明 |
| --- | --- |
| `thscode` | 合约代码（实测 `CU2612.SHF`、`AL2612.SHF`、`RU2612.SHF`、`AU2612.SHF` 可用；`CU2601.SHF` 等不在库合约返回 `3001`） |
| `start_date`/`end_date` | `yyyy-MM-dd`，区间 ≤ 上游限制（实测 30 天正常） |

返回：`count` + `item[]{date,amount,amount_change,equivalent_lots}`；没有仓单数据的交易日不出现在 item 里。


## 4. 功能 → 接口映射（全模块）

| App 功能 | 模块 | 主要接口 | 说明 |
|---|---|---|---|
| 首页指数卡片 | index | `/api/a-share-index/prices/snapshot` | 批量指数代码 |
| 自选股列表行情 | a-share | `/api/a-share/prices/snapshot` | `thscodes` 批量 |
| K 线图 | a-share | `/api/a-share/prices/historical` | 单标的 |
| 多标的对比 | a-share | `/api/a-share/prices/historical-batch` | ≤10 代码 |
| 搜索/代码解析 | meta | `/api/meta/tickers/search` | 跨市场 |
| 代码表同步 | meta | `/api/meta/tickers/list` | 分页全量 |
| 个股财务 | a-share | `/api/a-share/financials/*` | 指标/三表/批量 |
| 估值 | a-share | `/api/a-share/valuations/snapshot` | 批量 |
| 资讯列表/详情 | news | `/api/news/*` | 详情/公告/快讯/事件 |
| 基金详情/净值 | fund | `/api/fund/*` | 净值/持仓/经理/回测 |
| 期货/期权行情 | futures/options | `/api/futures/*`, `/api/options/*` | 合约/价格/持仓 |
| 热股/涨停/龙虎榜 | a-share | `/api/a-share/special-data/*` | 端内专用部分仅客户端可用 |
| 新股日历 | a-share/hk-share | `/api/a-share/ipo/*`, `/api/hk-share/ipo/*` | - |
| 全市场日K下载 | market-dumps | `/api/dump/market-dumps/*/download-url` | 大数据，后台下载 |

---

## 5. 全量端点清单

> 由 `.dsh/skills/hithink-finance/references/api/*/README.md` 汇总，附录 A 共 124 个 GET 端点。详细参数/字段请查阅对应参考文档或 Skill 内置说明。

完整表见本文附录 A。

---

## 6. 缓存与 TTL 策略（客户端）

| 数据类型 | 存储 | TTL | 失效触发 |
|---|---|---|---|
| 代码表（TickerItem） | SQLite `instrument` | 7 天 | 版本号/手动刷新 |
| 行情快照 | 内存 + SQLite | 交易时段 30s；非交易时段 5min | 下拉刷新/定时 |
| 历史 K 线 | SQLite | 1 天（日线） | 新交易日 |
| 财务/估值 | SQLite | 7 天 | 手动刷新 |
| 新闻/快讯 | SQLite | 10min | 下拉刷新 |
| 基金净值 | SQLite | 1 天 | 手动刷新 |
| 全市场 dump | 文件 | 按版本 | 新版本下载 |

**离线策略**：网络失败时返回本地缓存并标记 `stale=true`；UI 显示“离线/缓存数据”提示与最后更新时间。

---

## 7. 错误处理映射

| 异常类型 | 触发 | UI 行为 |
|---|---|---|
| `NetworkException` | 超时/无网络/DNS | 错误页 + 重试按钮；有缓存则展示缓存 + 提示 |
| `ApiBusinessException` | `code != 0` | Toast/错误页 + requestId；可重试仅限可重试码 |
| `ParseException` | JSON 结构不符 | 上报日志 + 友好错误 |
| `EmptyDataException` | `data == null` 且允许空 | 空态插画 + 引导 |
| `RateLimitError` | HTTP 429 或 `code=4001`，`message=rate_limited`/其他 | 自动退避重试（最多 2 次）；失败后提示稍后重试 |
| `RateLimitError(dailyLimited)` | HTTP 429 或 `code=4001`，`message=daily_limited` | 不自动重试、不显示重试按钮；提示今日额度已用完，请明日再试 |

---

## 8. 契约测试与 Fixture

- 每个 Repository 方法对应一组 Golden JSON Fixture（存放在 `test/fixtures/api/`）。
- 契约测试：解析 Fixture → DTO → Entity，断言字段映射与空值处理。
- 网络层用 `mocktail` 的 `MockDio` 模拟 `ApiResponse`（不引入 http_mock_adapter）。
- CI 中运行 `dart test` + 覆盖率门禁（Domain ≥ 90%，Data ≥ 80%）。
- 版本升级时：对比 Skill 参考文档 diff，更新 DTO 与 Fixture，运行全量测试。

---

## 9. 版本与变更管理

- API 契约版本：`v1`（与 App MVP 对齐）。
- 任何字段新增/删除/类型变更必须：
  1. 更新本文档
  2. 更新 DTO 与 fromJson
  3. 更新 Fixture 与测试
  4. 在 CHANGELOG 记录
- `request_id` 必须进入错误日志，便于与服务端排查。

---

## 附录 A：全量端点清单

> 共 124 个 GET 端点，按模块分组；`Availability` 沿用上游参考文档（`公开` / `端内专用，客户端可用`）。

## a-share

| Method | Path | Availability |
|---|---|---|
| GET | `/api/a-share/ipo/calendar-list` | 公开 |
| GET | `/api/a-share/prices/snapshot` | 公开 |
| GET | `/api/a-share/prices/historical` | 公开 |
| GET | `/api/a-share/prices/historical-batch` | 公开 |
| GET | `/api/a-share/financials/indicators` | 公开 |
| GET | `/api/a-share/financials/income-statements` | 公开 |
| GET | `/api/a-share/financials/balance-sheets` | 公开 |
| GET | `/api/a-share/financials/cash-flow-statements` | 公开 |
| GET | `/api/a-share/financials/income-statements-batch` | 公开 |
| GET | `/api/a-share/financials/balance-sheets-batch` | 公开 |
| GET | `/api/a-share/financials/cash-flow-statements-batch` | 公开 |
| GET | `/api/a-share/special-data/dragon-tiger-list` | 公开 |
| GET | `/api/a-share/special-data/limit-up-statistics` | 公开 |
| GET | `/api/a-share/special-data/dragon-tiger-stock-institution` | 公开 |
| GET | `/api/a-share/special-data/abnormal-monitor-list` | 公开 |
| GET | `/api/a-share/special-data/turnover-prediction-snapshot` | 端内专用 |
| GET | `/api/a-share/special-data/anomaly-analysis-list` | 公开 |
| GET | `/api/a-share/special-data/anomaly-analysis-stock` | 公开 |
| GET | `/api/a-share/auction/snapshot` | 公开 |
| GET | `/api/a-share/auction/short-term-benchmark` | 公开 |
| GET | `/api/a-share/special-data/skyrocket-list` | 公开 |
| GET | `/api/a-share/special-data/hot-stock-list` | 公开 |
| GET | `/api/a-share/special-data/hot-stock-list-history` | 公开 |
| GET | `/api/a-share/special-data/hot-stock-rank-trend` | 公开 |
| GET | `/api/a-share/special-data/limit-up-pool` | 公开 |
| GET | `/api/a-share/special-data/limit-down-pool` | 公开 |
| GET | `/api/a-share/special-data/limit-break-pool` | 公开 |
| GET | `/api/a-share/special-data/limit-up-ladder` | 公开 |
| GET | `/api/a-share/special-data/dragon-tiger-department-classic-record` | 公开 |
| GET | `/api/a-share/special-data/dragon-tiger-department-history` | 公开 |
| GET | `/api/a-share/special-data/auction-stock-opportunities` | 公开 |
| GET | `/api/a-share/special-data/auction-opportunity-dates` | 公开 |
| GET | `/api/a-share/special-data/chip-shape-dates` | 端内专用 |
| GET | `/api/a-share/special-data/chip-shape-stocks` | 端内专用 |
| GET | `/api/a-share/valuations/snapshot` | 公开 |
| GET | `/api/a-share/corporate-actions/adjustment-factors` | 公开 |
| GET | `/api/a-share/capital-flow/snapshot` | 端内专用 |
| GET | `/api/a-share/capital-flow/historical` | 端内专用 |
| GET | `/api/a-share/high-frequency/historical` | 端内专用 |
| GET | `/api/a-share/high-frequency/intraday` | 端内专用 |

### 财务报表（三表）

- 参数：`thscode` + `period`（枚举 `annual` / `quarterly`；其它值 → `1002 Invalid parameter format: period (annual / quarterly)`）。
- 返回 `data.item[]`：每期一条，含 `fiscal_year/fiscal_period/report_date_ms/period_end_ms/currency` 与本表字段；`limit` 默认 4、范围 [1,20]；客户端传 `limit=20` 取近 20 期（实测 annual 覆盖 2006–2025、quarterly 为近 20 个季度）。
- 利润表：`operating_income/operating_costs/operating_expenses/sales_fee/manage_fee/research_and_development_expenses/operating_profit/interest_expenses/profit_total/income_tax_expense/net_profit/parent_holder_net_profit/basic_eps`（金额单位元；`basic_eps` 为元/股，不按亿/万缩写）。
- 资产负债表：`assets_total/total_current_assets/non_current_nets_total/cash/accounts_receivable/total_debt/holder_equity_total`。
- 现金流量表：`act_cash_flow_net/invest_cash_flow_net/financing_cash_flow_net/pay_fixed_assets_etc_cash/pay_dividends_profits_interest_cash/cash_equivalents_net_addition`。
- 指标接口 `indicators` 按 `ability` 分组返回 5 组 23 项（growth 4 / profitability 5 / solvency 5 / operation 5 / cash-flow 4），客户端已全部展示并做中文映射。
- 批量端点 `...-batch`：`thscodes` **≤10**（11 只 → `1003 maximum 10`）+ `period`，返回 `data.item[]{thscode, item[]}` 嵌套结构；本轮只做单标的，批量留作后续扩展。

## fund

| Method | Path | Availability |
|---|---|---|
| GET | `/api/fund/etf-flow/net-inflow-historical` | 端内专用 |
| GET | `/api/fund/companies/detail` | 公开 |
| GET | `/api/fund/profile/detail` | 公开 |
| GET | `/api/fund/market/snapshot` | 公开 |
| GET | `/api/fund/market/historical` | 公开 |
| GET | `/api/fund/market/historical-batch` | 公开 |
| GET | `/api/fund/financials/indicators` | 公开 |
| GET | `/api/fund/financials/income-statements` | 公开 |
| GET | `/api/fund/financials/balance-sheets` | 公开 |
| GET | `/api/fund/performance/nav` | 公开 |
| GET | `/api/fund/performance/returns` | 公开 |
| GET | `/api/fund/performance/indicators-historical` | 公开 |
| GET | `/api/fund/performance/drawdowns` | 公开 |
| GET | `/api/fund/portfolio/holdings` | 公开 |
| GET | `/api/fund/portfolio/stock-history` | 公开 |
| GET | `/api/fund/portfolio/bond-history` | 公开 |
| GET | `/api/fund/portfolio/stock-report-dates` | 公开 |
| GET | `/api/fund/portfolio/bond-report-dates` | 公开 |
| GET | `/api/fund/portfolio/asset-allocation` | 公开 |
| GET | `/api/fund/portfolio/industry-allocation` | 公开 |
| GET | `/api/fund/holders/detail` | 公开 |
| GET | `/api/fund/holders/top` | 公开 |
| GET | `/api/fund/managers/investment-style` | 公开 |
| GET | `/api/fund/managers/performance` | 公开 |
| GET | `/api/fund/managers/experience` | 公开 |
| GET | `/api/fund/managers/detail` | 公开 |
| GET | `/api/fund/backtest/result` | 公开 |
| GET | `/api/fund/backtest/indicators` | 公开 |
| GET | `/api/fund/quota/summary` | 公开 |
| GET | `/api/fund/quota/list` | 公开 |
| GET | `/api/fund/news/article-list` | 公开 |
| GET | `/api/fund/offerings/list` | 公开 |
| GET | `/api/fund/diagnostics/detail` | 公开 |
| GET | `/api/fund/corporate-actions/dividends` | 公开 |
- 基金深度页（`/fund/:thscode` 五 Tab：概览/持仓/评价/财务/资料）接入的端点与字段：
  - `performance/returns`：`item[0]` 的 10 行收益（8 档区间 `return_week/month/tmonth/hyear/year/twoyear/tyear/fyear` + `return_nowyear` 今年以来 + `return_now` 成立以来）+ 同类均值（`peer_average_*`，仅 8 档）+ 排名（`rank_*`）+ 同类总数（`rank_total_*`，仅 8 档）；今年/成立以来没有同类字段，界面同类列显示 `--`。页面表格列：周期 / 收益率 / 同类均值 / 排名 / 同类总数 / 最大回撤（`performance/drawdowns` 同区间行并入；首列冻结、其余列横向滑动）。
  - `performance/drawdowns`：`item[0]` 的 8 档百分比原值（`week/month/tmonth/hyear/year/twoyear/tyear/fyear`，客户端直接展示，不再 ×100）。
  - `portfolio/asset-allocation`：`item[]` 每行一个报告期（`report_date_ms` + 股票/债券/存款/其他占比），部分行四项全 0；客户端过滤全 0 行、按报告期倒序。**2026-12-09 实测 `report_date_ms` 恒为 null**（无法区分报告期），客户端暂只展示首个报告期、不渲染报告期胶囊；待上游修复后自动恢复多期切换（见 U-22）。
  - `portfolio/industry-allocation`：`item[]` 含 `report_period`（如 `2026Q3`）/`industry_name`/`ratio_pct`；客户端按报告期分组倒序、每期全部行业展示，报告期胶囊切换。
  - `portfolio/holdings`：`item[]` 全字段展示（`asset_type/position_capital/position_count/security_market_value_rate_pct/investment_rank/end_date_ms`），摘要含总股票/债券/基金仓位与换手率；`position_capital` 展示为「持仓市值」。`stock-history|bond-history` 为「历史持仓」，支持资产（股票/债券）× 报告类型（`quarter` 季度 / `year` 年报）切换，报告日来自 `stock-report-dates|bond-report-dates`。`rank`/`investment_rank` 仅前十大返回 1–10，其余为 null，客户端按持仓占比降序补充排序。
  - `diagnostics/detail`：`item[0].dimensions[]` 为 1/3/5 年五维评分（`performance_capability_score`/`anti_risk_score`/`fundamentals_score`/`company_score`/`manager_score`/`integrate_score`，字符串数字，满分 100；另有 `year=null` 只带 `manager_score` 的行，客户端过滤）；`peer_dimensions[]` 为同类平均；`probabilities[]`/`ranges[]` 为 `{time_type, profits}`（0–1 小数，ETF 常为 null），`time_type` → oMonth 近1月/tMonth 近3月/hYear 近半年/oYear 近1年/twoYear 近2年/tYear 近3年/fYear 近5年；`resilience[]`/`peer_resilience[]` 为 `{time_type, max_down, sharpe}`（百分比原值）。评价 Tab 的「基金诊断」卡按子标题分组：五维评分 / 同类对比（peer_dimensions）/ 上涨概率（probabilities）/ 盈利区间（ranges）/ 韧性指标（resilience，含同类最大回撤与夏普），不再单独成段。
- `performance/indicators-historical`：`start`/`end` 毫秒（可回溯约一年，默认取 365 天）；`item[]` 字段 `date_ms`、`rsi_pct`、`donchian_channel`（可负）、`track_index_pe_ttm_five_year_percentile`（0–100），客户端全量保留、按日期升序；区间胶囊 近1月/近3月/近1年/近5年（30/90/365/1826 天，默认近3月），卡片展示最新一日三项指标全称数值 + 三条归一化折线（点按/拖动展示 tooltip）。
- `performance/nav`：`range`（week/month/tmonth/hyear/year/twoyear/tyear/fyear）、`nav_type`（unit/adj，可逗号）；`item[].nav_date` 是**毫秒**，`unit_nav`/`adj_nav`。页面只提供「单位净值 / 复权净值」切换与 8 档区间胶囊，不再请求场内价格。
- `profile/detail`：`manager_info[]` 含 `manager_id/name/tenure_return_pct/tenure_days/start_date_ms`（无 `end_date_ms`）；`trade_rule[]` 含 `title/display_time/time_ms`；`rate_info[]` 含 `rate_type`（purchase/redemption/recurring_investment/management/custody/sales_service）、`charge_mode`（front/back/ongoing/default）、`condition/standard_rate/discounted_rate`（费率字符串）。客户端把「经理引用」合入「基金基本资料」卡（姓名 + 任职回报 / 任职天数 / 任职起止，多于一位经理时右侧「查看更多经理」弹层切换），`trade_rule[]` 与 `rate_info[]` 作为卡片内「交易与费率」分区展示；`charge_mode` 只映射 front→买入时收取、back→后端收费，management/custody/sales_service 追加 `/年`，`standard_rate` 与 `discounted_rate` 不同则展示为 `标准 → 优惠`。
- `managers/experience`：`awards[]`（`award_year/award_name/company_name`）、`heavy_assets[].stock[]`（`trade_name/trade_code/scale`）、`investment_history`（Map，value 含 `code/name/type/start/end`）；客户端代表持仓卡分「重仓资产 / 从业经历 / 获奖经历」展示。
- `managers/detail`：`sex`（`m`/`f`）、`degree`、`company_id/photo_url`；`radar_comparison[]` 实测常为 21 个空对象，客户端按原值判空后展示。
- `managers/investment-style`：`industry_preferences[]` 为近 5 期报告期（`report_tag`），`percent` 为 0–1 小数、`total_fund_scale` 单位为元；`investment_idea` 与经理维度 `total_fund_scale` 常为 null。
- `managers/performance`：`range`（month/tmonth/year/nowyear/now，默认 year）；`manager_return_pct/peer_return_pct/benchmark_return_pct` 均为百分数原值；`benchmark_return_pct` 常为 null，非 null 时可能是指数点位量级（如 4474.72），按原值展示。
- `market/historical`：仅场内基金、单只、前复权、窗口 ≤5 自然年；`item[]` 含 `date_ms/close_price/volume/turnover`。
- **场内基金：快照支持 ETF/LOF/封闭式，历史日线只支持 ETF**：`market/snapshot` 对 510300.SH(ETF)/161725.SZ(LOF)/501018.SH(封闭式) 均 `code=0`，REITs(508000.SH) 返回 `3004`；`market/historical` 与 `historical-batch` 仅 ETF 返回数据，LOF/封闭式/REITs 返回 `3004`（批量时静默省略，其余目标仍 `code=0`）。三类批量接口上限均为 10 个代码（2026-12-10 实测）。
- **场内基金可用净值快照**：`performance/nav-snapshot`（1–20 只）对场内 ETF/LOF/REITs 与场外 `.OF` 均返回 `unit_nav/adj_nav`，可作为估值/净值兜底；但项目内自选与详情仍优先用 `market/snapshot` 展示场内价格。
- **场外基金 `.OF` 无行情快照/历史日线**：`market/snapshot`、`market/historical` 单只返回 `3004 This fund does not support market data`；A 股 `prices/snapshot|historical` 返回 `1002`；批量混入 `.OF` 时被静默省略（其余有效目标 `code=0`）。场外基金只能用 `performance/nav` 净值序列（`range` 8 档、`nav_type=unit|adj`）代替走势（2026-12-08 实测）。
- `corporate-actions/dividends`：`dividend_count/dividend_total` + `item[]{per_ten_cash_before_tax,per_ten_cash_after_tax,progress,ex_dividend_date_ms,...}`。
- `holders/detail`：`merge_scope`（all/merged/separate）最多返回两条（合并/独立份额），字段 `report_date_ms/ins_position/holder_amount/avg_holder_share/psnl_rate/mgmt_staff_hold_rate`（分别为机构占比/户数/户均份额/个人占比/管理人员工持有比例，百分数原值），`timestamp` 为最新报告日；`holders/top`：`limit` ≤10，`item[]` 含 `holder_id/holder_code/holder_name/holder_type/rank/hold_share/hold_rate_pct/report_date_ms/publish_date_ms`。客户端拆成「持有人结构」「前十大持有人」两张卡片，后者按 `report_date_ms` 客户端分组。
- `managers/detail|experience|investment-style|performance`：`manager_id` 来自 `profile/detail` 的 `manager_info[].manager_id`；`performance` 的 `benchmark` 值疑似指数点位，客户端不画。
- `companies/detail`：`company_id` 来自 `profile/detail`；返回 `company_name/type/established_date_ms/fund_count/scale`。
- `offerings/list`：`subscribe` 必填，`active`（当前募集）/ `upcoming`（即将募集）；`item[]{thscode,ticker,subscription_start_ms,subscription_end_ms}`，**无名称**。
- `financials/indicators`：85 期季度序列，字段 `start/end/publish_date_ms`、`distribution_profit/current_profit/current_income/distribution_share_profit/average_nav_profit_margin/average_share_current_profit/share_nav/sum_share_nav/asset_nav/sum_nav_rate/nav_rate`（最后三项百分数原值）；客户端默认最近一期、可切前 4 期，全部字段展示。
- `financials/income-statements`：19 个字段（`income/total_income/investment_income/stock|bond|fund_investment_income/dividend_income/interest_income/fair_value_income/exchange_income/other_income/fee/total_fee/manager_reward/custodian_fee/transaction_cost/tax_surcharge/total_profit/net_profit`）。
- `financials/balance-sheets`：12 个字段（`total_assets/bank_deposit/fund|stock|bond_investment/transactional_financial_assets/other_assets/total_liability/other_liability/owner_total_equity/undistributed_profit/liability_and_owner_equity`）；三表展示接口返回的全部报告期（胶囊切换，最多 4 个），右上角标注所选期发布日。
- `corporate-actions/dividends`：`dividend_total` 是**累计每份分红（元/份）**，等于各期 `per_ten_cash_before_tax` 之和 ÷ 10（2026-12-09 实测 510300.SH：14 期合计 8.8 元/10 份 → `dividend_total=0.88`），不要与每 10 份现金分红混用；`dividend_count` 是记录总数。`item[].progress` 上游仅注明「分红进度」，实测返回字符串数字（如 `"2"`）或中文（如「实施」），**编码含义未公开**，客户端原样展示、不做映射、不参与派生计算。`item[]` 全部日期（发布/权益登记/除息/派息/红利再投资/收益基准/分红相关）与税前/税后均展示。
- `portfolio/stock-report-dates|bond-report-dates`：`report_type` 枚举（**上游文档未给取值，2026-12-10 实测**）：

  | 取值 | 含义 | 实测结果 |
  | --- | --- | --- |
  | `quarter` | 季度报告期 | `code=0`，`report_type_name=季度` |
  | `year` | 年度报告期（年报） | `code=0`，`report_type_name=年度`；510300.SH 返回 5 个年度报告期 |
  | `annual` 等其它值 | 非法 | `code=5003`，`message="Fund stock report dates status 9100"` |

  `stock-history`/`bond-history` 的 `report_type` 必须与日期查询一致，否则同样 5003；`stock-history|bond-history` 需 `end_date=yyyy-MM-dd`（取报告期 `end_date_ms` 转换）；ETF 的 `bond-history` 返回空。
- `news/article-list`：`has_more` + `item[]`；`diagnostics/detail` 另有 `peer_dimensions`（同类平均，`integrate_score` 常 null）与 `resilience/peer_resilience`（`time_type` → hYear/oYear/tYear/fYear）。
- 涨跌停池（`special-data/limit-up-pool|limit-down-pool|limit-break-pool`）：`date_ms` **必填**（交易日零点毫秒；缺省时 `pagination.total=0`），另有 `page/size/sort_field/sort_dir`；`sort_field` 实测可用 `limit_up_time`/`last_limit_time`/`price_change_ratio_pct`；`item[]` 见 `special_market.dart`。
- QDII 额度（`quota/summary|list`）：两套 `tab` 枚举不同——`summary` 用 `nazhi100/meigukeji/biaopu/yatai/ouzhou`（可一次传 5 个，返回 5 条汇总），`list` 用 **`remen/meiguo/yatai/ouzhou`**（传其它值返回空数组）；`list` 的 `item[].sub_tab[].fund_list[]` 是分组结构，客户端已展开；`buy=true` 过滤可购；字段均为上游原样字符串。
- `market/historical-batch`：`thscodes` **≤10**、`interval` 仅 `1d`、`start/end` 毫秒；返回 `data.item[]{thscode, timestamp, item[]{date_ms,open_price,high_price,low_price,close_price,volume,turnover}}`（批量对比页用）。
- `performance/nav-snapshot`：`thscodes` 逗号分隔 **1–20 只**；返回 `data.item[]{thscode,unit_nav,adj_nav}`（场内/场外均可，自选 `.OF` 净值兜底）。
- 仍未接入：`financials` 批量端点（本轮只做单标的）。


## futures

| Method | Path | Availability |
|---|---|---|
| GET | `/api/futures/varieties/list` | 公开 |
| GET | `/api/futures/variety-plates/list` | 公开 |
| GET | `/api/futures/contracts/detail` | 公开 |
| GET | `/api/futures/contracts/list` | 公开 |
| GET | `/api/futures/prices/intraday` | 公开 |
| GET | `/api/futures/prices/daily` | 公开 |
| GET | `/api/futures/positions/variety-daily` | 公开 |
| GET | `/api/futures/positions/company-variety-daily` | 公开 |
| GET | `/api/futures/positions/contract-daily` | 公开 |
| GET | `/api/futures/positions/contract-historical` | 公开 |
| GET | `/api/futures/positions/company-list` | 公开 |
| GET | `/api/futures/basis/main-continuous-latest` | 公开 |
| GET | `/api/futures/basis/historical` | 公开 |
| GET | `/api/futures/warehouse-receipts/historical` | 公开 |
| GET | `/api/futures/fundamentals/indicators-historical` | 端内专用 |
| GET | `/api/futures/contracts/main-continuous-list` | 公开 |
| GET | `/api/futures/contracts/main-list` | 公开 |
| GET | `/api/futures/contracts/secondary-main-list` | 公开 |
| GET | `/api/futures/contracts/commodity-index-list` | 公开 |

## hk-share

| Method | Path | Availability |
|---|---|---|
| GET | `/api/hk-share/ipo/application-list` | 公开 |
| GET | `/api/hk-share/ipo/calendar-list` | 公开 |
| GET | `/api/hk-share/ipo/issue-detail` | 公开 |

## index

| Method | Path | Availability |
|---|---|---|
| GET | `/api/a-share-index/baseinfo/new-concepts` | 端内专用 |
| GET | `/api/a-share-index/catalog/ths-index-list` | 公开 |
| GET | `/api/a-share-index/constituents/ths-stock-list` | 公开 |
| GET | `/api/a-share-index/prices/snapshot` | 公开 |
| GET | `/api/a-share-index/prices/historical` | 公开 |
| GET | `/api/a-share-index/prices/historical-batch` | 公开 |

## meta

| Method | Path | Availability |
|---|---|---|
| GET | `/api/meta/tickers/list` | 公开 |
| GET | `/api/meta/tickers/search` | 公开 |
| GET | `/api/a-share/calendar/trading-days` | 公开 |
| GET | `/api/futures/calendar/trading-schedule` | 公开 |
| GET | `/api/futures/calendar/session-timeline` | 公开 |
| GET | `/api/options/calendar/session-timeline` | 公开 |

## news

| Method | Path | Availability |
|---|---|---|
| GET | `/api/news/article/detail` | 公开 |
| GET | `/api/news/notice/detail` | 公开 |
| GET | `/api/news/topic/hot-list` | 公开 |
| GET | `/api/news/anomaly/analysis` | 公开 |
| GET | `/api/news/stock/timeline-list` | 公开 |
| GET | `/api/news/flash/list` | 公开 |
| GET | `/api/news/flash/refresh` | 公开 |
| GET | `/api/news/events/search` | 端内专用 |

## options

| Method | Path | Availability |
|---|---|---|
| GET | `/api/options/varieties/list` | 公开 |
| GET | `/api/options/contracts/detail` | 公开 |
| GET | `/api/options/contracts/list` | 公开 |
| GET | `/api/options/prices/intraday` | 公开 |
| GET | `/api/options/prices/daily` | 公开 |

## README.md

| Method | Path | Availability |
|---|---|---|

## market-dumps

| Method | Path | Availability |
|---|---|---|
| GET | `/api/dump/market-dumps/daily-k/download-url` | 公开 |
| GET | `/api/dump/market-dumps/daily-k-10d/download-url` | 公开 |
| GET | `/api/dump/market-dumps/adjustment-factors/download-url` | 公开 |
