# Fenmark 开发计划与落地记录

> §3–§5 的波次是 2026-12 初的历史计划，实际落地见 §9；未完成事项统一在 `todo.md`。
> 本文 §0–§5 是 2026-12-03 的起点计划与波次划分，保留作决策/过程记录；当前能力以 `README.md` 能力矩阵与 `docs/architecture.md` 为准，落地提交见 §9，未完成项见 `todo.md`。
> §3–§5 的 `- [ ]` 是初始计划原文，未逐项回填，不代表当前仍未完成；如需确认状态请回源码或 `README.md` 能力矩阵。

> 状态：**Wave 0 已完成**（脚手架 + 网络/存储/状态/路由骨架已落地）。
> 目标：用 4 条互相不重叠的工作流把 MVP（A 股行情 + K 线 + 自选股）推到可发布。
> 依据：`docs/product-architecture-spec.md` §0、`docs/architecture.md`、`docs/routing-and-state-management.md`、`docs/data-model-and-storage.md`、`docs/api-contract.md`、`docs/ui-design-spec.md`、`docs/settings-page-api-token.md`、`docs/testing-plan.md`。

---

## 0. 起点快照（2026-12-03）

| 能力 | 位置 | 状态 |
| --- | --- | --- |
| 设计 Token（色板/间距/圆角/动效/阴影） | `lib/shared/tokens/` | ✅ 完整，可直接用 |
| 网络层（Dio + 鉴权头 + 重试） | `lib/core/network/` | ✅ 完整 |
| 信封解析与错误模型 | `lib/core/network/api_envelope.dart`、`lib/core/error/app_error.dart` | ✅ 完整 |
| 同花顺接口客户端 | `lib/core/network/hithink_client.dart` | ✅ 现覆盖行情/财务/基金/资讯/竞价/异动/龙虎榜/热榜/新股等 50+ 接口（「估值待补」已完成） |
| SQLite Schema | `lib/core/storage/app_database.dart` | ✅ 起点 7 张表；现 8 张表 + 增量迁移（v2 起） |
| Token 安全存储 | `lib/core/storage/token_store.dart` | ✅ |
| 数据模型 | `lib/core/models/` | ✅ `Quote` / `Instrument` / `Kline`（手写 fromJson） |
| 缓存优先 Repository | `lib/core/data/` | ✅ 行情快照、日 K、标的检索 |
| Riverpod 依赖注入 | `lib/core/di/providers.dart` | ✅ |
| 路由 + 底部四 Tab 壳 | `lib/app/router.dart`、`lib/app/app_shell.dart` | ✅ 已联调跳转逻辑 |
| 页面骨架 | `lib/features/*/presentation/` | ✅ 全部页面已落地（清单见 README 能力矩阵） |
| 测试 | `test/`、`integration_test/` | ✅ 673 例（135 个测试文件）+ 2 个真机集成用例 |

**自检命令**：

```bash
# 本机（Windows + DSH）：flutter/dart 垫片不可靠，直接走 SDK
DART="D:/Software/flutter/bin/cache/dart-sdk/bin/dart.exe"
TOOLS="D:/Software/flutter/bin/cache/flutter_tools.snapshot"
$DART $TOOLS pub get
$DART $TOOLS analyze              # 必须 0 issue
$DART $TOOLS test                 # 当前 673 例
$DART $TOOLS build apk --debug    # 需 Android SDK；CI 里跑 release APK
$DART $TOOLS run -d windows
```

> 提交前还要跑 `dart format --set-exit-if-changed lib test`；CI 门禁与基线见 `docs/testing-plan.md` §9/§16。

> 本仓库不使用 `build_runner` 代码生成（无 `*.freezed.dart` / `*.g.dart`）；仅界面文案通过 `flutter gen-l10n` 生成 `lib/l10n/generated/`。

---

## 1. 工作流划分（按「文件归属」切，不按「层」切）

并行开发最大的坑不是任务多，而是**两个人同时改同一个文件**。所以切分原则是：**每条工作流独占一批文件**，跨流只通过「契约文件 + provider 名」通信，不互相 import 私有实现。

