# 派生数据与手工计算登记

> 本文件登记项目里**不直接来自接口、由客户端推算出来的数据**。
> 维护约定见文末，新增/修改派生计算必须同步更新本表。

## 1. 约定（用户要求，自 2026-12-06 起）

1. **优先用接口字段**：需要额外数据时先查 `docs/api-contract.md`、`docs/llms-full.txt`，
   确认接口是否已直接返回；有字段就不要在客户端算。
2. **确实要算，先确认方案**：写清楚「算什么、输入是什么、为什么接口没有、误差/风险」，
   经用户确认后再实现，不允许默默补算。
3. **实现后登记**：在下表新增一行（位置、用途、算法、降级策略、风险），并补测试。
4. 涉及涨跌颜色/数值时，接口字段优先顺序保持与下表一致；改顺序视为方案变更，需重新确认。

## 2. 行情类

| # | 位置 | 用途 | 算法 | 输入来源 | 为什么不由接口给 | 风险 / 降级 |
|---|------|------|------|----------|------------------|-------------|
| 1 | `lib/features/stock_detail/application/stock_detail_provider.dart` `stockRecentKlinesProvider`（`RecentKline.prevClose`） | 详情页「近期数据」卡片每根的昨收 | 取同一序列里**更早一根**的 `lastPrice`；第一根为 `null` | `/api/a-share/prices/historical`（日 K） | 历史 K 线返回的 `Quote` 没有 `prev_price` 字段 | 第一根显示 `--`；停牌/缺根时该根 `--`（不猜测） |
| 2 | `lib/features/stock_detail/presentation/stock_detail_page.dart` `_KlineRow` | 卡片内涨跌额/涨跌幅与红绿 | `change = close - prevClose`；`pct = change / prevClose * 100` | 同 #1 | 同 #1 | `prevClose` 为空 → 显示 `--`、颜色取中性 |
| 3 | `lib/features/stock_detail/presentation/daily_klines_page.dart` `dailyChangePct` | 「最近日 K」全量页每根涨跌幅 | `(close / base - 1) * 100`，`base` 依次取：列表更早一根收盘 → `bar.prevPrice` → 接口 `priceChangeRatioPct` | 日 K 历史 + 快照字段 | 历史接口不带昨收 | 翻页边界那一根可能缺 `base`；`base=0` 不除零，回退接口涨跌幅 |
| 4 | `lib/features/stock_detail/presentation/widgets/kline_chart.dart` `volumeIsUp` | 成交量柱红/绿 | 依次：`priceChange > 0` → `lastPrice >= prevPrice` → `lastPrice >= openPrice` → 默认涨 | K 线 `Quote` | 成交量接口不返回方向，只能由价格推 | 极端缺字段时可能同色；默认按涨处理 |
| 5 | `lib/features/stock_detail/presentation/widgets/kline_compare_chart.dart` `typicalPriceOf` | 「趋势图」代表价 | 有值的 `open/high/low/close` 求算术平均（用户命名为「高开低收/4 加权」） | 日 K `Quote` | 接口没有代表价字段 | 某日缺字段时按实际有值项平均；全缺则跳过该点 |
| 6 | 同上 `CompareLine.changePct` / `_toChangePct` | 趋势图各线涨跌幅 | 以**当前视窗第一根**的代表价为基准：`(price / base - 1) * 100` | 同 #5 | 接口不提供「相对视窗起点」的涨跌幅 | 缩放/切区间后基准会变（这是需求语义，不是 bug） |
| 7 | 同上 `_align` / `_ordered` | 个股与基准按日期对齐 | 基准只取 `timestamp <= 个股当日` 的最后一根，再按并集日期补齐 | 个股日 K + 基准指数日 K | 批量接口按各自日期返回，不保证同日齐全 | 停牌日个股沿用上一根；基准缺日该点为空 |
| 8 | `lib/features/stock_detail/presentation/stock_detail_page.dart` `_visibleForPreset` + `klinePresetsFor` | 周期预设（近1月/3月/…）换算成可见根数 | 以最新一根时间往前推 N 个自然日，数出落在窗口内的 K 线根数（至少 2 根） | 已加载的日/周/月 K | 接口只有日期区间，没有「最近 N 天几根」 | 自然日近似交易日；节假日附近根数会略少 |
| 9 | `lib/core/config/market_clock.dart` `MarketClock.status/isTrading/isTradingDay` | 「交易中/已收盘/休市」三态文案与行情缓存 TTL | 交易日历（`calendar/trading-days`，本地缓存） → 未覆盖时回退「周一至周五」+ 09:15–11:30、13:00–15:05 | 服务端交易日历 + 本地时钟 | 接口只给日期列表，不返回交易状态；离线首次启动可能没有日历 | 日历覆盖到的日期含节假日判断；覆盖不到（离线/跨年）回退工作日近似 |

