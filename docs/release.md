# 正式版构建与发布

> 本文由 `release-build.md` 与 `release-checklist.md` 合并（2026-12-13）。环境准备与日常运行见 `project-init-run-build.md`。

> 适用：Android 优先（Play AAB + 国内分 ABI APK）。iOS / 桌面走 `flutter build <platform> --release`，签名沿用各自平台配置。
> 校验基线：`dart format --set-exit-if-changed lib test` + `flutter analyze` + `flutter test`（当前 668 例）。

## 1. 组成

| 环节 | 位置 | 说明 |
| --- | --- | --- |
| 正式签名 | `android/key.properties` + keystore | 由 `scripts/gen_keystore.ps1` 生成；缺失时回退 debug 签名，仅供本地验证 |
| Gradle 配置 | `android/app/build.gradle.kts` | 读 `key.properties`；`isMinifyEnabled` / `isShrinkResources` 开启 |
| R8 规则 | `android/app/proguard-rules.pro` | Flutter 引擎与插件入口；接入反射型 SDK 时在此追加 |
| 构建脚本 | `scripts/release_build.ps1` | AAB / 分 ABI APK + mapping + symbols + SHA256，产物收集到 `dist/` |
| 自动发布 | `.github/workflows/release.yml` | 推送 `vX.Y.Z` 标签后校验、正式签名构建、生成更新清单并创建 GitHub Release |
| 更新清单 | `tool/gen_update_manifest.dart` → `latest.json` | 从 CHANGELOG 对应版本章节生成应用内更新说明，并收集三个 ABI APK 的 URL / 大小 / SHA-256 |
| 发布清单 | 本文 §7 | 每次发版逐项勾选 |

## 2. 一次性准备（首次）

```powershell
# 生成上传 keystore 并写 android/key.properties（交互输入密码）
powershell -ExecutionPolicy Bypass -File scripts/gen_keystore.ps1
```

- 输出：`android/upload-keystore.jks`、`android/key.properties`；两者均已被 `.gitignore` 忽略（`key.properties`、`*.jks`）。
- 务必备份 keystore 与密码：丢失后无法对已安装用户升级。
- 已有 keystore 时手工写 `android/key.properties`：

```properties
storeFile=../upload-keystore.jks
storePassword=******
keyAlias=fenmark
keyPassword=******
```

## 3. 构建

```powershell
# 全量：AAB + 分 ABI APK（默认开启混淆与符号表）
powershell -ExecutionPolicy Bypass -File scripts/release_build.ps1 -Mode both

# 只出 Play 包 / 只出国内 APK
powershell -ExecutionPolicy Bypass -File scripts/release_build.ps1 -Mode aab
powershell -ExecutionPolicy Bypass -File scripts/release_build.ps1 -Mode apk

# 本机 shim 异常时指定 flutter 可执行文件
powershell -ExecutionPolicy Bypass -File scripts/release_build.ps1 -Flutter D:/Software/flutter/bin/flutter.bat
```

产物：

```
dist/release_<version>_<yyyyMMdd_HHmmss>/
├── Fenmark_<version>.aab            # Play 上架
├── Fenmark_<version>_app-arm64-v8a-release.apk
├── Fenmark_<version>_app-armeabi-v7a-release.apk
├── Fenmark_<version>_app-x86_64-release.apk
├── mapping.txt                       # R8 混淆映射（留存，用于还原崩溃栈）
├── symbols/                          # Flutter 混淆符号（--split-debug-info）
├── pubspec.yaml                      # 版本快照
└── SHA256SUMS.txt
```

## 3.1 GitHub Actions 免 Key 安装包

`.github/workflows/ci.yml` 的 `build-android` 不再需要任何 Key 或 keystore：

- 环境变量 / Secret 都不需要：`flutter build apk --release` 在缺少 `android/key.properties` 时，
  Gradle 按 `android/app/build.gradle.kts` 的回退逻辑使用 debug 签名，产物可直接侧载安装；