| 流 | 负责功能 | 独占目录/文件 | 依赖 |
| --- | --- | --- | --- |
| **A · 行情与 K 线** | 大盘指数、个股详情、K 线图、多周期切换 | `lib/features/market/**`、`lib/features/stock_detail/**`、`lib/shared/widgets/charts/**` | 基础设施（已完成） |
| **B · 搜索与自选** | 标的搜索、自选列表 CRUD、排序、分组 | `lib/features/search/**`、`lib/features/watchlist/**`、`lib/core/data/watchlist_repository.dart` | 基础设施 + DB 表 |
| **C · 设置·安全·引导** | Onboarding、API Key 管理、缓存治理、隐私与导出设置 | `lib/features/settings/**`、`lib/features/onboarding/**`、`lib/core/security/**` | 基础设施 |
| **E · 测试与工程化** | fixtures、单测/Widget 测、CI、lint、覆盖率门禁 | `test/**`、`integration_test/**`、`.github/workflows/**`、`analysis_options.yaml` | 各流的公开 API（契约先行） |
| **D · 图表与视觉打磨**（Wave 2 起） | 分时图/蜡烛图组件、动效、空态、暗色细节 | `lib/shared/widgets/**`（除 A 的 charts 目录）、`lib/app/theme/**` | A 完成首版后 |

**公共文件（改动必须由 lead 走 PR，或先在此登记）**：

| 文件 | 冲突风险 | 规则 |
| --- | --- | --- |
| `lib/core/di/providers.dart` | 高 | 各流**只追加**自己的 provider，追加时保持分组注释；不改他人条目 |
| `lib/app/router.dart` | 中 | 新增页面前先登记路由 path；不重排已有路由 |
| `pubspec.yaml` | 高 | 新增依赖需在任务上注明理由与体积影响，由 lead 合并 |
| `lib/core/models/**` | 中 | 字段变更必须同步 `docs/data-model-and-storage.md` 与 fixtures |
| `lib/core/data/quote_repository.dart` | 中 | A 可扩展 K 线方法，B/C 只调用不改内部 |

---

## 2. 波次（Wave）与并行度

**进展（2026-12-03）**：Wave 1 的 A / B / C 三条流已由子代理并行完成并合入 `master`——
市场页刷新与跳转、详情页（盘口 + 估值 + 近 5 日K）、搜索与最近搜索、自选 CRUD（乐观更新 + 撤销）、
设置页连接测试与数据管理占位；E 流的 fixtures、CI 工作流、纯 Dart 冒烟脚本已就绪。
剩余：`flutter analyze` / `flutter test` 需在沙箱外跑一遍（§7），以及 Wave 2 各项。
> 2026-12-04 起 Wave 2/3 已逐步落地（K 线 2.0、自选增强、导出、CI 等），见 §9；后续能力扩展（基金/资讯/特色数据）不在原波次内，按 §9 记录。

```
Wave 0  ✅ 已完成（1 人 / 本会话）
   脚手架 · 依赖 · Token · 网络 · DB · 模型 · DI · 路由骨架 · 5 个页面 stub

Wave 1  ⏩ 立刻并行（4 条流同时开工，互不阻塞）
   ① A-1 指数行情 + 个股详情首版    ② B-1 搜索 + 自选 CRUD
   ③ C-1 Onboarding/Token 加固      ④ E-1 测试地基 + CI

Wave 2  ⏩ 首版合入后并行（3 条流）
   ⑤ A-2 K 线图（蜡烛图/分时图）    ⑥ D-1 视觉与动效打磨
   ⑦ B-2 自选排序/拖拽/分组         ⑧ C-2 缓存治理与隐私导出

Wave 3  串行收口（1 人主导，其余 review）
   性能剖析 → 无障碍审计 → 集成测试 → 发布检查清单
```

**并行数建议**：3–4 条流同时进行最划算；超过 4 条时 `providers.dart`/`router.dart` 的 merge 成本会吃掉收益。

---

## 3. Wave 1 任务清单（可直接开工）

### A-1 · 大盘指数 + 个股详情首版（约 2 天）

