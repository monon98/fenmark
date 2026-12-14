# 文档索引

本目录是 Fenmark（A 股行情 · K 线 · 自选 · 基金）的设计与实现文档。
2026-12-13 做过一次合并：同一主题只保留一份，过时草稿删除，未完成事项集中到 [`todo.md`](todo.md)。

## 目录树

```
docs/
├── README.md                        本索引：目录树 + 阅读顺序
├── api-contract.md                  同花顺接口契约：端点、参数、字段、实测边界、错误码（附录 A 为全量端点表）
├── api-inventory.md                 股票/指数/基金 API 梳理（按资产类别归类 + 客户端接入状态）
├── feature-catalog.md               功能可实现性分析（API 能力 → 可做的功能、P0/P1/P2、受限清单）
├── unsupported-features.md          不支持/受限能力登记（U-x：现象、证据、绕过）；未完成项见 todo.md
├── todo.md                          待办与未完成事项（功能/上游受限/平台发布/质量/UI 优化）统一登记
├── architecture.md                  架构规格 + Mermaid 架构图（分层、数据域与资产类型、依赖、数据流、导航、构建流程）
├── product-architecture-spec.md     产品范围、信息架构、页面清单、里程碑与风险
├── routing-and-state-management.md  路由表、守卫与 Riverpod 状态管理约定
├── data-model-and-storage.md        数据模型、SQLite 表结构、缓存 TTL 与迁移策略
├── ui-design-spec.md                UI 规格（2026-12-14 现状对齐版）：设计 Token、组件清单、页面结构与状态、图表、响应式与无障碍
├── brand.md                         品牌设计（Fenmark：命名、标志、色板、文案与落地清单）
├── settings-page-api-token.md       设置页与 API Key 流程（校验、脱敏、存储、引导）
├── security-privacy.md              安全与隐私：Key 存储、脱敏、日志红线、合规
├── observability.md                 可观测性：日志分级、错误采集边界、性能监控指标
├── testing-plan.md                  测试计划：分层、用例分布、CI 门禁与当前基线
├── derived-data.md                  派生数据与手工计算登记（算法、来源、风险、维护约定）
├── compat-and-legacy-inventory.md   兼容性代码 / 一次性方案登记（后续统一清理批次）
├── development-plan.md              开发计划与 2026-12 落地记录（历史波次仅作参考）
├── project-init-run-build.md        环境初始化、运行与日常构建命令
├── release.md                       正式版构建（签名、R8、AAB/分 ABI APK）与发布检查清单
├── push-probe.md                    实时数据探针方案与实测记录
├── debug-records.md                 开发调试与实测记录（Key 探针、错误码定位等过程留档）
├── llms.txt                         同花顺官方 API 文档（精简版，随接口更新；外部副本不手改）
└── llms-full.txt                    同花顺官方 API 文档（完整版，随接口更新；外部副本不手改）
```

## 阅读顺序

1. 新同学：[`product-architecture-spec.md`](product-architecture-spec.md) → [`architecture.md`](architecture.md) → [`ui-design-spec.md`](ui-design-spec.md) → [`brand.md`](brand.md)。
2. 改接口：[`api-contract.md`](api-contract.md)（先看「已知限制」）→ [`unsupported-features.md`](unsupported-features.md)。
3. 排期/收尾：[`development-plan.md`](development-plan.md) 的落地记录 → [`todo.md`](todo.md)。
4. 发布：[`release.md`](release.md)（构建 → 清单 → 回滚）。

## Agent 入口

AI agent 请先读根目录 [`AGENTS.md`](../AGENTS.md)：目录速查、命令、编码/取数约定、文档更新清单与已知限制。
维护约定保持不变：接口结论进 `api-contract.md`、上游受限进 `unsupported-features.md`（U-x）、客户端算数进 `derived-data.md`、一次性调试过程进 `debug-records.md`、
未完成/待办进 `todo.md`；功能状态变化同步根 `README.md` 状态表与 `CHANGELOG.md`。

## 维护约定

- 同一主题只保留一份；合并时在文件头写「由 X 与 Y 合并（日期）」，并清理旧链接。
- 流程类内容优先用 Mermaid 流程图（` ```mermaid ` 代码块），与正文结论同处一节。
- 新增/改名文档时同步本文件目录树；`llms*.txt` 为外部文档副本，不手改。
