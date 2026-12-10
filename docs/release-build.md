# 正式版构建方案（Release Build）

> 适用：Android 优先（Play AAB + 国内分 ABI APK）。iOS / 桌面走 `flutter build <platform> --release`，签名沿用各自平台配置。
> 校验基线：`dart format --set-exit-if-changed lib test` + `flutter analyze` + `flutter test`（当前 420 例）。

## 1. 组成

| 环节 | 位置 | 说明 |
| --- | --- | --- |
| 正式签名 | `android/key.properties` + keystore | 由 `scripts/gen_keystore.ps1` 生成；缺失时回退 debug 签名，仅供本地验证 |
| Gradle 配置 | `android/app/build.gradle.kts` | 读 `key.properties`；`isMinifyEnabled` / `isShrinkResources` 开启 |
| R8 规则 | `android/app/proguard-rules.pro` | Flutter 引擎与插件入口；接入反射型 SDK 时在此追加 |
| 构建脚本 | `scripts/release_build.ps1` | AAB / 分 ABI APK + mapping + symbols + SHA256，产物收集到 `dist/` |
| 发布清单 | `docs/release-checklist.md` | 每次发版逐项勾选 |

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
keyAlias=finpulse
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
├── FinPulse_<version>.aab            # Play 上架
├── FinPulse_<version>_app-arm64-v8a-release.apk
├── FinPulse_<version>_app-armeabi-v7a-release.apk
├── FinPulse_<version>_app-x86_64-release.apk
├── mapping.txt                       # R8 混淆映射（留存，用于还原崩溃栈）
├── symbols/                          # Flutter 混淆符号（--split-debug-info）
├── pubspec.yaml                      # 版本快照
└── SHA256SUMS.txt
```

## 4. 发布前校验

1. `flutter analyze` 0 issue；`flutter test` 全绿；`dart format --set-exit-if-changed lib test` 无输出。
2. 安装 APK 核对「关于」版本号与 `version: x.y.z+build` 一致；AAB 用 `bundletool build-apks --local-testing` 或 Play Console 内部测试轨道验证。
3. 确认签名：`keytool -printcert -jarfile <apk>` 证书指纹与上传密钥一致。
4. 归档 `mapping.txt`、`symbols/`、`SHA256SUMS.txt`；崩溃还原依赖它们。
5. `git status` 干净；不提交 `dist/`、`build/`、`key.properties`、`*.jks`。

## 5. 版本与渠道

- 版本号唯一来源：`pubspec.yaml` 的 `version: x.y.z+build`（Gradle 用 `flutter.versionCode/versionName`）。
- 分 ABI 构建会自动给 versionCode 加 ABI 偏移（Flutter 行为）；需要 Play 统一 versionCode 时用 AAB，不要用分 ABI APK 提审。
- Play 用 AAB；国内应用市场/官网用对应 ABI 的 APK。

## 6. 常见失败

| 现象 | 处理 |
| --- | --- |
| `key.properties` 缺失但仍有正式包需求 | 运行 `scripts/gen_keystore.ps1`；不要用 debug 签名包对外分发 |
| R8 报 missing class | 在 `android/app/proguard-rules.pro` 追加 `-dontwarn` / `-keep`，重新构建 |
| 构建时间过长 / OOM | `android/gradle.properties` 的 `org.gradle.jvmargs` 已给 8G；关闭并行调试进程后重试 |
| 脚本报 `flutter` 不可用 | 用 `-Flutter D:/Software/flutter/bin/flutter.bat` 显式指定 |
