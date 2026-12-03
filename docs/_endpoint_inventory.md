# hithink-finance 端点全量清单

由 references/api/*/README.md 自动生成。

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
