# 兼容性与一次性代码清单

> 目的：把「为兼容旧数据 / 旧接口 / 旧偏好而写的分支」与「一次性兜底、临时方案、单点脚本」集中登记，
> 后续统一清理或收敛，避免散落在业务代码里被误当成正式逻辑。
> 生成时间：2026-12-09。新增兼容代码时请同步本文件；清理后把对应行删除。

## 1. 日期 / 数值格式兼容

| 位置 | 兼容内容 | 处理建议 |
| --- | --- | --- |
| `lib/features/market/application/special_data_providers.dart:62` `_dateKey` | 兼容 `20261207` 与 `2026-12-07` 两种上游日期写法 | 上游若统一为 `yyyyMMdd` 可删；保留也不影响正确性 |
| `lib/core/models/special_market.dart:111` | 天梯日期按 `yyyyMMdd` 字典序倒序兜底 | 上游返回顺序稳定后可删 |
| `lib/core/network/hithink_client.dart` `_ymd` / `_ymdDash` | 毫秒/字符串互转的两种日期格式 | 保留（协议层必需） |

## 2. 响应结构兼容

| 位置 | 兼容内容 | 处理建议 |
| --- | --- | --- |
| `lib/core/network/hithink_client.dart:1585` `_asList` | `item` 可能是 `List`，也可能是 `{list: []}` / `{item: []}` | 若上游统一为 List 可删；需要一次全端点回归 |
| `lib/core/models/json_utils.dart:63` `firstNonEmpty` | 兼容 `item` / `list` / `records` 键名差异 | 同上 |
| `lib/core/models/special_market.dart:1271` | 资产配置兼容 `[{date: 0.1}]` 与 `{date: 0.1}` 两种结构 | 上游固定后删旧分支 |
| 基金 `heavy_assets` 解析 | 兼容 List 与 Map 两种标的重仓结构 | 上游固定后删旧分支 |

## 3. 上游参数变更 / 废弃

| 位置 | 变更 | 现状 |
| --- | --- | --- |
| `docs/api-contract.md` §3.4 `news/topic/hot-list` | `tab_id` 已废弃（传即 `1002`，U-20） | 客户端已不传；`important_only` 已接入 |
| `docs/api-contract.md` §3.4 `news/flash/list` | 栏目 `tag_id` 从「任意」收敛为六个公开值 | 客户端已提供栏目切换 |
| `news/notice/detail` | `seq` 改由 `notice/list` 提供（公告列表已按个股开放） | 客户端已改「列表 → 详情」 |
| `special-data/limit-up-statistics` | `date` 由「可选」改为客户端显式传（交易日规则） | 已统一走 `MarketClock.tradeDate()` |

## 4. 偏好 / 缓存兼容

| 位置 | 兼容内容 | 处理建议 |
| --- | --- | --- |
| `lib/features/news/data/news_tab_prefs.dart` | 旧频道名 `notice` 映射为「热门深度专题」，旧数字 2 → 频道 1 | 旧版本用户占比足够低后可删 |
| `lib/features/watchlist/data/watchlist_prefs.dart` 等 | 旧分组顺序 / 旧默认名 | 低优先级，暂保留 |
| `lib/core/network/...` Key 迁移 | 旧 `api_key` 存储位置迁到安全存储 | 多版本后才可删 |

## 5. 客户端兜底与降级（不要删，但需明确边界）

| 位置 | 兜底 | 说明 |
| --- | --- | --- |
| `lib/core/network/hithink_client.dart:828` `fetchShortTermBenchmark` | 一次批量请求 3 条基准 | 避免三次单标的请求；非兼容代码 |
| `lib/features/fund/presentation/fund_detail_page.dart:284` | 场外基金无快照时以净值兜底 | U-21 的官方绕过 |
| `lib/features/stock_detail/presentation/stock_detail_page.dart:66` | 类型未知时按代码后缀推断 A 股 | 搜索接口档案缺失时的降级 |
| `lib/core/data/watchlist_repository.dart:283` | 解析不到 instrument 时按后缀显示类别 | 自选列表兜底 |
| `lib/core/data/quote_repository.dart:139` | 指数周/月 K 走批量接口 | 协议限制（U-1） |
| `lib/features/market/application/special_data_providers.dart` | 龙虎榜 `date` 回退最近交易日、涨停统计日期回退 | 09:00 取数规则 |
| `lib/features/market/presentation/auction_*` | `data_status=final/live/ready/''` 均视为就绪 | U-18 |
| `lib/core/storage/token_store.dart:44` | `--dart-define` 开发 Key | 仅 debug |

## 6. 一次性 / 临时方案

| 位置 | 内容 | 后续 |
| --- | --- | --- |
| `tmp/patch_*.py`、`tmp/*.py` | 单文件按字节补丁脚本（保留 EOL） | 不提交；用完即删 |
| `tool/api_contract_check.dart` | 契约核对脚本 | 保留，按需更新 |
| `docs/llms.txt` / `docs/llms-full.txt` | 上游 API 文档快照 | 每次上游更新后整文件替换，不做手改 |
| `lib/shared/widgets/top_toast.dart` | 「加入/移出自选」一次性反馈 | 正式交互，保留 |

## 7. 已知清理批次（后续一次性处理）

1. **P1**：`_asList` / `firstNonEmpty` 的结构兼容分支——先全端点回归，确认上游字段稳定后收敛。
2. **P1**：资产配置 `[{date: pct}]` 旧结构——确认线上数据只回 Map 后删除。
3. **P2**：资讯旧频道 `notice` → 热门深度专题的偏好映射——随下一版频道调整一起删。
4. **P2**：`_dateKey` 的 `yyyy-MM-dd` 分支——上游统一后删。
5. **P3**：`tmp/` 补丁脚本与一次性校验脚本——阶段性清理，不入库。