- [ ] `market_page.dart`：接入 `marketViewControllerProvider`（已有），补下拉刷新、指数卡片点击 → 详情页、错误态 `ErrorView` 走通。
- [ ] `stock_detail_page.dart`：补「同板块/相关标的」占位；涨跌色用 `palette.riseFall`（A 股红涨绿跌，已实现）；补 `Fmt.freshness` 数据时效。
- [ ] 修复已知编译问题（见 §7「已知遗留」）。
- [ ] `quote_repository.dart` 增加 `loadValuations()`（PE/PB/市值，接口 `GET /api/a-share/valuations/snapshot`）。
- **验收**：配置有效 Key 后，市场页 11 个指数 30s 内出数；断网时显示 `StaleNotice` + 缓存数据；详情页从搜索/指数列表进入均正常。

### B-1 · 搜索 + 自选 CRUD（约 2.5 天）

- [ ] `search_page.dart`：300ms 防抖（已有）、空态/无结果态、最近搜索（存 `app_settings`）。
- [ ] 新建 `lib/core/data/watchlist_repository.dart`：`list()/create(name)/rename/add(thscode)/remove/thscode 是否已加`，乐观更新 + 失败回滚。
- [ ] `watchlist_providers.dart`：`watchlistProvider`（AsyncNotifier，含 `QuoteResult` 合并行情）。
- [ ] `watchlist_page.dart`：列表 + 下拉刷新 + 长按删除（带撤销 SnackBar）+ 已自选按钮态同步到详情页。
- **验收**：新建/重命名/删除/加删标的全部落库，重启后仍在；10 只自选串行刷新 < 1.5s（批量接口 ≤10 一次请求）。

### C-1 · Onboarding / Token 加固（约 1.5 天）

- [ ] 首次启动引导补「为什么需要 Key」+ 获取链接（外跳 `url_launcher`，或复制链接）。
- [ ] Key 校验：格式预检 + 一次真实请求；失败不落库（已实现，补单测）。
- [ ] 设置页补「导出 CSV」「清空自选」「版本检查」入口占位（实现留给 C-2）。
- [ ] 隐私文案与 `docs/security-privacy.md` 对齐：日志脱敏、Key 不落 SQLite。
- **验收**：无 Key → `/onboarding`；错误 Key → 明确提示且可重试；`flutter_secure_storage` 中无明文 Key 出现在任何日志。

### E-1 · 测试地基 + CI（约 2 天）

- [ ] `test/fixtures/api/`：快照/历史/检索/错误码/限流 五类 JSON（**从真实接口抓一次存下来**）。
- [ ] 单测：`api_envelope_test`、`hithink_client_test`（MockDio / mocktail）、`quote_repository_test`（sqflite_common_ffi 内存库，验证 TTL/回退/写库）。
- [ ] `test/widget/`：市场页三态（loading/error/data）、自选空态。
- [ ] CI：`flutter analyze` + `flutter test --coverage` + `dart format --set-exit-if-changed`。
- **验收**：`dart test` 全绿；核心网络与缓存层行覆盖率 ≥ 70%。

---

## 4. Wave 2 任务清单

### A-2 · K 线图（约 3 天）
- [x] 首版落地在 `lib/features/stock_detail/presentation/widgets/kline_chart.dart`（fl_chart 1.3 `CandlestickChart`，
  红涨绿跌、4% 纵轴留白、蜡烛宽度自适应、长按提示；`stockKlineBarsProvider` 与 5 日列表共用一次请求）。
  ⚠️ 原先计划的 `shared/widgets/charts/` 位置改为特性内，等周/月切换接入后再决定是否上移。
- [x] 日/周/月切换：仓库层在 `interval != 1d` 时自动改走批量接口（§3.3），UI 不感知差异；
  缓存按 `(thscode, interval, adjust)` 隔离，`stockKlineBarsProvider` 以 record 作 family key。
- [x] 复权切换（前/无/后）；长按提示含开盘/最高/最低/收盘/成交量。
- [x] 成交量副图：与蜡烛共享横轴下标、同宽柱体、红涨绿跌、不画坐标（无量时自动隐藏）。
- 缓存策略：日 K TTL 1 天（`AppConfig.klineTtl`），已实现覆盖判断。
- **验收**：切换周期/复权不闪烁（`AsyncNotifier` 保旧值 + `AnimatedSwitcher`）；500 根 K 线首帧 < 300ms。