- 构建完成由 `actions/upload-artifact@v4` 上传为 `fenmark-release-apk`，在 Actions → 对应 run → Artifacts 下载；
- API Key 在首次启动后于「设置 → API Key」填写，构建期不参与。

限制与风险：

- debug 签名的 APK 不能上架 Google Play；要发布商店包仍需本地准备正式 keystore 并跑 `scripts/release_build.ps1`；
- debug key 是公开的，任何人可用同一包名 + 同签名伪造安装包，侧载渠道存在二次打包风险，仅适合自用 / 内测；
- 同一包名换签名后无法覆盖安装，分发前需卸载旧包；
- 安装包不含 Key：首次启动在「设置 → API Key」填写，未配置时行情接口不可用；公开分发时请在 README 说明 Key 自备与免责；
- CI 不持有任何 Key/Secret，构建日志与产物都不含凭据；若以后要在 CI 出正式签名包，用仓库 Secrets 注入 keystore，不要内置默认 Key。
`tmp/hithink_key.txt` 已被 `.gitignore` 忽略，禁止提交到仓库。

## 3.2 GitHub Actions 自动发布（tag 触发）

`.github/workflows/release.yml` 在推送 `vX.Y.Z` 标签时自动执行：格式检查、`flutter analyze`、全量 `flutter test` → 还原 Android keystore → `flutter build appbundle --release` 与 `flutter build apk --release --split-per-abi`（开启混淆与符号表）→ 收集 AAB、分 ABI APK、`mapping-*.txt`、`symbols.zip`、`SHA256SUMS.txt` → 生成 `latest.json` 更新清单 → 上传 Actions Artifact → 创建 GitHub Release。

### 一次性配置

1. 本地生成 keystore 的 Base64：

   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("android/upload-keystore.jks")) > keystore.b64
   ```

2. 在 GitHub 仓库 `Settings → Secrets and variables → Actions` 添加 Repository secrets：

   | Secret | 内容 |
   | --- | --- |
   | `ANDROID_KEYSTORE_BASE64` | `keystore.b64` 的完整内容 |
   | `ANDROID_KEYSTORE_PASSWORD` | keystore 的 `storePassword` |
   | `ANDROID_KEY_ALIAS` | keystore alias（默认 `fenmark`） |
   | `ANDROID_KEY_PASSWORD` | key 的 `keyPassword`；留空时回退为 `storePassword` |

   keystore、密码与 `keystore.b64` 不要提交到仓库。

3. workflow 会自动写入 `android/key.properties`（`storeFile=../upload-keystore.jks`），无需在 CI 中配置本地文件。

### 发布操作

```bash
git tag -a v0.1.0 -m "Fenmark v0.1.0"
git push origin v0.1.0
```

等待 Actions 的 `Release` workflow 完成，GitHub Releases 会生成同名版本与以下资产：

- `Fenmark_<version>.aab`（Google Play）
- `Fenmark_<version>_app-<abi>-release.apk`（按设备 ABI 分发）
- `mapping-aab.txt` / `mapping-apk.txt`（R8）
- `Fenmark_<version>_symbols.zip`（Flutter 混淆符号）
- `SHA256SUMS.txt`
- `latest.json`（应用内更新清单，见 §3.3）

版本规则：

- 标签必须为 `vX.Y.Z`；`versionName` 取标签去掉 `v` 的部分，**无需手动改 `pubspec.yaml` 的展示版本**（workflow 通过 `--build-name` 传入）。
- Android `versionCode` 取 `GITHUB_RUN_NUMBER`；只通过 CI 发版时自动递增。
- 若同时使用本地 `scripts/release_build.ps1` 发布，必须在 `pubspec.yaml` 写入高于已发布 CI 包的 `+build`，避免 `versionCode` 回退。
- `lib/core/config/app_config.dart` 的 `appVersion` 仍用于 User-Agent 与平台通道不可用时的回退；设置页展示与更新判断使用已安装 APK 的运行时版本（Android 经 `MainActivity` 的 `getAppVersion` 读取 versionName / versionCode），发版时建议同步更新该常量。
- 标签提交仍需满足 `ci.yml` 的质量门槛；Release workflow 自身也会重新执行 format / analyze / test，任一失败都会阻止发布。

### 3.3 应用内更新清单 `latest.json`

应用内检查固定请求稳定地址：

```text
https://github.com/monon98/fenmark/releases/latest/download/latest.json
```

Release workflow 在收集 APK 后执行（也可本地手动运行）：

```bash
dart run tool/gen_update_manifest.dart \
  --version 0.1.1 --tag v0.1.1 --build 12 \
  --dist dist/release --changelog CHANGELOG.md \
  --output dist/release/latest.json
