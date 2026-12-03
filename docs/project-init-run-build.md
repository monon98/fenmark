# 项目初始化、运行与打包构建流程

> 适用范围：Flutter 跨端金融 App（MVP：Android 优先），数据源为同花顺 hithink-finance REST API。
> 仓库根目录：`D:\Code\Financial-APP`（当前仅有文档；初始化后将生成 Flutter 工程文件）。

---

## 1. 环境准备

### 1.1 必需工具

| 工具 | 版本建议 | 说明 |
|---|---|---|
| Flutter SDK | stable（建议 3.22+） | `flutter --version` |
| Dart SDK | 随 Flutter | — |
| Java (JDK) | 17 | Android Gradle Plugin 要求 |
| Android Studio | 最新稳定版 | SDK / 模拟器 / Gradle |
| Android SDK | API 31+（MVP 目标 Android 12） | `sdkmanager` |
| Git | 任意稳定版 | 版本管理 |

### 1.2 环境变量（Windows）

```powershell
# 示例（按实际安装路径调整）
$env:FLUTTER_ROOT = "D:\Software\flutter"
$env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
$env:JAVA_HOME = "C:\Program Files\Eclipse Adoptium\jdk-17"
# 将 flutter/bin、platform-tools 加入 PATH
```

### 1.3 验证环境

```bash
flutter doctor -v
flutter doctor --android-licenses   # 全部接受
```

常见问题：
- `Android license status unknown`：执行上述 licenses 命令。
- Gradle 下载慢：配置镜像或代理；或预先下载 Gradle 发行包到 `~/.gradle`。
- 模拟器无法启动：检查 Hyper-V / WHPX / BIOS 虚拟化。

---

## 2. 项目初始化

### 2.1 在仓库根目录创建 Flutter 工程

```bash
cd D:\Code\Financial-APP
flutter create . \
  --org com.yourcompany \
  --project-name financial_app \
  --platforms android
```

> 说明：使用 `.` 在现有目录初始化，不会覆盖已有 `docs/`；如需 iOS/macOS/Web 后续再 `flutter create --platforms ios,macos,web .`。

### 2.2 目录结构约定（与架构规格一致）

```
lib/
  app/                 # 应用入口、路由、主题
  core/                # 常量、错误、网络、存储、工具
  features/            # 按功能模块
    market/
    stock_detail/
    watchlist/
    settings/
  shared/              # 通用组件、tokens
test/
  unit/
  widget/
  integration/
  fixtures/api/        # Golden JSON
```

### 2.3 pubspec.yaml 依赖（MVP）

```yaml
name: financial_app
description: Cross-platform finance app powered by hithink-finance.
publish_to: 'none'
version: 0.1.0+1

environment:
  sdk: '>=3.3.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  flutter_riverpod: ^2.5.0
  riverpod_annotation: ^2.3.0
  fl_chart: ^0.68.0
  dio: ^5.4.0
  freezed_annotation: ^2.4.0
  json_annotation: ^4.9.0
  sqflite: ^2.3.0
  path: ^1.9.0
  flutter_secure_storage: ^9.2.0
  go_router: ^14.0.0
  intl: ^0.19.0
  logger: ^2.3.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  build_runner: ^2.4.0
  freezed: ^2.5.0
  json_serializable: ^6.8.0
  riverpod_generator: ^2.4.0
  mocktail: ^1.0.0
  flutter_lints: ^4.0.0
```

### 2.4 安装与代码生成

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
```

开发时可使用 watch：

```bash
dart run build_runner watch --delete-conflicting-outputs
```

---

## 3. 配置与环境

### 3.1 API Base URL

通过 `--dart-define` 注入，避免硬编码：

```bash
flutter run --dart-define=API_BASE_URL=https://fuyao.aicubes.cn
```

代码读取：

```dart
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://fuyao.aicubes.cn',
);
```

### 3.2 API Token

- **不**打包进 App；由用户在设置页输入并存入 `flutter_secure_storage`。
- Key 名：`hithink_api_key`。
- 详见 `docs/settings-page-api-token.md`。

### 3.3 签名与密钥

- `android/key.properties` 与 keystore 文件加入 `.gitignore`。
- CI 中通过 Secret 注入签名文件与密码。

---

## 4. 运行

### 4.1 查看设备

```bash
flutter devices
```

### 4.2 运行到模拟器/真机

```bash
# 默认设备
flutter run