### B-2 · 自选增强（约 2 天）
- [x] 排序：`ReorderableListView` + 右侧拖拽手柄（`onReorderItem` 新语义），乐观更新失败回滚；
  `WatchlistController.reorder` 补齐兜底（并发新增的条目追加到末尾）。设置页「清空自选」已接线。
- [x] 置顶：`watchlist_items.pinned`（schema v2 迁移，`ALTER TABLE` 补列），行内图钉按钮，
  乐观更新失败回滚；置顶项恒在未置顶项之前，拖拽不改变置顶状态。
- [x] 分组（多 watchlist）：`watchlist` 表本就支持多列表，激活列表 id 存
  `app_settings.active_watchlist_id`（无需迁移）；仓库补齐 list/create/rename/delete/activate，
  自选页顶部分组切换条（横向 chips，长按重命名/删除），新建分组即刻切换。
- [ ] 拖拽排序的 widget 测试。
- 自选列表批量行情：一次 `fetchQuotes`（≤10 分批并发）。

### C-2 · 缓存治理 + 隐私导出（约 2 天）
- [x] 自选 CSV 导出落地（`features/settings/data/watchlist_csv.dart`）：RFC 4180 转义、UTF-8 BOM、
  经 `export_saver.dart` 弹系统保存框由用户选择目录与文件名（2026-12-19 起）；
  未引入 `share_plus`（系统分享面板留到需要时再加）。
- [x] 缓存概览（行情快照条数、K 线根数、最近写入时间）+ 分表清理（仅清行情 / 仅清 K 线 / 全部）。
- [x] 到期缓存自动清理：`QuoteRepository.pruneExpired()` 按 `cached_at` 裁剪超过 30 天的行情快照与 K 线，
  启动时在 `main()` 里异步执行一次（失败只记日志，不阻塞首帧）。
- [x] 「仅 Wi-Fi 刷新」开关：`app_settings.wifi_only_refresh`，下拉刷新与市场页手动刷新在
  `NetworkProbe.isMetered()` 为真时跳过（下拉给 SnackBar）；交易时段自动刷新不受此开关限制。
- [x] 市场页 / 自选页 / 指数总览 / 指数成分股 / 个股与指数详情行情头 / 场内基金详情行情头 / 集合竞价基准与自选快照自动刷新：交易时段每 10 秒一次（统一 `AppConfig.quoteAutoRefreshInterval`），只在页面可见且应用前台时运行，盘后不发请求；场外基金、估值 / K 线 / 财务不自动刷新；集合竞价仅当前 Tab 且 09:25 后快照切终态补刷一次，竞价机会不刷新。
- [ ] 脱敏日志开关（`Redact` 已就绪）。

### D-1 · 视觉与动效（约 2 天）
- [x] 骨架屏首版（`shared/widgets/skeleton.dart`）：市场指数网格、详情头部/盘口/图表位，
  呼吸动画 0.8s 来回。
- [x] 页面转场：详情/换 Key 页统一「淡入 + 右滑 6%」，进入 200ms、返回 120ms（`router.dart` 的 `_detailPage`）。
- [x] 状态切换淡入：市场/详情的骨架→内容、加载→错误用 `AnimatedSwitcher` 交叉淡化，不再硬切。
- [x] K 线切换不闪烁：同条件刷新时保留旧图并压暗 45% + 细进度条，切周期/复权用淡入而非骨架闪烁。
- [x] 价格数字统一等宽字体（`shared/widgets/numeric.dart` 的 `tabular()`），列表/盘口/图表纵轴对齐。
- [x] 指数卡片改为 `Wrap` + 内容自适应高度，根治固定宽高比在字体缩放/窄屏下的 `BOTTOM OVERFLOWED`。
- [x] K 线支持横向拖动查看更早（视窗按屏宽 40–70 根自适应，仅平移不请求网络）。
- [x] 主题切换（跟随系统 / 浅色 / 深色，设置页「外观」卡片，持久化 `theme_mode`）。
- [x] 最近日 K 倒序（越靠近现在越靠上）。
- [x] 复权改为下拉、指数隐藏；K 线查询仍取 240 天，展示按屏宽自适应。
- [x] K 线分页：滑到最早一根后继续拉取更早 240 天，按 timestamp 去重合并，视窗按右端锚点定位（实现细节见 `docs/feature-catalog.md` §2.7「个股 K 线跨区间分页」）。
- [ ] 空态插画（当前用图标 + 文案）仍待做。
- [ ] 暗/亮主题的真机视觉走查（切换已可用，需逐页比对设计稿）。
- 暗/亮主题走查（`docs/ui-design-spec.md` §5）；补 `AppPalette` 若缺语义色。
- **验收**：`flutter analyze` 零 token 违规（自定义 lint 可后续加）。

