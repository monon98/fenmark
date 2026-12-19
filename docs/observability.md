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

> 真机 DevTools 采样步骤、启动 trace 字段与结果记录模板见 [testing-plan.md §6.2–§6.6](testing-plan.md)。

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
// 本项目不使用业务代码生成：provider 手写（无 @riverpod 注解）；仅 l10n 由 flutter gen-l10n 生成。
final loggerProvider = Provider<Logger>((ref) => Logger(
      printer: PrettyPrinter(),
      output: MultiOutput([ConsoleOutput(), FileOutput()]),
    ));

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
  dio.interceptors.add(LogInterceptor(
    request: kDebugMode,
    requestBody: false,
    responseBody: false,
  ));
  dio.interceptors.add(RequestIdInterceptor(ref.read(loggerProvider)));
  return dio;
});
```

```mermaid
flowchart LR
    R["请求开始"] --> I["RequestIdInterceptor 记 request_id / 耗时"]
    I --> C["Dio 发出"]
    C -->|"成功"| L["info：状态码 + 耗时"]
    C -->|"失败"| E["error：状态码 + 错误码 + request_id"]
    L --> F["本地日志 / 调试面板"]
    E --> F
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

---

## 12. 性能监控（并入）

> 适用范围：Flutter App（Android 优先）性能指标采集、监控与告警。

---

### 12.1 目标

- 量化用户体验：启动、渲染、滚动、内存、网络。
- 建立性能基线与回归检测。
- 在 CI 与线上持续监控，超阈值告警。

---

### 12.2 关键指标与目标（MVP）

| 指标 | 目标 | 测量 |
|---|---|---|
| 冷启动时间（Cold Start） | ≤ 2.0s | `WidgetsBinding` first frame |
| 热启动时间（Warm Start） | ≤ 1.0s | 进程存活时启动 |
| 首屏渲染（Time to First Frame） | ≤ 1.5s | 首页 first frame |
| 列表滚动帧率 | ≥ 55 fps | Frame timings |
| 帧丢失率（Jank） | ≤ 5% | 超 16ms 帧比例 |
| 内存占用（峰值） | ≤ 200MB | 平台 API |
| 内存泄漏 | 无持续增长 | Profile 模式 |
| 包体积（APK） | ≤ 30MB | 构建产物 |
| API P95 耗时 | ≤ 1s | Dio 拦截器 |
| 缓存命中率 | ≥ 80% | Repository 统计 |

---

### 12.3 指标采集方案

#### 12.3.1 Flutter 内置

- `SchedulerBinding.instance.addTimingsCallback`：帧耗时。
- `WidgetsBinding.instance.addPostFrameCallback`：首帧时间。
- `dart:developer` Timeline：自定义事件。

#### 12.3.2 平台原生

- Android：`ApplicationStartInfo`（API 24+）、`ActivityManager` 内存。
- 当前版本号由原生通道获取（`lib/core/update/app_version.dart`）；如需设备信息再引入 `device_info_plus`。

#### 12.3.3 第三方 APM（可选）

- Firebase Performance Monitoring / Sentry Performance。
- 自建：上报到后端聚合。

---

### 12.4 埋点事件

| 事件名 | 字段 | 说明 |
|---|---|---|
| `app_cold_start` | `duration_ms`, `device`, `os` | 冷启动 |
| `screen_view` | `screen_name`, `duration_ms` | 页面渲染 |
| `list_scroll` | `list_name`, `avg_fps`, `jank_rate` | 列表滚动 |
| `api_call` | `path`, `duration_ms`, `status`, `cache_hit` | 网络请求 |
| `memory_snapshot` | `used_mb`, `peak_mb` | 内存快照 |

---

### 12.5 采集频率与采样

- 性能事件采样率：生产 10%，Debug 100%。
- 内存快照：每 30s 一次（前台）。
- 帧率：持续采集，聚合上报（每 60s）。

---

### 12.6 本地性能面板（Debug）

- 设置页「性能」入口（仅 Debug）：
  - 实时帧率
  - 内存使用
  - 最近 API 耗时
  - 缓存命中率
- 使用 `PerformanceOverlay`（Debug 模式）。

---

### 12.7 CI 性能门禁

- 集成测试中测量启动时间与首屏渲染，超阈值失败。
- 包体积检查：`flutter build apk` 后检查产物大小。
- 帧率：关键页面滚动测试，断言 jank_rate < 5%。
- 使用 `flutter drive` / `patrol` 进行端到端性能测试。

---

### 12.8 告警与仪表盘

- 告警阈值：冷启动 P95 > 2.5s；帧率 < 50fps；内存 > 250MB；崩溃率 > 1%。
- 仪表盘：版本维度、设备维度、网络类型维度。
- 回归检测：新版本性能劣化 > 10% 触发告警。

---

### 12.9 优化策略（预留）

- 启动优化：延迟初始化非关键服务、预加载缓存。
- 渲染优化：`const` 构造、`ListView.builder`、图片缓存。
- 内存优化：及时释放大对象、分页加载。
- 网络优化：请求合并、缓存、压缩。

---

### 12.10 测试

- 单元：指标计算、采样逻辑。
- 集成：启动时间测量、滚动帧率。
- 压力：长时间运行内存不增长。

---

### 12.11 隐私

- 不上报 PII；设备信息仅用于聚合分析。
- 提供开关，默认开启，用户可关闭。
- 遵守隐私政策。

## 13. 日志与上报流程（Mermaid）

```mermaid
flowchart TD
    A["页面 / 请求事件"] --> B{"日志级别"}
    B -- "debug / info" --> C["本地日志缓冲"]
    B -- "warn / error" --> D["脱敏：去掉 Key、Token、完整持仓金额"]
    D --> C
    C --> E["文件轮转 + 设置页调试入口"]
    D --> F["错误聚合 / 上报通道（预留，未接入）"]
```