# 指定设备
flutter run -d <device_id>

# 带 dart-define
flutter run --dart-define=API_BASE_URL=https://fuyao.aicubes.cn
```

### 4.3 热重载 / 热重启

- 保存文件自动热重载（`r`）。
- 结构性变更使用热重启（`R`）。
- 状态异常时执行 `flutter clean && flutter pub get`。

### 4.4 运行测试

```bash
# 全部测试
flutter test

# 指定文件
flutter test test/unit/

# 覆盖率
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html
```

---

## 5. 打包与构建

### 5.1 Debug APK（开发验证）

```bash
flutter build apk --debug
# 产物：build/app/outputs/flutter-apk/app-debug.apk
```

### 5.2 Release APK

```bash
flutter build apk --release
# 产物：build/app/outputs/flutter-apk/app-release.apk
```

按 ABI 拆分（减小体积）：

```bash
flutter build apk --release --split-per-abi
# 产物：app-armeabi-v7a-release.apk / app-arm64-v8a-release.apk / app-x86_64-release.apk
```

### 5.3 App Bundle（Google Play）

```bash
flutter build appbundle --release
# 产物：build/app/outputs/bundle/release/app-release.aab
```

### 5.4 签名配置（Android）

1. 生成 keystore：

```bash
keytool -genkey -v -keystore android/app/upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

2. 创建 `android/key.properties`：

```properties
storePassword=<store-password>
keyPassword=<key-password>
keyAlias=upload
storeFile=upload-keystore.jks
```

3. 在 `android/app/build.gradle` 中读取并配置 `signingConfigs.release`。

4. 验证签名：

```bash
jarsigner -verify -verbose -certs build/app/outputs/flutter-apk/app-release.apk
```

### 5.5 版本号管理

`pubspec.yaml`：

```yaml
version: 1.2.3+45   # 1.2.3 为 versionName，45 为 versionCode
```

发布前递增 `versionCode`；建议由 CI 基于 tag 自动生成。

---

## 6. 多环境（Flavor）建议

| Flavor | 用途 | API Base | 日志级别 |
|---|---|---|---|
| `dev` | 本地开发 | 测试/模拟 | debug |
| `staging` | 测试环境 | staging | info |
| `prod` | 生产 | 生产 | warn |

运行：

```bash
flutter run --flavor dev -t lib/main_dev.dart
flutter build apk --flavor prod -t lib/main_prod.dart --release
```

---

## 7. CI/CD（GitHub Actions 示例）

```yaml
name: build
on:
  push:
    branches: [main]
    tags: ['v*']
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.22.0'
          channel: stable
      - run: flutter pub get
      - run: dart run build_runner build --delete-conflicting-outputs
      - run: flutter analyze
      - run: flutter test --coverage
      - run: flutter build apk --release --split-per-abi
      - uses: actions/upload-artifact@v4
        with:
          name: apk
          path: build/app/outputs/flutter-apk/*.apk
```

---

## 8. 常见问题排查

| 问题 | 排查 |
|---|---|
| `Gradle build failed` | `flutter clean`、检查 JDK 版本、Gradle 镜像 |
| `SDK location not found` | 设置 `ANDROID_HOME` / `local.properties` |
| `Unable to find git` | 安装 Git 并加入 PATH |
| 热重载不生效 | 检查文件是否在 `lib/` 下；尝试热重启 |
| 依赖冲突 | `flutter pub upgrade --major-versions` 后回归测试 |
| 模拟器黑屏 | 更新显卡驱动 / 切换软件渲染 |

---

## 9. 发布前检查清单

- [ ] `flutter analyze` 无 error/warning
- [ ] `flutter test` 全绿，覆盖率达标
- [ ] Release APK/AAB 在真机安装运行
- [ ] API Token 设置页流程可用
- [ ] 离线缓存与错误态验证
- [ ] 签名正确，版本号递增
- [ ] 隐私政策与权限声明（网络、存储）
- [ ] 日志不包含 API Key / 个人信息
