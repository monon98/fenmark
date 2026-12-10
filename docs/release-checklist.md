# 发布检查清单（Release Checklist）

> 适用版本：MVP（A 股行情 + K 线 + 自选），目标 `minSdk 31`。
> 带 ☐ 的项需要在真机/正式签名环境完成；带 ✅ 的项由 CI 或本地脚本自动覆盖。

## 1. 提交前（每次发版）

- [x] ✅ `dart format --set-exit-if-changed lib test tool`
- [x] ✅ `dart analyze --fatal-warnings`（0 error / 0 warning）
- [x] ✅ `flutter test --no-pub`（当前 420 例）
- [x] ✅ `tool/check_imports.sh`（相对导入全部可解析）
- [x] ✅ `flutter build bundle --debug --no-pub`（资源装配无缺）
- [ ] ☐ `git status` 干净、无调试 `print`、无 `local.properties`/`.env` 入库
- [ ] ☐ CHANGELOG 记录本版用户可见变化

## 2. 签名与构建

- [x] ✅ 正式签名方案已落地：`scripts/gen_keystore.ps1` 生成 keystore 与 `android/key.properties`（均 gitignore）
- [x] ✅ `android/app/build.gradle.kts` 读取 key.properties；缺失时回退 debug 签名（仅本地验证）
- [x] ✅ R8 混淆 + 资源收缩：`isMinifyEnabled` / `isShrinkResources` + `android/app/proguard-rules.pro`
- [x] ✅ 一键构建：`scripts/release_build.ps1`（AAB + 分 ABI APK + mapping + symbols + SHA256 → `dist/`）
- [ ] ☐ 首次发版前运行 `scripts/gen_keystore.ps1` 并备份 keystore / 密码
- [ ] ☐ `flutter build appbundle --release` 成功，`bundletool` 或 Play Console 校验
- [ ] ☐ 分 ABI APK 安装后核对版本号与签名指纹（`keytool -printcert -jarfile`）
- [ ] ☐ 版本号 `version: x.y.z+build` 递增，`appId` 未误改

## 3. 权限与合规

- [ ] ☐ 清单仅含 `INTERNET`、`ACCESS_NETWORK_STATE`（无存储/定位/通讯录权限）
- [ ] ☐ 隐私说明：仅请求公开行情数据，不做账号体系，不采集个人信息
- [ ] ☐ Token 只存 `flutter_secure_storage`；日志/设置页展示走 `Redact`
- [ ] ☐ 导出 CSV 仅含自选行情，无个人数据；落点为系统「下载」目录（Android MediaStore）
- [ ] ☐ macOS 构建确认 `macos/Runner/DebugProfile.entitlements` / `Release.entitlements` 含 `com.apple.security.files.downloads.read-write`（否则导出写 `~/Downloads` 失败）
- [ ] ☐ 应用名称、图标、启动图、包名与商店登记一致

## 4. 真机验收矩阵（Android 12+）

| 场景 | 步骤 | 期望 |
|---|---|---|
| 首启引导 | 清数据后启动 | 三步引导可复制申请地址，粘贴后返回 Key 才校验 |
| 换 Key | 设置 → 编辑 Key | 校验失败保留输入并回滚旧 Key |
| 行情首页 | 下拉 / 等待 30s（盘中） | 数据刷新或提示「非交易时段」，错误可重试 |
| 详情页 | 点指数/自选 | 盘口、估值（缺则隐藏）、K 线、最近 5 日 |
| K 线切换 | 日/周/月 × 前/无/后复权 | 切换淡入不闪骨架，长按有 OHLC+量 |
| 自选 | 加/删/置顶/拖拽/分组/CSV | 排序持久化，删除可撤销，CSV 可打开 |
| 搜索 | 输代码/名称 | 防抖、最近搜索、空态提示 |
| 网络策略 | 开「仅 Wi-Fi 刷新」用移动网 | 下拉提示跳过，盘中自动刷新静默跳过 |
| 缓存 | 设置 → 清除缓存/分表清理 | 行数归零，页面仍可重新加载 |
| 断网 | 飞行模式打开应用 | 有缓存展示旧数据 + 时效提示，无缓存给错误页 |
| 旋转/大字体 | 系统字体 1.3–2.0× | 不溢出、不裁切；详情头部等比缩放 |

## 5. 已知限制（随版本发布说明）

- 无分时图；周/月线走批量接口兜底，部分冷门标的可能无数据。
- 估值展示 5 个比率，接口不含总市值/流通市值。
- 「盘中/已收盘」按时间判断，未接入节假日日历。
- 行情与 K 线按 TTL 缓存，跨交易日首刷可能命中旧缓存再后台刷新。
- 不提供模拟交易、Level-2、新闻资讯。

## 6. 回滚预案

- 版本回滚：保留上一版 AAB 与 keystore，Google Play 用「暂停发布」+ 重新上传旧版。
- 配置回滚：Token 校验失败时应用保持旧 Key，不清空用户配置。
- 数据回滚：schema 使用 `onUpgrade` 增量迁移（v1→v2 加列），降级安装会触发系统卸载数据提示，需在商店说明。

## 7. 待补（Wave 3 未完成项）

- [x] 集成测试骨架（`integration_test/app_smoke_test.dart`，需 `flutter test integration_test -d DEVICE_ID`）
- [ ] 在至少一台 Android 12+ 真机上跑通上面的冒烟用例
- [x] 调色板对比度自动化断言（`test/shared/palette_contrast_test.dart`，正文 7:1 / 次级 4.5:1 / 强调 3:1）
- [ ] 真机截图走查（暗色下的阴影层次、纯黑背景 OLED 观感）
- [ ] 空态插画（当前为图标 + 文案）
- [ ] 性能剖析（DevTools 抓 > 8ms build、列表滚动掉帧）