```

- 生成器要求 `dist` 内同时存在 `Fenmark_<version>_app-arm64-v8a-release.apk`、`app-armeabi-v7a-release.apk`、`app-x86_64-release.apk`，缺任一 ABI 即失败。
- `notes` 取 `CHANGELOG.md` 中 `## [<version>]` 章节并转纯文本（链接保留文字、列表转 `• `）；发版标签前必须先补该章节，否则 workflow 在生成清单步骤失败。
- 清单 `schemaVersion` 为 1，含 `version`、`tag`、`build`、`publishedAt`、`notes`、`releaseUrl`、`apks`（每个 ABI 的 `name`、`url`、`size`、`sha256`）。客户端只允许 `https://github.com/monon98/fenmark/...` 且 tag/文件名一致的地址。
- 客户端行为：启动首帧后 3 秒自动检查（默认开启，24 小时冷却，失败静默），设置 → 软件更新可手动检查（绕过冷却/跳过版本）；仅比较 `major.minor.patch`，按设备 ABI 顺序选包；`Dio` 前台下载显示进度、可取消/重试，落盘校验 SHA-256；安装前请求未知来源权限，原生复核缓存路径、SHA-256、包名、versionName 与签名证书，随后通过 FileProvider 唤起系统安装器。
- `scripts/release_build.ps1` 不生成 `latest.json`；本地发布如需应用内更新，请手动运行生成器，并把清单与 APK 放到同一 Release/tag 对应下载路径。旧版本 `v0.1.0` Release 没有 `latest.json`，应用内更新只对后续新发布生效。

## 4. 发布前校验

1. `flutter analyze` 0 issue；`flutter test` 全绿；`dart format --set-exit-if-changed lib test` 无输出。
2. 安装 APK 核对「设置 → 软件更新」的当前版本与 `version: x.y.z+build` 一致；AAB 用 `bundletool build-apks --local-testing` 或 Play Console 内部测试轨道验证。
3. 确认签名：`keytool -printcert -jarfile <apk>` 证书指纹与上传密钥一致。
4. 归档 `mapping.txt`、`symbols/`、`SHA256SUMS.txt`；崩溃还原依赖它们。
5. `git status` 干净；不提交 `dist/`、`build/`、`key.properties`、`*.jks`。
6. Release 资产包含 `latest.json`；用上一个已发布版本真机验证自动检查弹窗、下载进度/取消、未知来源权限引导与同签名覆盖安装（真机验收前先确认清单 URL 可访问）。

## 5. 版本与渠道

- 版本号唯一来源：`pubspec.yaml` 的 `version: x.y.z+build`（Gradle 用 `flutter.versionCode/versionName`）。
- GitHub Release 由 `vX.Y.Z` 标签触发：构建时 `versionName` 取标签版本，`versionCode` 取 `GITHUB_RUN_NUMBER`。
- `lib/core/config/app_config.dart` 的 `appVersion` 目前仍是手写常量（`0.1.0`），用于 User-Agent/回退；应用内展示/更新判断以已安装 APK 的运行时版本为准，新版本发布时仍需同步该常量。
- 分 ABI 构建会自动给 versionCode 加 ABI 偏移（Flutter 行为）；需要 Play 统一 versionCode 时用 AAB，不要用分 ABI APK 提审。
- Play 用 AAB；国内应用市场/官网用对应 ABI 的 APK。

## 6. 常见失败

