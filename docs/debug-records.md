# 开发调试与实测记录

> 本文件只做一次性调试/实测过程留档（Key 探针、错误码定位、临时方案验证等）。
> 结论要回流到权威文档：接口事实进 [`api-contract.md`](api-contract.md)、
> 上游限制进 [`unsupported-features.md`](unsupported-features.md)、客户端算数进 [`derived-data.md`](derived-data.md)。

## 2026-12-04 真实 Key 鉴权探针

| 项 | 内容 |
| --- | --- |
| 请求 | `GET https://fuyao.aicubes.cn/api/a-share/prices/snapshot?thscodes=600519.SH` |
| 结果 | `HTTP 200`，`code=2003`，`message="Invalid or revoked API key"`；把同一 Key 放进 `Authorization: Bearer` 时返回 `code=2003 "Missing X-api-key"` |
| 结论 | 服务端只认 `X-api-key` 头；首个 Key 被判定为无效/已吊销（已换新 Key，探针通过） |
| 契约核对（新 Key） | 快照 / 单标的日线 / 批量周·月线 / 估值 / 搜索 / 指数快照全部 `code=0`，返回字段与 `api-contract.md` 一致；指数历史仅 `1d`（见 U-1）、分时 `code=2004`（见 U-3） |
| 代码侧动作 | 业务码 `2003` 统一映射为 `AuthError`（此前会落成 `BusinessError`，UI 不给「检查 API Key」入口） |

## 2026-12-04 快照批量上限实测（原 U-8）

| 项 | 内容 |
| --- | --- |
| 请求 | `GET /api/a-share/prices/snapshot?thscodes=...`，分别传 20/30/50/100/300/500/600/650/700 个代码 |
| 结果 | 20–600 全 `code=0` 且条数与请求一致（600 时 URL 约 7.3KB）；650、700 返回 HTTP 400（Tomcat HTML 页，无业务码，URL 约 7.9KB/8.5KB） |
| 结论 | 快照真实上限由 URL 长度决定，不是文档写的 ≤10；`fund/market/snapshot` 超过 100 个返回 `1003` |
| 落点 | 客户端按 `AppConfig.snapshotBatchLimit=500`、`fundSnapshotBatchLimit=100` 自动分片；`api-contract.md` 已写明 |

## 2026-12-08 导出落点平台差异实测（原 U-19）

| 项 | 内容 |
| --- | --- |
| 现象 | Android 10+ 才能写公共「下载」（MediaStore）；<10 只落应用外部目录；macOS 沙盒默认无权写 `~/Downloads`；无系统分享面板 |
| 结论 | 平台差异属系统沙盒规则，不是接口限制；导出统一走保存器，位置随平台变化 |
| 落点 | Android `saveDownload`（29+ MediaStore、<29 应用外部目录）、桌面 Downloads、iOS 文件 App；macOS 已声明 `security.files.downloads.read-write`；重名自动编号（产品口径见 `feature-catalog.md` 与 README） |

## 2026-12-19 导出改为系统保存框（自定义目录）

| 项 | 内容 |
| --- | --- |
| 需求 | 导出数据支持自定义目录；截图保存跟随同一流程；Android / iOS / macOS / Windows 一次完成 |
| 方案 | `saveExportAs` 读取临时文件字节后调用 `file_picker.saveFile`：Android `ACTION_CREATE_DOCUMENT`（`ACTION_CREATE_DOCUMENT` 保存到用户所选文档位置，无需存储权限）、iOS 先写应用文档临时文件再弹系统导出界面、Windows/macOS/Linux 原生另存为；取消保存框抛 `ExportCanceledException` 并静默返回 |
| 变更 | 移除 `MainActivity` 自定义 `saveDownload` 通道与 `path_provider` 下载目录搬运；删除 macOS 两个 entitlements 中的 `com.apple.security.files.downloads.read-write`，并声明 `com.apple.security.files.user-selected.read-write`（file_picker 保存所需）；分享弹层截图保存复用 `saveExportAs` |
| 验证 | `test/features/settings/export_saver_test.dart` 5 例（参数/字节/扩展名过滤、取消、无扩展名 any、Android 文档路径展示、CSV BOM 与复用保存框）+ `test/shared/share/share_sheet_test.dart` 3 例；`flutter analyze` 0 issue；真机系统保存框仍需 Android/iOS 手工验收 |

## 2026-12-14 一次性补丁脚本清理

- 现象：多轮批量改写（路由迁移、改名、文档合并、字段补齐）都用了自定义 python 补丁脚本，散落仓库容易和长期工具混淆。
- 处理：补丁脚本一律放 `tmp/`（已 gitignore），执行完即删；`tool/` 只保留长期可复用的检查工具（如 `api_contract_check.dart`）。每次提交后 `git status` 确认没有脚本残留。
- 结论：批处理本身不是交付物；需要复现时按提交差异或 `debug-records` 的记录重写脚本，不保留一次性文件。

## 2026-12-14 资讯正文覆盖范围复核

| 链接类型 | 处理 | 证据 |
| --- | --- | --- |
| 新版密文快讯 | `article/detail` 站内解析 | `encoded_url` 末段 20 位密文，WEB/PC/WEB_ENCRYPTED 回退可返回 HTML 正文 |
| 旧版文章（数字 id） | WebView 内嵌 / 浏览器打开 | `article/detail` 对旧版 id 返回 `1002`；详情页提示原始 `code/message` 并提供「在浏览器打开」 |
| 热门深度专题 | WebView 内嵌 / 浏览器打开 | 专题页无密文 id，上游不提供正文接口 |
| 个股分时新闻 | 同旧版 | 链接为旧版数字 id |

结论：正文能力已闭环（能解析的走站内，不能的走 WebView/浏览器），不再按能力缺口登记。

## 2026-12-15 资讯页交互修复

| 现象 | 根因 | 处理 |
| --- | --- | --- |
| 翻页失败后底部一直转圈，`pumpAndSettle` 超时 | 失败分支 `copyWith(loadMoreError: error)` 未把 `loadingMore` 复位，守卫又阻止重试 | 失败态同时 `loadingMore: false`；补 provider 与页面 widget 测试 |
| `TickerMode.of` 在 Flutter 3.47 被标记废弃（analyze info） | API 迁移 | 改用 `TickerMode.valuesOf(context).enabled` |
