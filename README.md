# Fenmark

[![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.13-0175C2?logo=dart)](https://dart.dev)
[![Tests](https://img.shields.io/badge/tests-625%20passed-brightgreen)](test/)
[![Coverage](https://img.shields.io/badge/coverage-75.9%25-yellowgreen)](coverage/lcov.info)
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
- **K 线与对比**：日 / 周 / 月 K 线，前 / 后复权，MA、MACD、缩放拖动、区间统计与横屏全屏；个股与宽基指数趋势对比、批量对比、除权除息标记。
- **自选管理**：分组、排序、置顶、拖拽、侧滑删除撤销、CSV 导入导出、SQLite 整库备份恢复与宽屏双栏。
- **市场特色数据**：涨跌停专题、龙虎榜、热榜、异动监控与解读、集合竞价、新股与募资、期货仓单、指数总览、基金回测。
- **基金研究**：净值与行情、持仓与资产配置、持有人结构、五维诊断、历史业绩、基金经理 / 公司、财务指标与三表、基金资讯。
- **资讯阅读**：快讯六栏目、热门深度专题、个股公告；正文内嵌阅读、已读标记、收藏与「只看收藏」。
- **体验与设置**：简体中文 / English、浅色 / 深色 / 六档主题色、绿涨红跌、仅 Wi-Fi 刷新、网络节流、缓存清理与本地全量 thscode 索引。

## 界面预览

以下为 Widget 截图测试生成的界面示例（测试假数据，390×844 @3x）；当前先展示市场页，后续再补充其他页面。

| 深色主题 | 浅色主题 |
| --- | --- |
| <img src="docs/screenshots/market-zh-dark.png" width="320" alt="市场页（深色主题）"> | <img src="docs/screenshots/market-zh-light.png" width="320" alt="市场页（浅色主题）"> |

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

- 625 例单测 / Widget 测试，行覆盖率 75.9%（不含生成代码；CI 门槛 60%），`flutter analyze` 0 issue。
- 本地正式构建：`scripts/release_build.ps1`（AAB / 分 ABI APK / mapping / SHA256）。
- 自动发布：推送 `vX.Y.Z` 标签触发 GitHub Actions，校验后构建并创建 GitHub Release。

## 文档

- [文档索引与项目现状](docs/README.md) · [功能目录](docs/feature-catalog.md) · [架构与分层](docs/architecture.md)
- [测试计划](docs/testing-plan.md) · [构建与发布](docs/release.md) · [已知限制](docs/unsupported-features.md)

## 已知限制

- 分时图暂不可用；指数仅支持日 K 且无复权；龙虎榜仅最近交易日；部分资讯原文通过 WebView 打开。
- 数据来自同花顺金融数据接口，仅用于学习与个人研究；不保证数据的实时性、完整性或准确性。
- API Key 属个人凭据，请勿提交到仓库或分享给他人。

## 许可证

[MIT License](LICENSE) © 2026 monon98
