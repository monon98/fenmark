# Fenmark 品牌设计

> 状态：已落地（2026-12-14）。显示名、图标、启动页、关于页与导出前缀已切换；包名 / bundle id / 数据库名 / 导出通道 / keystore alias 已全部切换，旧安装与旧数据不再兼容（全新应用身份）。
> 本文定义品牌规范与落地状态。显示名、包名、Android 图标与导出前缀已落地（2026-12-19 核验）；上架前的名称占用与商标检索仍是待办。

## 1. 定位

Fenmark 是一个**全市场数据终端**：A 股 / 指数 / 基金 / 资讯 / 特色数据 / 自选 / 批量对比 / 导出。
它不押注单一图表形态（K 线、tick），卖点是「把分散的市场数据整理成可读的刻度」。

- 品类：Market Data Terminal
- 一句话：**Every market, one mark.**
- 中文：**市场的刻度，数据的分寸。**
- 语气：冷静、精确、不喊单；像一本随时可查的交易台账，而不是荐股工具。

## 2. 名字

| 项 | 值 |
| --- | --- |
| 主品牌 | Fenmark |
| 词源 | Fen（金融 / 分，细分）+ Mark（刻度 / 印记） |
| 读音 | /ˈfɛn.mɑːrk/，中文口语「芬马克」 |
| 显示写法 | 标题、启动页、商店一律首字母大写 `Fenmark`，正文不拆词 |
| 副标 | Market Data Terminal |
| 不承诺 | 不暗示 tick、不暗示荐股、不暗示官方授权 |

## 3. 标志

### 3.1 概念：刻度上的标记点

三根递进的刻度柱 = 不同市场 / 不同时间粒度；顶部一粒金色标记点 = 你关心的那个数据。
柱子只表示「刻度」，不画成 K 线，避免再次把品牌锁进图表工具。

### 3.2 构成

- 图形（mark）：3 根圆角竖条，高度 16 / 26 / 36（比例 1 : 1.6 : 2.25），间距 8。
- 标记点：金色圆点，落在第三根柱顶端右侧 1/8 处。
- 单体（monogram）：`Fm` 由两条刻度与一个金点组成，用于头像 / 通知图标。
- 字标（wordmark）：`Fenmark`，Space Grotesk Medium 转曲，字距 -1%。

### 3.3 安全区与最小尺寸

- 安全区：标志高度的 1/2。
- 最小尺寸：mark 16 px；字标 88 px 宽；App 图标 48 px 下只保留 mark。

### 3.4 资产

- `docs/brand/fenmark-mark.svg`：主 mark（透明底，墨色柱 + 金点）。
- `docs/brand/fenmark-icon.svg`：App 图标母版（512，墨蓝底、纸白柱、金点，圆角 112）。

## 4. 色彩

品牌以「墨 + 纸 + 金」为骨架，与 A 股红涨绿跌的语义色解耦，避免品牌色被误读为行情。

| Token | 值 | 用途 |
| --- | --- | --- |
| Ink 墨 | `#0F172A` | 主背景（深色）、字标、图标底 |
| Paper 纸 | `#F7F5F0` | 浅色背景、深色模式文字 |
| Mark Gold 刻度金 | `#C9A227` | 标记点、强调线、选中态点缀（少量） |
| Graphite 石墨 | `#334155` | 次级文字、分隔 |
| Info 金融蓝 | `#1F5EFF` | 沿用现有品牌蓝，链接 / 可点按 |
| Up 涨 | `#D93A3A` | 仅语义涨色 |
| Down 跌 | `#1E9E6A` | 仅语义跌色 |
| Warn 琥珀 | `#B45309` | 警示 |

规则：金色只做「点/线/小面积」强调，不做大块背景；红绿只表达涨跌，不做品牌色。

## 5. 字体

- 中文：Noto Sans SC（正文）/ Source Han Sans SC（标题可选）
- 数字：Roboto Mono / JetBrains Mono，表格、价格、收益率全部等宽数字
- 英文标题：Space Grotesk（字标与章节标题）；正文英文 Inter
- 代码/代码型数据：JetBrains Mono

## 6. 动效与声音

- 启动：三根柱自下而上 200 ms 依次升起，金点在第 3 根柱顶端落下（80 ms 缓出）。
- 切换市场 / 加载：柱条做 1 次「对齐刻度」微动，不做弹跳。
- 无音效；通知只用系统声音。

## 7. 文案

- 商店短描述（80 字符内）：`Fenmark — every market on one calibrated mark. A-share, funds, news, data.`
- 商店长描述开头：`Fenmark 把 A 股、指数、场内/场外基金、资讯与特色数据放进同一套刻度里……`
- 关于页一句话：`Fenmark 是独立的数据终端，数据来自公开接口，非任何交易所或数据商的官方产品。`
- 导出文件：`fenmark_watchlist_20261214.csv`、`fenmark_export_probe.txt`
- 分享页脚：`via Fenmark`
- 禁止出现：同花顺 / 官方 / 授权 / 荐股 / 稳赚

## 8. 落地清单（已落地 / 待办）

1. 已落地显示名：`android:label="Fenmark"`、iOS `CFBundleDisplayName=Fenmark`、Windows 窗口标题、macOS `PRODUCT_NAME=Fenmark`。
2. 已落地代码内文案：README 标题与简介、`docs/` 品牌、关于页、启动页 wordmark、导出文件名前缀（`fenmark_watchlist_`）。
3. 图标：Android `mipmap-*/ic_launcher.png` 已为 Ink/Gold 品牌图标（2026-12-19 抽查）；其他平台图标资源随各自工程目录维护。
4. 已切换：包名 fenmark、applicationId / bundle id com.monon98.fenmark.fenmark、数据库名 fenmark.db、导出通道与 keystore alias 均为 fenmark；旧版安装、旧本地库与旧签名不再兼容，属于全新应用身份。
5. 测试：品牌名全量替换已通过 `flutter analyze` + 672 例全测；关于页断言已覆盖品牌名。
6. 待办（上架前）：App Store / Play 同名检索、CNIPA 第 9/42 类、`fenmark.com/.app` whois；§4 配色的对比度由 `test/shared/palette_contrast_test.dart` 自动校验（正文 7:1 / 次级 4.5:1 / 强调 3:1）。

## 9. 风险

- Fenmark 尚未做正式占用筛查，需按 §8.6 先查再投设计资源。
- Ink + Gold 偏「高端金融」，若后续要更轻量，可保留 mark 只换主色为 Info 蓝。