| 现象 | 处理 |
| --- | --- |
| `key.properties` 缺失但仍有正式包需求 | 运行 `scripts/gen_keystore.ps1`；不要用 debug 签名包对外分发 |
| R8 报 missing class | 在 `android/app/proguard-rules.pro` 追加 `-dontwarn` / `-keep`，重新构建 |
| 构建时间过长 / OOM | `android/gradle.properties` 的 `org.gradle.jvmargs` 已给 8G；关闭并行调试进程后重试 |
| 脚本报 `flutter` 不可用 | 用 `-Flutter D:/Software/flutter/bin/flutter.bat` 显式指定 |
| 应用内检查更新 404 / 无法解析清单 | 确认该 tag 的 Release 资产含 `latest.json` 且 `notes` 来自 CHANGELOG 对应版本；旧 `v0.1.0` 无清单，仅后续 CI 发布自动生成 |
| 应用内安装提示签名不一致 | 下载的 APK 与已安装应用必须使用同一签名；debug 签名应用无法覆盖安装正式版，反之亦然 |

## 7. 发布检查清单

> 适用版本：MVP（A 股行情 + K 线 + 自选），目标 `minSdk 31`。
> 带 ☐ 的项需要在真机/正式签名环境完成；带 ✅ 的项由 CI 或本地脚本自动覆盖。

### 1. 提交前（每次发版）

- [x] ✅ `dart format --set-exit-if-changed lib test tool`
- [x] ✅ `dart analyze --fatal-warnings`（0 error / 0 warning）
- [x] ✅ `flutter test --no-pub`（当前 420 例）
- [x] ✅ `tool/check_imports.sh`（相对导入全部可解析）
- [x] ✅ `flutter build bundle --debug --no-pub`（资源装配无缺）
- [ ] ☐ `git status` 干净、无调试 `print`、无 `local.properties`/`.env` 入库
- [ ] ☐ CHANGELOG 记录本版用户可见变化

### 2. 签名与构建

- [x] ✅ 正式签名方案已落地：`scripts/gen_keystore.ps1` 生成 keystore 与 `android/key.properties`（均 gitignore）
- [x] ✅ `android/app/build.gradle.kts` 读取 key.properties；缺失时回退 debug 签名（仅本地验证）
- [x] ✅ R8 混淆 + 资源收缩：`isMinifyEnabled` / `isShrinkResources` + `android/app/proguard-rules.pro`
- [x] ✅ 一键构建：`scripts/release_build.ps1`（AAB + 分 ABI APK + mapping + symbols + SHA256 → `dist/`）
- [ ] ☐ 首次发版前运行 `scripts/gen_keystore.ps1` 并备份 keystore / 密码
- [ ] ☐ `flutter build appbundle --release` 成功，`bundletool` 或 Play Console 校验
- [ ] ☐ 分 ABI APK 安装后核对版本号与签名指纹（`keytool -printcert -jarfile`）
- [ ] ☐ 版本号 `version: x.y.z+build` 递增，`appId` 未误改

### 3. 权限与合规

- [ ] ☐ 清单仅含 `INTERNET`、`ACCESS_NETWORK_STATE`（无存储/定位/通讯录权限）
- [ ] ☐ 隐私说明：仅请求公开行情数据，不做账号体系，不采集个人信息
- [ ] ☐ Token 只存 `flutter_secure_storage`；日志/设置页展示走 `Redact`
- [ ] ☐ 导出 CSV 仅含自选行情，无个人数据；每次通过系统保存框由用户选择落点（Android `ACTION_CREATE_DOCUMENT` / iOS 系统导出 / 桌面原生另存为）
- [ ] ☐ 确认 macOS 沙盒无需 Downloads entitlement，但两个 entitlements 文件均含 `com.apple.security.files.user-selected.read-write`（导出与截图保存通过系统保存框写入用户选择的位置）；Android 无存储权限
- [ ] ☐ 应用名称、图标、启动图、包名与商店登记一致

### 4. 真机验收矩阵（Android 12+）

