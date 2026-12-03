# 检查更新功能规格（预留）

> 适用范围：Flutter App（Android 优先）版本检查与更新流程。MVP 可先实现「手动检查 + 跳转下载」，后续升级为「应用内下载安装」。

---

## 1. 功能目标

- 用户可在设置页手动检查更新。
- App 启动时可选自动检查（用户可关闭）。
- 发现新版本时提示用户，并提供更新路径。
- 不阻断核心功能；更新失败可回退。

---

## 2. 更新来源策略

| 方案 | 适用 | 说明 |
|---|---|---|
| 应用商店（Google Play / 国内商店） | 商店分发 | 跳转商店页，最安全，但审核延迟 |
| 自建更新接口 | 侧载/企业分发 | 返回版本元数据与下载地址 |
| GitHub Releases | 开源/灰度 | 解析 release assets |

**MVP 建议**：自建更新接口 + 商店跳转双通道；优先商店，商店不可用时走自建。

---

## 3. 更新元数据（UpdateInfo）

```json
{
  "latest_version": "1.2.0",
  "latest_build": 45,
  "min_supported_build": 40,
  "release_notes": "修复行情刷新问题；新增自选排序",
  "download_url": "https://example.com/app-release.apk",
  "file_size": 25165824,
  "sha256": "abc123...",
  "force_update": false,
  "published_at": "2026-12-01T00:00:00Z"
}
```

| 字段 | 类型 | 说明 |
|---|---|---|
| `latest_version` | string | 语义化版本号（x.y.z） |
| `latest_build` | int | build number（versionCode） |
| `min_supported_build` | int | 最低支持版本；低于此版本强制更新 |
| `release_notes` | string | 更新说明（Markdown/纯文本） |
| `download_url` | string | APK 下载地址（HTTPS） |
| `file_size` | long | 文件大小（字节） |
| `sha256` | string | 文件校验值 |
| `force_update` | bool | 是否强制更新 |
| `published_at` | string | 发布时间 |

---

## 4. 版本比较规则

- 优先比较 `build`（versionCode）；若相同再比较 `version`（语义化）。
- `current_build < min_supported_build` → 强制更新（不可跳过）。
- `current_build < latest_build` → 可选更新。
- 其他 → 已是最新。

---

## 5. 交互流程

### 5.1 手动检查（设置页）

1. 用户点击「检查更新」
2. 显示 loading
3. 请求更新接口
4. 结果：
   - 已是最新：Toast「当前已是最新版本」
   - 有更新：弹出对话框（版本号、更新说明、大小）
   - 强制更新：全屏阻断页，仅「立即更新」
5. 用户选择「更新」→ 进入下载流程；「稍后」→ 关闭（强制更新不可跳过）

### 5.2 自动检查（启动时）

- 默认开启，可在设置中关闭。
- 仅在 Wi-Fi 下自动检查（可配置）。
- 自动检查不弹全屏；发现更新时显示非阻断横幅/通知。

### 5.3 下载与安装（Android）

**阶段 A：跳转下载（MVP）**
- 打开系统浏览器下载 APK，或跳转应用商店。

**阶段 B：应用内下载（后续）**
1. 使用 Dio 下载到 `getExternalStorageDirectory()` / `getTemporaryDirectory()`。
2. 显示下载进度。
3. 下载完成后校验 `sha256`。
4. 通过 `package_installer` 或 `open_filex` 调起系统安装器。
5. 需要 `REQUEST_INSTALL_PACKAGES` 权限（Android 8+）。

---

## 6. 安全要求

| 要求 | 说明 |
|---|---|
| 传输 | 更新接口与下载地址必须 HTTPS |
| 校验 | 强制校验 SHA-256；不匹配则删除文件并报错 |
| 签名 | 应用内安装的 APK 必须与当前应用签名一致（系统校验） |
| 权限 | `REQUEST_INSTALL_PACKAGES` 仅在需要时请求 |
| 隐私 | 不上传用户个人信息；仅发送当前版本号与平台 |

---

## 7. UI 状态

| 状态 | UI |
|---|---|
| 检查中 | 按钮 loading，禁用重复点击 |
| 已是最新 | Toast + 最后检查时间 |
| 有更新 | 对话框（版本、说明、大小、更新/稍后） |
| 强制更新 | 全屏阻断页 |
| 下载中 | 进度条 + 取消 |
| 下载完成 | 「安装」按钮 |
| 失败 | 错误提示 + 重试 |

---

## 8. 设置页集成

在 `docs/settings-page-api-token.md` 的「API 与数据」分组下方新增：

- 「检查更新」入口（显示当前版本号）
- 「自动检查更新」开关
- 「仅 Wi-Fi 下自动检查」开关
- 「更新渠道」选择（稳定版/测试版，可选）

---

## 9. 数据与状态管理（Riverpod）

```dart
@riverpod
class UpdateController extends _$UpdateController {
  @override
  Future<UpdateInfo?> build() async => null;

  Future<void> check({bool silent = false}) async { ... }
  Future<void> downloadAndInstall() async { ... }
}
```

- `updateSettingsProvider`：自动检查、Wi-Fi 限制、渠道。
- `lastUpdateCheckProvider`：最后检查时间。

---

## 10. 错误处理

| 错误 | 处理 |
|---|---|
| 网络失败 | Toast「网络不可用」；自动检查静默失败 |
| 接口解析失败 | 记录日志 + 友好提示 |
| SHA-256 不匹配 | 删除文件 + 提示「文件校验失败」 |
| 安装被用户取消 | 保留文件，下次可重试 |
| 权限被拒 | 引导至系统设置开启安装权限 |

---

## 11. 测试要求

- 单元：版本比较逻辑（build/version/min_supported）。
- Mock：更新接口返回各种场景。
- Widget：对话框、进度、错误态。
- 集成：下载 + 校验 + 调起安装器（模拟）。

---

## 12. 隐私与合规

- 更新检查请求仅包含：当前版本号、build、平台、语言。
- 不包含用户标识、Token、设备唯一 ID（如需可用哈希）。
- 在隐私政策中说明更新检查与下载行为。

---

## 13. 里程碑

| 阶段 | 内容 |
|---|---|
| MVP | 手动检查 + 跳转商店/浏览器下载 |
| v1.1 | 应用内下载 + SHA-256 校验 |
| v1.2 | 应用内安装 + 强制更新 + 自动检查 |
| v2 | 灰度发布、分渠道、断点续传 |
