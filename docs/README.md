# 文档索引

本目录是 fin_pulse（A 股行情 · K 线 · 自选 MVP）的设计与实现文档。新增文档请同时补进下面的目录树，保持「一份索引能找全」。

## 目录树

```
docs/
├── README.md                        本索引：目录树 + 每份文档的一句话说明
├── api-contract.md                  同花顺接口契约：端点、参数、字段、实测边界与已知限制
├── api-inventory.md                 股票/指数/基金 API 梳理（按资产类别归类 + 接入状态）
├── feature-catalog.md               功能可实现性分析（API 能力 → 可做的功能、P0/P1/P2、受限清单）
├── _endpoint_inventory.md           端点清单（抓包/文档汇总，供契约核对）
├── architecture-spec.md             架构规范：分层、目录、依赖方向、错误模型
├── architecture-diagrams.md         架构图与关键链路时序（Mermaid/文本）
├── data-model-and-storage.md        数据模型、SQLite 表结构、缓存与迁移策略
├── development-plan.md              开发计划：里程碑 M0–M3、并行波次与分工
├── financial-app-design.md          产品设计：范围、信息架构、关键交互
├── product-architecture-spec.md     产品架构规格（页面/模块职责）
├── routing-and-state-management.md  路由表与 Riverpod 状态管理约定
├── ui-design-spec.md                UI 规格：设计 Token、组件、布局语义、交互约定
├── i18n.md                          国际化策略与文案约定
├── settings-page-api-token.md       设置页与 API Key 流程（校验、脱敏、存储）
├── security-privacy.md              安全与隐私：Key 存储、脱敏、日志红线
├── observability.md                 可观测性：日志分级、错误采集边界
├── performance-monitoring.md        性能监控与指标口径
├── testing-plan.md                  测试计划：分层、用例分布、质量门
├── release-checklist.md             发布清单（构建、签名、验收、回滚）
├── release-build.md                 正式版构建方案（签名、R8、AAB/APK 打包脚本）
├── project-init-run-build.md        环境初始化、运行与构建命令
├── push-probe.md                    推送/轮询探针方案与实测记录
├── update-check-feature.md          更新检查功能设计
├── unsupported-features.md          不支持/受限能力登记（U-x：现象、证据、绕过）
├── derived-data.md                  派生数据与手工计算登记（算法、来源、风险、维护约定）
├── compat-and-legacy-inventory.md   兼容性代码 / 一次性方案登记（后续统一清理批次）
├── llms.txt                         同花顺官方 API 文档（精简版，随接口更新）
└── llms-full.txt                    同花顺官方 API 文档（完整版，随接口更新）
```

## 阅读顺序

1. 新同学：`financial-app-design.md` → `architecture-spec.md` → `ui-design-spec.md`。
2. 改接口：`api-contract.md`（先看「已知限制」）→ `unsupported-features.md`。
3. 排期：`development-plan.md`；发布：`release-checklist.md`。

## Agent 入口

AI agent 请先读根目录 [`AGENTS.md`](../AGENTS.md)：目录速查、命令、编码/取数约定、文档更新清单与已知限制。
本目录的约定保持不变：接口结论进 `api-contract.md`、受限能力进 `unsupported-features.md`、客户端算数进 `derived-data.md`，
新功能同步 `README.md` 状态表与 `CHANGELOG.md`。

## 维护约定

- 接口实测结论写进 `api-contract.md`，无法支持的写进 `unsupported-features.md`（带证据与绕过方案）。
- 客户端推算/补算的数据必须登记到 `derived-data.md`；新增前先确认方案，能用接口字段就不用本地计算。
- 新增/改名文档时同步更新本文件的目录树；`llms*.txt` 为外部文档副本，不手改。