| 场景 | 步骤 | 期望 |
|---|---|---|
| 首启引导 | 清数据后启动 | 三步引导可复制申请地址，粘贴后返回 Key 才校验 |
| 换 Key | 设置 → 编辑 Key | 校验失败保留输入并回滚旧 Key |
| 行情首页 | 下拉 / 等待 10 秒（盘中） | 数据刷新或提示「非交易时段」，错误可重试 |
| 集合竞价 | 交易时段停留在基准 / 快照页 | 10 秒自动刷新；09:25 后快照补刷一次，竞价机会页不自动刷新 |
| 详情页 | 点指数/自选 | 盘口、估值（缺则隐藏）、K 线、最近 5 日 |
| K 线切换 | 日/周/月 × 前/无/后复权 | 切换淡入不闪骨架，长按有 OHLC+量 |
| 自选 | 加/删/置顶/拖拽/分组/CSV | 排序持久化，删除可撤销，CSV 可打开 |
| 搜索 | 输代码/名称 | 防抖、最近搜索、空态提示 |
| 网络策略 | 开「仅 Wi-Fi 刷新」用移动网 | 下拉提示跳过，盘中自动刷新静默跳过 |
| 缓存 | 设置 → 清除缓存/分表清理 | 行数归零，页面仍可重新加载 |
| 断网 | 飞行模式打开应用 | 有缓存展示旧数据 + 时效提示，无缓存给错误页 |
| 旋转/大字体 | 系统字体 1.3–2.0× | 不溢出、不裁切；详情头部等比缩放 |

### 5. 已知限制（随版本发布说明）

- 无分时图；周/月线走批量接口兜底，部分冷门标的可能无数据。
- 估值展示 5 个比率，接口不含总市值/流通市值。
- 「盘中/已收盘」按时间判断，未接入节假日日历。
- 行情与 K 线按 TTL 缓存，跨交易日首刷可能命中旧缓存再后台刷新。
- 不提供模拟交易、Level-2、新闻资讯。

### 6. 回滚预案

- 版本回滚：保留上一版 AAB 与 keystore，Google Play 用「暂停发布」+ 重新上传旧版。
- 配置回滚：Token 校验失败时应用保持旧 Key，不清空用户配置。
- 数据回滚：schema 使用 `onUpgrade` 增量迁移（v1→v2 加列），降级安装会触发系统卸载数据提示，需在商店说明。

### 7. 待补（Wave 3 未完成项）

- [x] 集成测试骨架（`integration_test/app_smoke_test.dart`，需 `flutter test integration_test -d DEVICE_ID`）
- [ ] 在至少一台 Android 12+ 真机上跑通上面的冒烟用例
- [ ] 数据导入（CSV / SQLite，`file_picker`）在 Android / iOS 真机验证文件选择、权限、覆盖与失败回滚
- [x] 调色板对比度自动化断言（`test/shared/palette_contrast_test.dart`，正文 7:1 / 次级 4.5:1 / 强调 3:1）
- [ ] 真机截图走查（暗色下的阴影层次、纯黑背景 OLED 观感）
- [x] 空态插画（`EmptyIllustration` 已覆盖市场 / 自选 / 详情，搜索空态保留图标）
- [ ] 性能剖析（按 `testing-plan.md` §6.2–§6.6 用 profile 真机 + DevTools 抓 > 8ms build、列表滚动掉帧与启动基线）

## 8. 构建流水线（Mermaid）

```mermaid
flowchart LR
    A["scripts/gen_keystore.ps1（首次）"] --> B["android/key.properties（不入库）"]
    B --> C["scripts/release_build.ps1"]
    C --> D["flutter build appbundle --release"]
    C --> E["flutter build apk --release --split-per-abi"]
    D --> F["dist/*.aab + mapping.txt"]
    E --> G["dist/*.apk + SHA256SUMS"]
    F --> H["§7 发布检查清单"]
    G --> H
```

> 注：2026-12 起包名 / applicationId / bundle id 为 com.monon98.fenmark.fenmark，keystore alias 默认 fenmark；旧的 key.properties 需按新 alias 更新或重新生成，旧安装无法覆盖升级。
