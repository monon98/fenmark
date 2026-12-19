# 待办与未完成事项（统一登记）

> 所有「还没做完 / 已知缺口 / 预留未实现」的事项集中在这里，避免散落在各文档正文里。
> 状态图例：⏳ 进行中 · 📋 待开始 · 🚫 已确认不做。
> 已完成事项不在本文件保留：开发调试类记 `debug-records.md`、UI 规范类记 `ui-design-spec.md`、测试/工具类记 `testing-plan.md`、功能类记 `feature-catalog.md` 与 `CHANGELOG.md`。
> 上游接口限制的完整证据见 [`unsupported-features.md`](unsupported-features.md)（U-x 编号）。

## 1. 功能未完成

| 事项 | 状态 | 说明 / 依赖 |
| --- | --- | --- |
| K 线画线工具 | 🚫 | 用户决定不做（2026-12-11） |
| 财报/业绩事件标记（K 线） | 📋 | 依赖 U-23：上游无直接事件字段，需组合公告/财报日期 |
| 系统分享面板 | 📋 | 无系统分享面板（U-19）；详情页「分享」弹层提供复制摘要与行情头截图保存（系统保存框选择位置） |

## 2. 上游受限（客户端已兜底，等待上游变化）

| 能力 | 状态 | 现状 |
| --- | --- | --- |
| 指数周/月 K、复权 | 🚫 | U-1/U-2：接口只支持 1d，客户端隐藏周月切换 |
| 分时图 | 🚫 | U-3：无公开接口 |
| 估值总市值/流通市值 | 📋 | U-5：字段缺失 |
| 异动解读历史区间 | 📋 | U-13：上游 5003 不稳定，只按单日 / ≤30 天查询 |
| 异动监控日期参数 | 🚫 | U-14：接口忽略日期，只做「监控中 / 历史」两态 |
| 游资榜机构字段 | 🚫 | U-17：多为 null，展示前判空 |
| 基金资产配置 report_date_ms | 🚫 | U-22：恒为 null，用净值日期兜底 |
| 场外基金行情 | 🚫 | U-21：.OF 无快照/日线，详情页以净值兜底 |
| 财报事件日历 | 📋 | U-23：未接入（见 §1） |

## 3. 平台与发布

| 事项 | 状态 | 说明 |
| --- | --- | --- |
| Android 上传 keystore 首次生成 | 📋 | `scripts/gen_keystore.ps1` 需交互输入密码；本机未执行 |
| 真机验收矩阵（Android 12+） | 📋 | 见 [`release.md`](release.md) §7 清单 |
| 数据导入真机验收 | 📋 | 2026-12-17 新增 CSV / SQLite 导入（`file_picker`），需在 Android / iOS 真机验证文件选择、权限、覆盖与失败回滚；本轮未跑 Android 构建 |
| iOS / macOS 正式包验证 | 📋 | 仅 Windows/Android 验证过；2026-12-19 起导出/截图改系统保存框（`file_picker.saveFile`），需 iOS / macOS 真机实测保存与取消 |
| Android / iOS 系统保存框验收 | 📋 | 导出 CSV / SQLite 备份与分享截图保存均弹 `ACTION_CREATE_DOCUMENT` / 系统导出界面，需真机确认目录选择、取消、文件名与中文内容；Web 不支持 |
| 应用内更新真机验收 | 📋 | 2026-12-19 已实现 Android 应用内更新（启动 3 秒检查、设置页手动检查、下载/校验、未知来源权限与原生安装）；需发布带 `latest.json` 的下一版本后，在真机验证弹窗、下载取消/重试、权限引导与同签名覆盖安装；旧 `v0.1.0` Release 无清单 |
| Web 构建体积/兼容 | 📋 | 未做正式验收 |

## 4. 质量与设计

| 事项 | 状态 | 说明 |
| --- | --- | --- |
| 性能基线（帧率/启动） | 📋 | 采样方案与记录模板已写入 `testing-plan.md` §6.2–§6.6；待 Android 真机执行并回填数据 |
| TalkBack 真机走查 | 📋 | 主要页面语义标签与焦点顺序待 Android 真机验收 |
| 英文界面真机实测与细节改进 | ⏳ | 英文基础文案与布局适配初步完成（668 例通过）；基金详情、财报、K 线、资讯等详细页面需在 Android / iOS 真机逐页实测后继续改进 |

## 5. UI 优化改进（2026-12-14 审计）