---

## 5. Wave 3 收口

> 发布前逐项过 `docs/release.md`（签名、权限、合规、真机矩阵、回滚预案）。

- [x] 性能：列表统一 `ListView.builder` + `const` 子组件；骨架屏避免整屏 spinner。DevTools 帧剖析需真机（待办见 `docs/release.md` §3）。
- [x] 无障碍：`test/shared/palette_contrast_test.dart` 自动校验正文 7:1 / 次级 4.5:1 / 强调 3:1；K 线包 `Semantics` + `ExcludeSemantics`（屏幕阅读器只读一句摘要）；`ErrorView` 401 直达设置。TalkBack 走查仍待真机。
- [x] 集成测试骨架：`integration_test/app_smoke_test.dart`（默认不跑，真机 `flutter test integration_test -d <device>`）。
- [ ] 发布检查：`flutter build apk --release`、iOS archive、Web 构建体积、隐私清单 —— 需签名材料与真机，逐项过 `docs/release.md`。

**Wave 3 完成度**：沙箱内可做的（对比度、语义、集成骨架、冻结清单）已闭环；剩下 3 项全部依赖真机 / 签名材料。

---

## 6. 并行协作约定

1. **契约先行**：开工前先在 `docs/` 里定好 provider 名、路由 path、Repository 方法签名；实现可以晚，契约不能改着玩。
2. **每人一条分支**：`feat/market-kline`、`feat/watchlist`、`feat/token`、`chore/test-ci`；一 PR 一主题，≤ 600 行 diff。
3. **共享文件的改动**：`providers.dart`/`router.dart`/`pubspec.yaml` 只做「追加」，并在此文件 §1 的表格里登记一行。
4. **每天一次合并**：从 `master` rebase，不积压；冲突优先在自己分支内解决。
5. **Definition of Done**：功能可用 + 空/错/离线三态齐 + 至少 1 个单测或 Widget 测 + `dart analyze` 干净 + 文档/截图更新。

---

## 7. 环境与已知遗留

**工具链（当前，2026-12-14）**：

- 本机 Windows + DSH：`dart` / `flutter` 垫片不可靠，统一用
  `D:/Software/flutter/bin/cache/dart-sdk/bin/dart.exe D:/Software/flutter/bin/cache/flutter_tools.snapshot <cmd>`；
  需要写 SDK cache 的权限（本会话为 danger-full-access，`format` / `analyze` / `test` / `build` 均可跑）。
- 当前实测基线：`flutter analyze` 0 issue、`dart format` 无变更、673 例全绿、覆盖率 76.2%（不含生成的 `lib/l10n/generated`）、`flutter build apk` 通过
  （基线见 `docs/testing-plan.md` §16）。
- 仓库部分文件是 CRLF（如 `special_market.dart`、`router.dart`、`docs/api-contract.md`）；脚本改文件须按字节读写并保留原行尾，
  `dart format` 会保留各文件原行尾，避免整文件 diff。
- CI（GitHub Actions）：Flutter 固定 3.47.6 + JDK 17；`quality`（format/analyze/test/覆盖率门槛 60%）+
  `build-android`（release APK，无 upload keystore 时走 debug 签名，仅验证可构建）。日志不便直接查看时，
  用 job summary 与 annotation 定位（排障记录见 `docs/debug-records.md`）。
- `curl` 因 schannel 证书问题不可用，抓接口数据用 **PowerShell `Invoke-RestMethod`** 或 Dart HttpClient
  （`tool/api_contract_check.dart` 可作样板）。
- 本项目仍**放弃业务代码生成**（无 `build_runner` / freezed / json_serializable / riverpod_generator），模型与 provider 手写，
  容错解析集中在 `lib/core/models/json_utils.dart`；仅 l10n 使用 `flutter gen-l10n`。

**已知遗留（Wave 1 顺手修）**：

