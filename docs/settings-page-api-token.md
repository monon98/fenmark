# 设置页与 API Token 管理规格

> 适用范围：Flutter App 设置页与同花顺 hithink-finance API Token 管理。
> 当前设置页共九组，页面信息架构以 [`ui-design-spec.md`](ui-design-spec.md) §4.10 与 `lib/features/settings/presentation/settings_page.dart` 为准；本文的 Token 校验、保存、脱敏与安全要求仍为现行约定。
> 存储：`flutter_secure_storage`（Key：`hithink_api_key`）。

---

## 1. 页面信息架构

路由：`/settings`（底部 Tab「设置」）。

### 1.1 分组

1. **账户与连接**：API Key（设置/更换/测试连接/最近测试时间）
2. **显示与外观**：应用语言、主题模式、主题色（三者均为 `OptionField` 居中弹窗，选中即生效）、国际配色
3. **网络与刷新**：仅 Wi-Fi 刷新、节流模式
4. **本地缓存**：缓存概览、分表清理与过期清理
5. **本地全量 thscode 索引**：闲时自动构建、立即构建/重建
6. **数据管理**：自选 CSV 导入/导出、SQLite 整库备份/恢复
7. **软件更新**：自动检查、手动检查、下载与安装
8. **清空与重置**：清空自选（需二次确认）
9. **关于**：版本信息、开源许可、隐私与免责声明

---

## 2. API Token 模块详细规格

### 2.1 UI 组件

- 标题：「同花顺 API Token」
- 说明文案：「数据由同花顺金融数据提供，需自行申请 API Token。Token 仅保存在本机，不会上传。」
- 输入框：`TextField`，`obscureText=true`，支持「显示/隐藏」切换图标
- 操作按钮：
  - 「保存」（主按钮）
  - 「测试连接」（次按钮）
  - 「清除」（文本按钮，红色，需确认）
- 状态区：
  - 未配置：灰色提示「未配置 API Token，部分功能不可用」
  - 已配置：绿色提示「已配置（末 4 位：****1234）」+ 最后验证时间
  - 验证中：进度指示
  - 错误：红色错误文案 + requestId

### 2.2 校验规则

| 规则 | 说明 |
|---|---|
| 非空 | 保存前 trim，空值禁用保存 |
| 长度 | 建议 8–256 字符（仅客户端软校验） |
| 字符 | 允许字母/数字/符号；不做严格格式限制（以服务端为准） |
| 去空白 | 保存前 `trim()` |

### 2.3 保存流程

1. 用户输入 Token → 点击「保存」
2. 客户端校验（非空/长度）
3. 写入 `flutter_secure_storage` key `hithink_api_key`
4. 更新 Dio 拦截器中的 `X-api-key`（运行时生效，无需重启）
5. 可选：自动触发「测试连接」
6. 成功 Toast：「API Token 已保存」

### 2.4 测试连接流程

- 调用轻量接口：`GET /api/meta/tickers/search?q=平安&limit=1`
- 成功（`code == 0`）：标记「已验证」+ 记录时间
- 失败：
  - `401/403` 或业务码表示鉴权失败：提示「Token 无效或无权限」
  - 网络错误：提示「网络不可用，请稍后重试」
  - 其他：展示 `message` + `request_id`

### 2.5 清除流程

1. 点击「清除」→ 二次确认对话框
2. 确认后删除 secure storage key
3. 清空 Dio 拦截器 Token
4. 提示「已清除」
5. 跳转至引导页或禁用数据功能

### 2.6 首次启动引导（Onboarding）

- 若 `hithink_api_key` 为空：启动后直接进入「欢迎/配置 Token」页
- 配置成功后进入主界面
- 未配置时，市场/自选等数据页显示空态 + 「去配置」按钮

---

## 3. 安全要求

| 要求 | 说明 |
|---|---|
| 存储 | 仅 `flutter_secure_storage`（Keychain/Keystore） |
| 日志 | 严禁打印 Token；日志中仅记录 `request_id` |
| 截图 | 可选：设置页禁用截图（`FLAG_SECURE`，Android） |
| 传输 | HTTPS；`X-api-key` Header |
| 内存 | Token 不写入 SharedPreferences / 文件 / 数据库 |
| 清除 | 卸载 App 时系统自动清除 Keychain/Keystore |

---

## 4. 状态管理（Riverpod）

```dart
// 本项目不使用业务代码生成：手写 AsyncNotifier + Provider（无 @riverpod 注解）；仅 l10n 由 flutter gen-l10n 生成。
final apiTokenControllerProvider =
    AsyncNotifierProvider<ApiTokenController, String?>(ApiTokenController.new);

class ApiTokenController extends AsyncNotifier<String?> {
  @override
  Future<String?> build() =>
      ref.read(secureStorageProvider).read(key: 'hithink_api_key');

  Future<void> save(String token) async { ... }   // 写安全存储并重建 client
  Future<void> clear() async { ... }              // 清除 Key 并跳转引导
  Future<bool> testConnection() async { ... }     // 用临时 client 请求检索接口
}
```