> 来源：2026-12-14 UI 审计与 [ui-design-spec.md](ui-design-spec.md) v3；P0 优先，逐项完成后按文末约定移出。
> 2026-12-15：UI-06（设置页分组）已完成并移出（记 `ui-design-spec.md` §4.10 与 `CHANGELOG.md`）。
> 2026-12-16：自选页刷新失败保留、删除撤销恢复、分组管理入口已完成（记 `ui-design-spec.md` §4.3 与 `CHANGELOG.md`）；UI-09 保留「长列表无搜索」。
> 2026-12-15 晚：资讯页 P0/P1 优化完成（窄屏胶囊换行、旧列表 + 细进度条、回顶、错误/空态下拉刷新、翻页失败重试、置顶标签、内容限宽），记 `ui-design-spec.md` §4.4 与 `CHANGELOG.md`；UI-12 仅余已读/收藏，UI-13 仅余其余页面。
> 2026-12-16 晚：自选改为可折叠分组长列表 + 分组排序模式、全站弹层标题统一 `AppSheetTitle`（18/w600）已完成（记 `ui-design-spec.md` §4.3/§6.5 与 `CHANGELOG.md`）；UI-09 仍余「长列表无搜索」。
> 2026-12-16 凌晨：场外基金净值过时提示、市场数据分组标题 `SectionLabel` 与卡片对比度、市场/自选交易时段 10 秒自动刷新已完成（记 `ui-design-spec.md` §2.6/§3/§4.1/§4.3/§4.7 与 `CHANGELOG.md`）。
> 2026-12-16 中午：详情页行情头自动刷新完成（个股 / 指数详情行情头、场内基金详情行情头，交易时段 10 秒；场外基金与估值/K 线/财务不自动刷新），记 `ui-design-spec.md` §4.2/§4.6/§4.7/§9、`feature-catalog.md` 与 `CHANGELOG.md`。
> 2026-12-16 下午：集合竞价基准与自选快照交易时段 10 秒自动刷新（仅当前 Tab；09:25 后补刷一次，机会不刷新）已完成，记 `ui-design-spec.md` §4.9/§9、`feature-catalog.md` 与 `CHANGELOG.md`。
> 2026-12-16 晚（批次 1）：UI-01 状态文字 Token 收口（`warningText`）、UI-02 `AppButton` 48 点击区、UI-04 `AppTabBar` 统一规则、UI-05 `InfoBanner` 统一提示条已完成并移出（记 `ui-design-spec.md` §2.1/§2.2/§3/§6.1/§7/§8/§9 与 `CHANGELOG.md`）。
> 2026-12-16 晚（批次 2）：UI-03 字号 Token 收口（`AppTextStyles` 九级样式 + 尺寸常量，共享组件/卡片标题/基金与财务表格/近期 K 线迁移）已完成并移出（记 `ui-design-spec.md` §2.6/§3/§9 与 `CHANGELOG.md`）。
> 2026-12-16 晚（批次 2 追加）：UI-07 详情页行情 Tab 的「热榜排名 / 龙虎榜机构 / 异动解读」三个次要区块改为可折叠，详情页内默认收起，点标题行展开/收起并隐藏 trailing；记 `ui-design-spec.md` §3/§4.6/§9、`feature-catalog.md` 与 `CHANGELOG.md`。
> 2026-12-16 晚（批次 2 追加）：UI-08 全屏 K 线窄屏挤压修复完成并移出——左列固定 120 宽；视口宽或高 <360 时左列收顶部横条；周线概览仅日 K 且高度 ≥420 时显示、点选/拖动聚焦主图；记 `ui-design-spec.md` §4.11/§9、`feature-catalog.md` 与 `CHANGELOG.md`。
> 2026-12-16 晚（批次 2 追加）：UI-09 自选长列表搜索完成并移出——顶栏搜索入口按名称/代码跨分组过滤、过滤态禁拖拽且不改动折叠状态、无匹配空态；记 `ui-design-spec.md` §4.3/§9、`feature-catalog.md`、`README.md` 与 `CHANGELOG.md`。
> 2026-12-16 晚（批次 2 追加）：UI-10 搜索空结果推荐完成并移出——空查询与无结果展示最近搜索 + 内置热门标的（点击直接带后缀代码检索并记录）、筛选无结果可清空筛选；记 `ui-design-spec.md` §4.5/§9、`feature-catalog.md`、`README.md` 与 `CHANGELOG.md`。
> 2026-12-16 晚（批次 2 追加）：UI-11 批量对比图例拥挤修复完成并移出——标的胶囊与图表内图例 >6 条折叠前 6 条，可分别展开/收起；记 `ui-design-spec.md` §4.8/§9、`feature-catalog.md`、`README.md` 与 `CHANGELOG.md`。
> 2026-12-16 晚（批次 2 追加）：UI-12 资讯热门卡已读/收藏完成并移出——点开记录已读（标题淡化 + 「已读」标签）、右侧收藏图标切换、「只看收藏」胶囊过滤与空收藏提示，本地 `app_settings` 持久化（各最多 300 条）；记 `ui-design-spec.md` §4.4/§9、`feature-catalog.md` 与 `CHANGELOG.md`。
> 2026-12-16 晚（批次 2 追加）：UI-13 全站页面正文限宽完成并移出——所有页面 `Scaffold.body` 统一接入 `MaxContentWidth`（宽屏 720 居中，AppBar 满宽；例外：全屏 K 线、启动页与壳层）；记 `ui-design-spec.md` §2.8/§7/§9、`feature-catalog.md` 与 `CHANGELOG.md`。
> 2026-12-16 晚（批次 2 追加）：UI-16 图表无障碍（Semantics 整图摘要 + ExcludeSemantics）与 UI-19 暗色图表对比守护（`chartGrid` + `chart_contrast_test.dart`）完成并移出；记 `ui-design-spec.md` §2.1/§5/§9、`feature-catalog.md` 与 `CHANGELOG.md`。
> 2026-12-17 凌晨：图表 tooltip / 区间统计 widget 断言补全完成并移出（`klineTooltipText`、`compareTooltipData` 纯函数；K 线 tooltip、区间统计与对比图点按/tooltip 数据断言）；记 `ui-design-spec.md` §9、`testing-plan.md` 与 `CHANGELOG.md`。
> 2026-12-16 晚（批次 2 追加）：UI-14 列表项进入 40ms 错峰动效（`StaggeredEntry` 接入资讯热门/快讯、搜索结果、市场热门入口与更多入口）完成并移出；记 `ui-design-spec.md` §2.4/§3/§9、`feature-catalog.md` 与 `CHANGELOG.md`。
> 2026-12-16 晚（批次 2 追加）：UI-15 大字体（1.3×）全页回归完成并移出——市场/自选/资讯/设置/搜索/基金详情/批量对比/指数总览/涨跌停专题/新股/集合竞价 320–360 宽不溢出；`EmptyView` 空态改可滚动兜底，集合竞价基准日胶囊改换行、快照状态条自适应；记 `ui-design-spec.md` §8/§9、`feature-catalog.md` 与 `CHANGELOG.md`。
> 2026-12-17 凌晨：UI-18 分享替代完成并移出——个股/指数/基金/资讯详情顶栏「分享」弹层：复制摘要（行情/基金/资讯）与个股/指数/基金行情头截图保存到「下载」（`lib/shared/share/`，无系统分享面板 U-19）；记 `ui-design-spec.md` §3/§4.4/§4.6/§4.7/§9、`feature-catalog.md`、`README.md` 与 `CHANGELOG.md`。
> 2026-12-17 凌晨：UI-17 平板/桌面双栏与 Rail 导航完成并移出——宽屏 ≥840（`AppLayout.railBreakpoint`）主导航为左侧 `NavigationRail`（窄屏保持底部 `NavigationBar`）；自选 ≥1024 为左列表 360 + 右详情双栏（点击左侧切换，未选中显示引导，`detailBuilder` 可注入）；记 `ui-design-spec.md` §2.8/§4.3/§7/§9、`feature-catalog.md`、`routing-and-state-management.md`、`README.md` 与 `CHANGELOG.md`。
> 2026-12-17：反馈批次（趋势图单指横滑、thscode 文案、资讯已读、数据管理导入）完成并提交（`40648ae`…`0b96de0`），记 `feature-catalog.md`、`README.md` 与 `CHANGELOG.md`；无新增 UI 待办。

（当前无未完成的 UI 待办。）

## 6. 运维与一次性

| 事项 | 状态 | 说明 |
| --- | --- | --- |
| `.dsh/skills/` 参考文件 | ⏳ | 工作区有未提交的 skill 参考变更（外部工具产物），不属于应用代码 |

## 7. 维护约定

- 新增未完事项先登记本文件，再决定是否进 `unsupported-features.md`（上游受限才登记 U-x）。
- 完成一项时先记录到对应文档（见文首图例），再从本文件删除；删除条目在 `CHANGELOG.md` 注明。
