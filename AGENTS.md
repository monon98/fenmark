# AGENTS.md — 给 AI Agent 的仓库导航与约定

> 面向在本仓库改代码 / 写文档的 AI Agent，也适合人类快速上手。
> 文档索引见 [`docs/README.md`](docs/README.md)；本文件与文档同等维护。

## 1. 项目是什么

Fenmark：跨端金融数据终端（Android 优先，同时支持 Windows / macOS / iOS / Web），
数据源为同花顺 `hithink-finance` REST API。技术栈：Flutter 3.47 / Dart 3.13 /
Riverpod 2.x / go_router / fl_chart / sqflite。数据仅供参考，不构成投资建议。

## 2. 目录速查

| 路径 | 内容 |
| --- | --- |
| `lib/app/` | `router.dart`（全部路由）、`app_shell.dart`（底部四 Tab） |
| `lib/core/` | `models/`、`network/`、`data/`、`calendar/`、`config/`、`di/`、`security/`、`utils/` |
| `lib/l10n/` | `app_zh.arb` / `app_en.arb` 文案、`app_language.dart`、生成的 `generated/`（勿手改） |
| `lib/features/<模块>/` | `application/`（providers）、`data/`、`presentation/`（页面 / 组件） |
| `test/` | 单测与 widget 测试（镜像 `lib/` 结构） |
| `integration_test/` | 真机集成测试（系统保存框导出、启动冒烟等） |
| `docs/` | 全部设计与契约文档，入口 `docs/README.md` |
| `tool/` | 一次性脚本（如 `tool/api_contract_check.dart`） |
| `scripts/` | 构建 / 发布脚本（正式版 keystore、AAB/APK 打包） |
| `tmp/` | 本机临时文件（API Key、日志），已 gitignore，禁止提交 |

核心模块：`market`（市场页与全部特色数据）、`stock_detail`、`fund`、`watchlist`、`news`、`search`、`settings`。

## 3. 命令

```bash
flutter pub get
flutter analyze                      # 必须 0 issue
dart format --set-exit-if-changed lib test
flutter test                         # 必须全绿（当前 717 例）
flutter test --coverage              # 行覆盖率基线 77.6%（17050/21970，不含生成的 lib/l10n/generated）
flutter run -d windows|chrome|<android-device>
```

本机 Windows 环境注意：

- 若 `dart` / `flutter` 垫片报错，直接用 SDK 跑：
  `D:/Software/flutter/bin/cache/dart-sdk/bin/dart.exe D:/Software/flutter/bin/cache/flutter_tools.snapshot <cmd> ...`
- `dart format` 会把文件写回；提交前必须跑。
- 仓库部分文件是 CRLF（如 `special_market.dart`、`router.dart`、`docs/api-contract.md`）。
  用脚本改文件时按字节读入并保留原换行，避免整文件 diff；`dart format` 会保留各文件原换行。
- 真机导出测试：`integration_test/export_saver_test.dart`，需要先 `flutter build apk --debug` 再 `flutter test integration_test/...`。

## 4. 代码约定

- 中文注释 / 文案；颜色、间距、圆角一律用 `AppPalette` / `AppSpacing` / `AppRadius` 等 Token，禁止魔法值。
- 界面文案统一走 `lib/l10n` 的 ARB：`L10n.current`（无 context 的模型/工具，默认 zh）或 `AppLocalizations.of(context)`；
  新增/修改文案必须同时更新 `app_zh.arb` 与 `app_en.arb` 后运行 `flutter gen-l10n`（生成目录勿手改）。
  默认跟随系统，系统语言为 en 用英文、其余回退 zh；上游数据（名称、公告原文、CSV 表头等）保持原文。
  应用语言持久化在 `app_settings.app_language`（`system` / `zh` / `en`）。
- 网络只能经 `HithinkFinanceClient`（`lib/core/network/hithink_client.dart`），端点常量集中在 `ApiEndpoints`；
  统一信封解析（`_getObject` / `_getList`），`code != 0` 抛 `ApiException`。
