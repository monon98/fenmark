# 设置页与 API Token 管理规格

> 适用范围：Flutter App 设置页，用户自备同花顺 hithink-finance API Token。
> 存储：`flutter_secure_storage`（Key：`hithink_api_key`）。

---

## 1. 页面信息架构

路由：`/settings`（或底部 Tab「我的」→ 设置）。

### 1.1 分组

1. **API 与数据**
   - API Token（输入/校验/测试/清除）
   - 数据缓存（大小、清理、上次同步）
   - 导出数据（CSV/SQLite）— MVP 可选
2. **显示**
   - 主题模式（系统/浅色/深色）
   - 字号缩放
   - K 线默认复权方式
3. **关于**
   - 版本号、构建号
   - 开源许可证
   - 隐私政策
   - 反馈与帮助
4. **危险操作**
   - 清除全部缓存
   - 重置应用（需二次确认）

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
// 本项目零代码生成：手写 AsyncNotifier + Provider（无 @riverpod 注解）。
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

## 8. 日志与可观测性（设置页相关）

### 8.1 日志分级

| 级别 | 用途 | 示例 |
|---|---|---|
| DEBUG | 开发调试 | Dio 请求/响应摘要（不含 Token） |
| INFO | 关键流程 | Token 保存成功、测试连接成功 |
| WARN | 可恢复异常 | 缓存过期、重试 |
| ERROR | 失败 | Token 无效、网络错误、解析失败 |

### 8.2 必须记录的字段

- `request_id`（服务端返回）
- 接口路径、耗时、HTTP 状态码、业务 `code`
- 错误类型（`NetworkException` / `ApiBusinessException` 等）
- 设备/应用版本（崩溃上报）

### 8.3 严禁记录的内容

- API Token 明文或末 4 位以外的任何部分
- 用户本地文件路径中的用户名（可脱敏）
- 完整请求体中的敏感字段

### 8.4 崩溃与性能上报

- 使用 `flutter` 官方或第三方崩溃上报（如 Sentry/Crashlytics）。
- 上报前移除 Token 与 PII。
- 性能埋点：设置页加载耗时、测试连接耗时。

---

## 9. 联调与测试流程

### 9.1 本地 Mock 服务

- 使用 `mocktail` 的 `MockDio` 模拟 `ApiResponse`（或本地 mock server）。
- Fixture 存放于 `test/fixtures/api/settings/`。

### 9.2 契约测试

- Token 保存 → secure storage 读取一致。
- 测试连接：模拟 `code=0` / `code=401` / 超时，断言 UI 状态。

### 9.3 集成测试（真机/模拟器）

| 场景 | 步骤 | 预期 |
|---|---|---|
| 首次启动 | 清除数据 → 启动 | 进入 Onboarding |
| 配置 Token | 输入有效 Token → 保存 → 测试 | 成功提示 + 进入首页 |
| 无效 Token | 输入错误 Token → 测试 | 错误提示 + requestId |
| 清除 Token | 设置页清除 → 确认 | 回到 Onboarding |
| 离线 | 关闭网络 → 打开设置 | 缓存状态正常，测试连接失败提示 |

### 9.4 设备矩阵（MVP）

- Android 12/13/14
- 分辨率：720p / 1080p / 1440p
- 深色模式 / 字号缩放

---

## 10. 调试工具

- **Dio 日志拦截器**：开发环境开启，生产关闭；输出请求 URL、耗时、状态码、request_id。
- **Secure Storage Inspector**：仅 Debug 构建提供「查看已存储 Key 列表」（不显示值）。
- **网络代理**：支持通过 `--dart-define=PROXY=host:port` 走代理抓包（仅 Debug）。

---

## 11. QA 检查清单

- [ ] Token 输入框默认遮蔽，可切换显示
- [ ] 保存/测试/清除按钮状态正确
- [ ] 无效 Token 展示错误与 requestId
- [ ] 清除需二次确认
- [ ] 未配置时数据页空态与引导
- [ ] 日志不含 Token
- [ ] 深色模式与字号缩放正常
- [ ] 离线状态提示正确

---

## 13. 更新检查（预留）

- 设置页新增「检查更新」入口（显示当前版本号）。
- 支持「自动检查更新」「仅 Wi-Fi 自动检查」「更新渠道」配置。
- 设计要点见 `docs/todo.md`「自动更新检查」（未实现）。
- MVP 仅实现手动检查 + 跳转下载；应用内下载/安装后续迭代。