- [x] `docs/ui-design-spec.md` 的涨跌色表述已统一为 A 股「红涨绿跌」（`up` 红 / `down` 绿，文字用 `upText`/`downText`），2026-12-14 清掉旧 `green/red` 写法。
- [x] 指数代码（`000001.SH` 等）已用真实 Key 校验快照（`debug-records.md` 实测；契约见 `api-contract.md`）。
- [x] 静态分析与单测已在放宽权限后跑通；CI 以 analyze 0 issue + 全量测试 + 覆盖率门槛为门禁。

**已解决**：相对导入深度错误（已全量校验可解析）、`market_page`/`search_page` 缺 `app_error` 导入、
`DioExceptionType.transformTimeout` 未覆盖导致 switch 非穷尽。
**决策**：**放弃 freezed / json_serializable / riverpod_generator**，模型与 provider 全部手写
（`lib/core/models/json_utils.dart` 提供容错解析），仅保留 `flutter gen-l10n` 生成的界面文案代码。理由：手写业务模型换来「无业务生成物、克隆即
`pub get` 即编译」，也免去生成物随 SDK/插件版本漂移的维护成本。

---

## 8. 里程碑

| 里程碑 | 内容 | 状态 |
| --- | --- | --- |
| M0 | Wave 0：脚手架/网络/存储/路由骨架 | ✅ 2026-12-03 |
| M1 | Wave 1：市场/搜索/自选/设置全链路 | ✅ 2026-12-03 并行合入 |
| M2 | Wave 2：K 线图 + 打磨 + 缓存治理 + 导出 | ✅ 2026-12-06 起逐步落地 |
| M3 | Wave 3：集成测试 + 对比度/语义 + 发布清单 | ✅ 沙箱内可做项已闭环；签名/真机项见 `todo.md` §3 |
| M4 | 能力扩展（2026-12 中）：基金/资讯/特色数据/K 线 2.0 | ✅ 见 §9 与 README 能力矩阵 |

## 9. 2026-12 落地记录（对照提交）

- 市场数据入口重组 + 新股与募资合并：`706e3d8`；涨跌停专题合并与交易日共享：`e4bd157` / `3234673` / `2e8325a` / `1275a2a`。
- 龙虎榜三榜与行详情：`916ace1` / `18c26c2` / `f4884c0` / `7f003b1`；热榜三块与排名走势：`916ace1` / `81e98d2` / `07646a7`。
- 异动监控/解读：`6215761` / `07d8cc9`；集合竞价：`2a2f4d7` / `0fa56c1` / `3329589` / `333f817` / `11e43e7`。
- A 股新股更名与港股新股：`13a4624`；导出到系统下载 + macOS 权限：`c582673` / `1a803c9`。
- 质量基线：`flutter analyze` 0 issue、673 例单测全绿、行覆盖率 76.2%（15681/20573，不含生成的 `lib/l10n/generated`）。

### 2026-12-09 – 12-14 追加

- 能力扩展：基金全链路（档案/经理/多期财务/持有人/持仓多报告期/回测/日线/场内基金对比）、资讯多频道与正文/公告、
  集合竞价（快照/基准/机会）、异动（监控/解读）、龙虎榜（三榜/机构/营业部）、热榜与排名走势、新股与募资、
QDII 额度、批量对比、K 线 2.0（均线/MACD/区间统计/全屏/周线概览）、主题色六档与系统保存框导出。
- 品牌与文档：Fenmark 全量更名（`eb18ed4` / `a45beea` / `a9ba33c`）；文档收敛为 23 篇（`9b4caab` 等）；
  README 与 MIT LICENSE 刷新（`36d47cd`）；主分支统一 master（`74ecc06`）。
- CI：固定 Flutter 3.47.6、失败注解与会话摘要、UTC+8 取日修复（`a679246` / `90b67b9` / `8c24e29` / `e11b0e4`）；
  无 Key 构建 release APK artifact（`d9178b0` / `5086cd3`）。
- 文档口径：测试计划重写（当时 499 例 / 77.5% / CI 两步；2026-12-19 已更新为 673 例 / 76.2%）与待办收敛（已完成项迁入 `debug-records` /
  `ui-design-spec` / `testing-plan`）。