- 页面状态用 Riverpod provider（多数 `autoDispose`）；下拉刷新用 `ref.invalidate`。
- **取数日期统一规则**：`MarketClock.tradeDate()` —— 09:00 前取上一交易日、09:00 后取当天，
  非交易日取最近交易日。涨跌停池 / 涨停统计等「用户可选日期」共用 `specialTradeDateProvider`（`null` = 自动）。
  龙虎榜另有 `MarketClock.dragonTigerDate()`（盘前回退最近交易日）。
- 新增接口的顺序：`ApiEndpoints` 常量 → client 方法 → 模型（`lib/core/models/`）→ provider → UI，
  并同步 `docs/api-contract.md`（端点 / 参数 / 字段 / 限制）与 `docs/api-inventory.md`（接入状态）。
- 客户端补算 / 派生数据（昨收、成交量方向、代表价等）必须登记 `docs/derived-data.md`；
  能用接口字段就不要本地计算。
- 不支持的接口 / 能力登记到 `docs/unsupported-features.md`（U-x，含证据与绕过），不要静默失败。
- Key 安全：禁止硬编码 API Key；本机可放 `tmp/hithink_key.txt`（已忽略），请求头 `X-api-key`。

## 5. 文档更新清单（改完代码必须同步）

| 改动 | 需更新 |
| --- | --- |
| 新功能 / 新页面 / 新路由 | `README.md` 状态表、`docs/feature-catalog.md`、`CHANGELOG.md` |
| 新接口 / 参数 / 限制 | `docs/api-contract.md`、`docs/api-inventory.md` |
| 上游不可用 / 受限 | `docs/unsupported-features.md`（U-x） |
| 客户端计算 | `docs/derived-data.md` |
| 测试基线 | `README.md` 单测行、`docs/testing-plan.md` §16 |
| 路由 / 状态约定 | `docs/routing-and-state-management.md` |
| 文档增删 | `docs/README.md` 目录树 |

## 6. 已知限制（摘要）

- 指数只有日 K、无复权（U-1/U-2）；分时图不可用（U-3）；公告列表按个股维度开放（`news/notice/list`）；资讯正文：新版密文站内解析，旧版/专题用 WebView 或浏览器打开。
- 异动解读历史区间上游 `5003` 不稳定（U-13），客户端按单日 / ≤30 天查询。
- 龙虎榜只有最近交易日（盘后发布，盘前回退最近交易日，U-15）；热榜排名走势官方上限一年；
  集合竞价盘前无数据，`data_status=final/live/ready/''` 才算就绪（U-18）。
- 游资榜机构字段多为 null，常见仅 `org_net_value`（U-17），展示前判空。
- 异动监控接口忽略日期参数，页面只做「监控中 / 历史」两态（U-14）。
- 场外基金（`.OF`）无行情快照/历史日线：基金行情端点 `3004`、A 股端点 `1002`，详情页以净值兜底、不请求场内价格（U-21）。
- 导出与截图保存：每次弹系统保存框（`file_picker.saveFile`）由用户选择目录与文件名（Android
  `ACTION_CREATE_DOCUMENT`、iOS 系统导出、Windows/macOS/Linux 原生另存为）；取消视为静默取消；
  Web 不支持导出；不再固定写 MediaStore / Downloads / 文件 App；macOS 沙盒声明
  `com.apple.security.files.user-selected.read-write`（file_picker 保存所需），无需 Downloads entitlement；暂无系统分享面板。
- 国际化目前仅简体中文 / English 两套界面文案；行情、公司/基金名称、公告原文、CSV 表头等上游或交换数据保持原文。
- 应用内更新目前只支持 Android：清单固定读 GitHub Release 的 `latest.json`（`vX.Y.Z` 自动发布生成，需 CHANGELOG 含对应版本章节）；启动后 3 秒检查，默认开启、24 小时冷却、失败静默；真正的 APK 下载/未知来源权限/同签名覆盖安装需真机验收。

## 7. 提交约定

- 提交信息：`feat|fix|chore|docs(<模块>): 中文摘要`。
- 一个提交只做一件事；提交前跑 `dart format` + `flutter analyze` + 全量 `flutter test`。
- 提交后确认 `git status` 干净；不要提交 `build/`、`coverage/`、`tmp/`。
