# 可观测性规格

> 适用范围：Flutter App（Android 优先）日志、崩溃上报、性能埋点、网络追踪与 request_id 关联。

---

## 1. 目标

- 快速定位线上问题（崩溃、ANR、网络失败）。
- 关联客户端日志与服务端 request_id。
- 监控关键性能指标（启动、帧率、内存、包体积）。
- 保障隐私：不上报 PII / Token。

---

## 2. 日志体系

### 2.1 日志分级

| 级别 | 用途 | 生产默认 |
|---|---|---|
| VERBOSE | 超细粒度调试 | 关闭 |
| DEBUG | 开发调试 | 关闭 |
| INFO | 关键业务流程 | 开启（采样） |
| WARN | 可恢复异常 | 开启 |
| ERROR | 失败/崩溃 | 开启 |

### 2.2 日志格式（结构化）

```json
{
  "ts": "2026-12-03T17:46:07+08:00",
  "level": "INFO",
  "tag": "QuoteRepository",
  "message": "snapshot fetched",
  "request_id": "7e25804be878464ba420037155f041e6",
  "duration_ms": 312,
  "thscode": "600519.SH",
  "extra": {}
}
```

- 使用 JSON Lines 写入本地滚动日志文件（Debug/Profile）。
- 生产环境仅上报 ERROR/WARN 到远端，INFO 本地保留最近 7 天。

### 2.3 必须记录的事件

- App 启动/前后台切换
- 路由导航（页面名）
- API 请求开始/结束（路径、耗时、状态码、request_id、业务 code）
- 缓存命中/未命中/过期
- Token 保存/清除/测试连接（不含 Token）
- 更新检查
- 崩溃/未捕获异常

### 2.4 严禁记录的内容

- API Token（明文或部分）
- 用户输入的搜索关键词中的 PII（可哈希）
- 完整响应体（可能含敏感信息）；仅记录摘要与 request_id

---

## 3. 崩溃与异常上报

### 3.1 捕获范围

- Flutter 框架异常（`FlutterError.onError`）
- Dart 未捕获异常（`PlatformDispatcher.instance.onError`）
- Isolate 错误
- Android 原生崩溃（通过插件）

### 3.2 上报内容

- 堆栈、异常类型、消息
- App 版本、build、Flutter 版本
- 设备型号、OS 版本、内存
- request_id（若在请求上下文中）
- 面包屑（最近 20 条日志）

### 3.3 隐私处理

- 上报前移除 Token、用户文件路径中的用户名、定位信息。
- 用户可关闭崩溃上报（设置页开关），默认开启。

---

## 4. 性能埋点

### 4.1 关键指标

| 指标 | 目标（MVP） | 测量方式 |
|---|---|---|
| 冷启动时间 | ≤ 2s | `WidgetsBinding.instance.addPostFrameCallback` |
| 首屏渲染 | ≤ 1.5s | 首个页面 `build` 完成 |
| 列表滚动帧率 | ≥ 55 fps | `SchedulerBinding` frame timings |
| 内存占用 | ≤ 200MB | `ProcessInfo` / 平台 API |
| 包体积（APK） | ≤ 30MB | 构建产物 |

### 4.2 埋点事件

- `app_start`、`first_frame`、`screen_view`、`api_call`、`cache_hit`
- 每个事件附带 `duration_ms`、`success`、`error_code`

---

## 5. 网络追踪

### 5.1 Dio 拦截器

- 请求拦截：记录开始时间、URL、方法、request_id（若响应返回）。
- 响应拦截：记录耗时、状态码、业务 code、request_id。
- 错误拦截：记录异常类型、耗时、request_id。

### 5.2 request_id 关联

- 服务端响应包含 `request_id`。
- 客户端将 `request_id` 写入日志与崩溃面包屑。
- 用户反馈问题时，可提供 request_id 供服务端排查。

### 5.3 采样

- 生产环境网络日志采样率 10%（可配置），ERROR 全量上报。
- Debug 环境 100%。

---

## 6. 本地日志存储

- 目录：应用文档目录 `/logs/`
- 文件：`app-YYYY-MM-DD.log`（JSON Lines）
- 滚动：保留最近 7 天或 50MB
- 导出：设置页提供「导出日志」（分享文件），用于问题排查

---

## 7. 设置页集成

- 「诊断信息」入口：显示 App 版本、build、最后 request_id、日志大小。
- 「导出日志」按钮。
- 「崩溃上报开关」。
- 「性能数据上报开关」。

---

## 8. 实现建议（Riverpod + Dio）

```dart
@riverpod
Logger logger(Ref ref) => Logger(
  printer: PrettyPrinter(),
  output: MultiOutput([ConsoleOutput(), FileOutput()]),
);

@riverpod
Dio dio(Ref ref) {
  final dio = Dio(BaseOptions(baseUrl: apiBaseUrl));
  dio.interceptors.add(LogInterceptor(
    request: kDebugMode,
    requestBody: false,
    responseBody: false,
  ));
  dio.interceptors.add(RequestIdInterceptor(ref.read(loggerProvider)));
  return dio;
}
```

- `RequestIdInterceptor`：记录开始时间；响应/错误时读取 `request_id` 并写日志。

---

## 9. 隐私与合规

- 崩溃上报与性能埋点需在隐私政策中说明。
- 提供开关，默认开启，用户可关闭。
- 不上报 PII；request_id 不含用户信息。
- 遵守 GDPR/个保法：数据最小化、可删除。

---

## 10. 测试

- 单元：日志格式化、敏感字段过滤。
- Mock：Dio 拦截器记录 request_id。
- Widget：设置页开关与导出。
- 集成：崩溃上报端到端（测试环境）。

---

## 11. 运维与告警

- 崩溃率阈值：> 1% 触发告警。
- ANR 率阈值：> 0.5% 触发告警。
- API 错误率：按 request_id 聚合，> 5% 触发告警。
- 仪表盘：崩溃趋势、版本分布、设备分布、API 耗时 P95。
