# 能力缺口与「不支持功能」登记

> 一句话规则：**遇到「不支持 / 做不了」先查接口契约与实测，确认是不是 API 硬限制；没确认的一律登记到本文件，标注证据与后续优化，不当成永久阻塞。**

## 1. 登记流程

1. **先排查，再下结论**
   - 查 `docs/api-contract.md` 的参数表与 `docs/_endpoint_inventory.md` 的 Availability（`公开` / `端内专用，客户端可用`）；
   - 有真实 Key 时实测一次（记录请求、错误码、响应片段）；没有 Key 就把状态标为 **待验证**，不要写成「接口不支持」。
2. **按三类归档**
   - **明确不支持**：契约或实测给出否定结论，附证据（文档小节 / `code=...`）；
   - **未承诺 / 待验证**：契约没写、或只写了「结构与 A 股一致」这类含糊表述；
   - **客户端待办**：与 API 无关，是我们自己没实现。
3. **每条必须写清**：现象与影响、证据、当前绕过方案、后续优化项（可执行的一句话）。
4. **唯一事实来源**：结论写在本文件；README / `docs/development-plan.md` 只放链接，不重复结论。

## 2. 登记表

### U-1 指数周/月 K 线 —— 未验证（当前按产品约束收敛）

| 项 | 内容 |
| --- | --- |
| 现象 | 指数详情固定日 K，周期与复权选择器都不展示 |
| 证据 | `docs/api-contract.md` §3.2：A 股单标的 `historical` 的 `interval`「当前仅支持 `1d`」；§3.5 指数行情只说「字段结构与 A 股一致」，**没有单独列出指数 `interval` 的支持范围**。客户端 `fetchHistory` 实际会原样透传 `interval`，此前未做实测 |
| 影响 | 指数只能看日 K，无法看周/月 |
| 绕过 | 用日 K 观察；周/月需求暂缺 |
| 后续 | ① 拿真实 Key 请求 `GET /api/a-share-index/prices/historical?interval=1w/1mo` 验收结论：支持则打开指数周期选择，不支持则维持日 K；② **本地聚合方案已评估但暂不实施**——2026-12-04 产品决定：指数周/月只做 API 支持部分，不引入客户端聚合 |

### U-2 指数复权 —— 产品规则（非接口限制）

指数不是可交易证券，复权没有业务含义；详情页隐藏复权下拉，provider 侧强制 `AdjustType.none`。若将来产品要求，再单独评估。

### U-3 分时图 —— 契约未细化（待验证）

| 项 | 内容 |
| --- | --- |
| 接口 | `GET /api/a-share/high-frequency/intraday`（另见 `/historical`），Availability = 端内专用，客户端可用 |
| 现状 | `docs/api-contract.md` 未给出参数与响应字段，代码未调用；需要真实 Key 取样后补契约 |
| 影响 | 详情页暂无分时折线，只能看日 K 蜡烛 |
| 后续 | 用真实 Key 取样 → 补 api-contract §3.x → 实现「当日 1 分钟折线 + 均价线」；先落契约再写代码 |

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
| 结论 | 服务端只认 `X-api-key` 头；本次提供的 Key 被判定为无效/已吊销，**接口能力验证（指数 `1w/1mo`、分时 `intraday`）需换有效 Key 后重跑** |
| 代码侧动作 | 业务码 2003 统一映射为 `AuthError`（此前会落成 `BusinessError`，UI 不给「检查 API Key」入口） |

## 3. 与其它文档的关系

- 接口事实：`docs/api-contract.md`、`docs/_endpoint_inventory.md`
- 排期：`docs/development-plan.md`（D-1 待办与 Wave 3 收口）
- 已知限制的用户口径：`README.md`「已知限制」段
