# Fenmark

[![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.13-0175C2?logo=dart)](https://dart.dev)
[![Tests](https://img.shields.io/badge/tests-717%20passed-brightgreen)](test/)
[![Coverage](https://img.shields.io/badge/coverage-77.6%25-yellowgreen)](coverage/lcov.info)
[![License](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

Fenmark 是一个跨端金融数据终端（Android 优先，同时支持 Windows / macOS / iOS / Web），
基于 Flutter 构建，数据源为同花顺 `hithink-finance` REST API。
覆盖 A 股、指数、ETF / LOF、场外基金等标的的行情、K 线、自选、资讯、市场特色数据与基金分析。

> 数据仅供参考，不构成投资建议。

## 为什么选择 Fenmark

- **无广告，纯净体验**：没有开屏、横幅或信息流广告，也不需要注册账号。
- **轻量精简**：不引入广告、统计与推送 SDK；当前 Android 分 ABI release 安装包约 18–22 MB。
- **隐私友好**：API Key 加密保存在本机；自选、缓存、阅读记录等数据均保存在本地。
- **专业数据**：行情、K 线、基金研究、专业资讯与市场特色数据集中在一个应用中。
- **跨端运行**：同一套 Flutter 代码支持 Android、Windows、macOS、iOS 与 Web。
- **开源透明**：MIT 协议，代码与设计文档公开。

## 主要功能

- **行情与搜索**：A 股、指数、ETF / LOF、场外基金、期货、期权统一检索；行情快照、涨跌、成交与交易时段自动刷新。
- **K 线与对比**：日 / 周 / 月 K 线，前 / 后复权，缩放拖动、区间统计与横屏全屏；全屏支持主图 MA / EMA / BOLL 与最多两个副图指标（成交量、MACD、KDJ、RSI、WR、ATR、OBV、DMI、CCI、BIAS、ROC、TRIX、PSY），左侧配置栏紧凑竖排，主图选中时只保留一行同名入口，MA 全部已配置周期统一绘制、长按编辑整套周期，管理面板展示指标释义与参数摘要，参数弹窗紧凑避让键盘，横屏弹出键盘时输入框与保存按钮保持可达；逐项参数与布局持久化，矮屏副图保留可读高度，编辑参数时底层图表不被键盘压缩；个股与宽基指数趋势对比、批量对比、除权除息标记。
- **自选管理**：分组、排序、置顶、拖拽、侧滑删除撤销、CSV 导入导出（导出时弹系统保存框选择目录与文件名）、SQLite 整库备份恢复与宽屏双栏。
- **市场特色数据**：涨跌停专题、龙虎榜、热榜、异动监控与解读、集合竞价、新股与募资、期货仓单、指数总览、基金回测。
- **基金研究**：净值与行情、持仓与资产配置、持有人结构、五维诊断、历史业绩、基金经理 / 公司、财务指标与三表、基金资讯。
- **资讯阅读**：快讯六栏目、热门深度专题、个股公告；正文内嵌阅读、已读标记、收藏与「只看收藏」。
- **体验与设置**：个股、指数与场内基金详情支持复制含开高低收与量额的行情摘要，并可保存当前页签的整页长截图（超出视口的正文也完整纳入，长图经系统保存框选择位置）；分享弹层与筛选胶囊保持统一对齐和高对比度，简体中文 / English、浅色 / 深色 / 六档主题色、绿涨红跌、仅 Wi-Fi 刷新、网络节流、缓存清理、本地全量 thscode 索引与 Android 应用内更新。

## 界面预览

以下截图由 Widget 截图工具 `tool/screenshots/app_screenshot_test.dart` 生成（390×844 @3x），覆盖市场、自选、快讯、热榜、搜索、个股详情、基金详情与设置页。工具分两步：阶段 1 用 `tool/screenshots/capture_screenshot_data_test.dart` 从本机 `tmp/hithink_key.txt` 抓取真实接口响应到已忽略的 `tmp/screenshots/snapshot.json`；阶段 2 回放该快照离线生成截图，不访问网络、不需要 Key。行情、K 线、基金档案/收益/净值、搜索、快讯与热榜均来自真实接口快照，自选分组名与异动解读为演示文案；`tool/screenshots/export_to_docs.ps1` 同步到 [`docs/screenshots`](docs/screenshots)。

| 页面 | 深色主题 | 浅色主题 |
| --- | --- | --- |
| 市场 | <img src="docs/screenshots/market-zh-dark.png" width="220" alt="市场页（深色主题）"> | <img src="docs/screenshots/market-zh-light.png" width="220" alt="市场页（浅色主题）"> |
| 自选 | <img src="docs/screenshots/watchlist-zh-dark.png" width="220" alt="自选页（深色主题）"> | <img src="docs/screenshots/watchlist-zh-light.png" width="220" alt="自选页（浅色主题）"> |
| 快讯 | <img src="docs/screenshots/news-flash-zh-dark.png" width="220" alt="快讯页（深色主题）"> | <img src="docs/screenshots/news-flash-zh-light.png" width="220" alt="快讯页（浅色主题）"> |
| 热榜 | <img src="docs/screenshots/news-hot-zh-dark.png" width="220" alt="热榜页（深色主题）"> | <img src="docs/screenshots/news-hot-zh-light.png" width="220" alt="热榜页（浅色主题）"> |
| 搜索 | <img src="docs/screenshots/search-zh-dark.png" width="220" alt="搜索页（深色主题）"> | <img src="docs/screenshots/search-zh-light.png" width="220" alt="搜索页（浅色主题）"> |
| 个股详情 | <img src="docs/screenshots/stock-detail-zh-dark.png" width="220" alt="个股详情（深色主题）"> | <img src="docs/screenshots/stock-detail-zh-light.png" width="220" alt="个股详情（浅色主题）"> |
| 基金详情 | <img src="docs/screenshots/fund-detail-zh-dark.png" width="220" alt="基金详情（深色主题）"> | <img src="docs/screenshots/fund-detail-zh-light.png" width="220" alt="基金详情（浅色主题）"> |
| 设置 | <img src="docs/screenshots/settings-zh-dark.png" width="220" alt="设置页（深色主题）"> | <img src="docs/screenshots/settings-zh-light.png" width="220" alt="设置页（浅色主题）"> |

## 快速开始

环境要求：Flutter 3.47 / Dart 3.13。

```bash
flutter pub get
flutter run -d <android-device-id>   # 也可用 windows / chrome
```

首次启动会进入引导页，粘贴在同花顺金融数据平台申请的 API Key。Key 通过 `flutter_secure_storage`
保存在本机，并以 `X-api-key` 请求头发送给数据源。

## 质量与构建

```bash
flutter analyze
dart format --set-exit-if-changed lib test
flutter test
```

- 717 例单测 / Widget 测试，行覆盖率 77.6%（17050/21970 行，不含生成代码；含生成 72.4%，18513/25557；CI 门槛 60%），`flutter analyze` 0 issue。
- 本地正式构建：`scripts/release_build.ps1`（AAB / 分 ABI APK / mapping / SHA256）。
- 自动发布：推送 `vX.Y.Z` 标签触发 GitHub Actions，校验后构建并创建 GitHub Release（含应用内更新清单 `latest.json`）。

## 文档

- [文档索引与项目现状](docs/README.md) · [功能目录](docs/feature-catalog.md) · [架构与分层](docs/architecture.md)
- [测试计划](docs/testing-plan.md) · [构建与发布](docs/release.md) · [已知限制](docs/unsupported-features.md)

## 已知限制

- 分时图暂不可用；指数仅支持日 K 且无复权；龙虎榜仅最近交易日；部分资讯原文通过 WebView 打开。
- 数据来自同花顺金融数据接口，仅用于学习与个人研究；不保证数据的实时性、完整性或准确性。
- API Key 属个人凭据，请勿提交到仓库或分享给他人。

## 许可证

[MIT License](LICENSE) © 2026 monon98