- `apiTokenProvider`：当前 Token（可空）
- `apiTokenStatusProvider`：`unconfigured / configured / validating / invalid`
- Dio 拦截器监听 Token 变更并更新 Header

---

## 5. 错误与空态

| 场景 | UI |
|---|---|
| 未配置 Token | 数据页空态插画 + 「去设置配置 Token」 |
| Token 无效 | Toast + 设置页红色错误 + 「重新配置」 |
| 网络不可用 | 缓存数据 + 顶部「离线」横幅 |
| 测试连接超时 | 错误文案 + 重试按钮 |

---

## 6. 测试要求

### 6.1 单元测试
- Token 校验逻辑（空值、长度、trim）
- Storage 读写（mock `flutter_secure_storage`）

### 6.2 Widget 测试
- 输入/显示切换/保存按钮启用状态
- 已配置/未配置状态渲染
- 清除确认对话框

### 6.3 集成测试
- 首次启动 → 配置 Token → 进入首页
- 修改 Token → 测试连接 → 成功
- 清除 Token → 回到引导页

---

## 7. 日志与可观测性（设置页相关）

### 7.1 日志分级

| 级别 | 用途 | 示例 |
|---|---|---|
| DEBUG | 开发调试 | Dio 请求/响应摘要（不含 Token） |
| INFO | 关键流程 | Token 保存成功、测试连接成功 |
| WARN | 可恢复异常 | 缓存过期、重试 |
| ERROR | 失败 | Token 无效、网络错误、解析失败 |

### 7.2 必须记录的字段

- `request_id`（服务端返回）
- 接口路径、耗时、HTTP 状态码、业务 `code`
- 错误类型（`NetworkException` / `ApiBusinessException` 等）
- 设备/应用版本（崩溃上报）

### 7.3 严禁记录的内容

- API Token 明文或末 4 位以外的任何部分
- 用户本地文件路径中的用户名（可脱敏）
- 完整请求体中的敏感字段

### 7.4 崩溃与性能上报

- 使用 `flutter` 官方或第三方崩溃上报（如 Sentry/Crashlytics）。
- 上报前移除 Token 与 PII。
- 性能埋点：设置页加载耗时、测试连接耗时。

---

## 8. 联调与测试流程

### 8.1 本地 Mock 服务

- 使用 `mocktail` 的 `MockDio` 模拟 `ApiResponse`（或本地 mock server）。
- Fixture 存放于 `test/fixtures/api/settings/`。

### 8.2 契约测试

- Token 保存 → secure storage 读取一致。
- 测试连接：模拟 `code=0` / `code=401` / 超时，断言 UI 状态。

### 8.3 集成测试（真机/模拟器）

| 场景 | 步骤 | 预期 |
|---|---|---|
| 首次启动 | 清除数据 → 启动 | 进入 Onboarding |
| 配置 Token | 输入有效 Token → 保存 → 测试 | 成功提示 + 进入首页 |
| 无效 Token | 输入错误 Token → 测试 | 错误提示 + requestId |
| 清除 Token | 设置页清除 → 确认 | 回到 Onboarding |
| 离线 | 关闭网络 → 打开设置 | 缓存状态正常，测试连接失败提示 |

### 8.4 设备矩阵（MVP）

- Android 12/13/14
- 分辨率：720p / 1080p / 1440p
- 深色模式 / 字号缩放

---

## 9. 调试工具

- **Dio 日志拦截器**：开发环境开启，生产关闭；输出请求 URL、耗时、状态码、request_id。
- **Secure Storage Inspector**：仅 Debug 构建提供「查看已存储 Key 列表」（不显示值）。
- **网络代理**：支持通过 `--dart-define=PROXY=host:port` 走代理抓包（仅 Debug）。

---

## 10. QA 检查清单

- [ ] Token 输入框默认遮蔽，可切换显示
- [ ] 保存/测试/清除按钮状态正确
- [ ] 无效 Token 展示错误与 requestId
- [ ] 清除需二次确认
- [ ] 未配置时数据页空态与引导
- [ ] 日志不含 Token
- [ ] 深色模式与字号缩放正常
- [ ] 离线状态提示正确

---

## 11. 软件更新

设置页「软件更新」区块由 `AppUpdateSection` / `AppUpdatePanel` 实现：

- 启动后 3 秒自动检查（默认开启、24 小时冷却、失败静默）；设置页可手动检查、重新检查并显示当前版本。
- 设置 → 软件更新提供「自动检查更新」开关；发现新版本可下载、跳过该版本或取消下载。
- 仅 Android 支持应用内 APK 下载与安装：显示下载进度，校验 SHA-256 后请求「安装未知应用」权限，原生复核包名、版本与签名后唤起系统安装器；其他平台只展示当前版本。
- 清单格式、GitHub Release 发布步骤与真机验收项见 [`release.md`](release.md) §3.2–§3.3 与 [`todo.md`](todo.md) §3。