## 2.1 基金图表

| # | 位置 | 用途 | 算法 | 输入来源 | 为什么不由接口给 | 风险 / 降级 |
|---|------|------|------|----------|------------------|-------------|
| 31 | `lib/features/market/presentation/compare_page.dart`（复用 `KlineCompareChart`） | 「批量对比」归一化基准 | 取窗口内首个有值代表价为 100，其余按比例换算 | `/api/a-share/prices/historical-batch`、`/api/a-share-index/prices/historical-batch`、`/api/fund/market/historical-batch` | 接口只返回绝对价格，没有「相对窗口起点」 | 窗口首日停牌/缺数据时以首个有值点为准；三类标的共用同一套算法；A 股批量接口支持日/周/月线，指数与场内基金固定日线 |
| 32 | `lib/features/stock_detail/presentation/widgets/kline_weekly_overview.dart` | K 线对比图「归一化 100」 | 开关打开时每条线以窗口首点收盘价归一为 100，坐标轴展示指数点位 | `/api/a-share-index/prices/historical`（基准线） | 接口只给绝对点位，没有相对基准 | 首点缺失的线跳过不画；tooltip 仍显示百分比 |
| 33 | `lib/features/stock_detail/presentation/widgets/kline_weekly_overview.dart` | 日 K 下方周线概览 | 按「周一为起点」把日线聚合为周 K（开盘取首根、收盘取末根、高低取极值），点击/横拖回调该周起止下标 | 同 K 线日线数据 | 新增周线概览联动与多周期切换 | 不足两周不展示，最多最近 30 周；仅日 K 周期展示 |

## 2.2 K 线指标与区间统计

| # | 位置 | 用途 | 算法 | 输入来源 | 为什么不由接口给 | 风险 / 降级 |
|---|------|------|------|----------|------------------|-------------|
| 32 | `lib/features/stock_detail/application/kline_indicators.dart` | MA5/10/20/60 叠加 | 收盘价简单移动平均（`last_price` 作为收盘，缺值处断开，前 N-1 根为 null） | `/api/a-share/prices/*`、`/api/a-share-index/prices/*`、`/api/fund/market/*` 的 OHLCV | 接口只给 OHLCV，无均线字段 | 数据不足 N 根时该线不画；缺失收盘价前后不跨段计算 |
| 33 | 同上 | MACD(12,26,9) | EMA12/EMA26（首根取收盘价），DIF=EMA12−EMA26，DEA=DIF 的 9 期 EMA，柱=DIF−DEA | 同上 | 同上 | 前 33 根为预热期，值缺失或为 0，不参与解读 |
| 34 | `KlineRangeStatsBar`（`kline_chart.dart`） | 可视区间统计条 | 区间涨跌=(末收−首收)/首收；最高/最低取窗口极值；振幅=(最高−最低)/首收；量/额为窗口求和；根数为窗口根数 | 当前已加载 K 线的 OHLCV（含续拉段） | 接口无「窗口统计」 | 首收不是昨收：区间振幅与单日振幅口径不同；续拉后随窗口刷新，不含未加载数据 |

## 3. 财务/时间类（派生逻辑，非数值换算）

| # | 位置 | 用途 | 算法 | 风险 |
|---|------|------|------|------|
| 10 | `lib/features/stock_detail/application/stock_detail_provider.dart` `financialReportCandidates` | 选择「最近 3 个已过披露日」的报告期 | 按 Q3 10/31、中报 8/31、Q1/年报 4/30 的披露日倒推 | 披露日提前/延后时可能拿不到最新期或重复请求空数据 |
| 11 | `lib/features/news/presentation/news_page.dart` `newsEncodedSeqOf` | 判断链接能否走 `article/detail` | 正则提取 URL 末段 20 位密文 | 旧版数字 id 直接判不可用（走 WebView） |

## 4. 展示层单位换算（不是业务计算，仅登记备查）

- `Fmt.compact`：金额按 1e8/1e4 缩写为「亿/万」；`Fmt.price/percent` 的四舍五入。
- `Fmt.freshness`：按 `asOf` 与本地时间差生成「刚刚 / N 分钟前」。
- 财务三表 `_format`：`percent=true` 的指标直接拼 `%`（接口已是百分数，**未再乘 100**）。

## 5. 已知的「接口可替代」候选

| 手工计算 | 可替代接口/字段 | 状态 |
|----------|----------------|------|
| 日 K 昨收（#1/#2/#3） | 快照 `prev_price`（仅当日）；指数/个股历史接口无昨收字段 | 待接口支持；当前保留补算 |
| 成交量方向（#4） | 无 | 保留 |
| 交易状态（#9） | 无 | 已接入 `calendar/trading-days`（本地缓存 + 失败回退工作日近似） |
