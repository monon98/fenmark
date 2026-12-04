# 实时数据探针（push probe）

用途：在**不改动 App** 的前提下，定时对同花顺服务端跑一遍「App 用到的全部实时接口」，
判断「服务端现在还能不能拿到数据」。任何接口变成 `code=0` 空数据、限流、鉴权失败、
参数错误、URL 过长（HTTP 400），都会在报告里单独标红——这样问题在 App 界面异常之前
就能被发现。

## 用法

```bash
# 跑全部探针（需要 Key；输出 Markdown 表）
HITHINK_API_KEY=xxx dart run tool/push_probe.dart

# 只跑指定的几项
HITHINK_API_KEY=xxx dart run tool/push_probe.dart quote_snapshot news_flash

# 输出 JSON（给监控系统/日志用）
HITHINK_API_KEY=xxx dart run tool/push_probe.dart --json
```

退出码：全部通过 `0`，任一项异常 `1`，便于挂到计划任务/CI。

## 覆盖的数据源（13 项）

| 探针 | 接口 | 抓什么 |
| --- | --- | --- |
| quote_snapshot | `/api/a-share/prices/snapshot` | 自选/详情/成分股共用行情 |
| index_snapshot | `/api/a-share-index/prices/snapshot` | 首页指数 |
| kline_daily | `/api/a-share/prices/historical` | 日 K |
| valuations | `/api/a-share/valuations/snapshot` | 估值卡 |
| financials | `/api/a-share/financials/indicators` | 财务指标 |
| index_constituents | `/api/a-share-index/constituents/ths-stock-list` | 成分股 |
| fund_profile / fund_holdings / fund_snapshot | `/api/fund/*` | 基金详情 |
| news_hot_list / news_flash / news_stock_timeline | `/api/news/*` | 资讯三入口 |
| ticker_search | `/api/meta/tickers/search` | 搜索 |

判定：无传输错误、`code == 0`、样本里能找到标记字段（如 `thscode`/`title`/`pe_ttm`）
才算通过；`code == 0` 但集合为空会被标成「静默空数据」，不通过。

## 频率与成本

一次全量 = **13 个请求**（每个接口 1 次），串行约 2–4 秒；服务端无额外负担。

| 频率 | 请求/小时 | 请求/天 | 说明 |
| --- | --- | --- | --- |
| 5 分钟 | 156 | ~3.7k | 推荐：足够早发现问题 |
| 15 分钟 | 52 | ~1.2k | 省一点，发现延迟最多 15 分钟 |
| 1 小时 | 13 | ~312 | 只在开盘/收盘前后跑更划算 |

只监控核心 5 项（快照、要闻、快讯、个股新闻、基金持仓）= 60 次/小时。

## 成本表：本机推送服务（待确认后实现）

| 项 | 取值 | 说明 |
| --- | --- | --- |
| 部署 | 用户电脑常驻一个进程 | 不需要云服务器；浏览器过盾在桌面侧完成 |
| 数据来源 | 与 App 完全相同的一组接口 | 见上表 |
| 轮询频率 | 行情 30s / 资讯 60s / 基金持仓 1h | 复用 App 的 TTL 口径 |
| 请求量 | 约 3k/天（13 项 ×96 轮 + 行情） | 与探针同量级 |
| 推送方式 | 本机 WebSocket / HTTP long-poll；App 侧 1 次/5 分钟 | 命中缓存时 0 请求 |
| 存储 | SQLite 单文件 | 24h 数据约几十 MB |
| 失败处理 | 探针报告 + 重试退避 | 同 App 的重试拦截器 |

> 探针只读、不写业务表；推送服务是否落地、以什么形式落地，需用户确认后再实现。
