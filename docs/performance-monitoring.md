# 性能监控规格

> 适用范围：Flutter App（Android 优先）性能指标采集、监控与告警。

---

## 1. 目标

- 量化用户体验：启动、渲染、滚动、内存、网络。
- 建立性能基线与回归检测。
- 在 CI 与线上持续监控，超阈值告警。

---

## 2. 关键指标与目标（MVP）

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

## 3. 指标采集方案

### 3.1 Flutter 内置

- `SchedulerBinding.instance.addTimingsCallback`：帧耗时。
- `WidgetsBinding.instance.addPostFrameCallback`：首帧时间。
- `dart:developer` Timeline：自定义事件。

### 3.2 平台原生

- Android：`ApplicationStartInfo`（API 24+）、`ActivityManager` 内存。
- 使用 `device_info_plus`、`package_info_plus`。

### 3.3 第三方 APM（可选）

- Firebase Performance Monitoring / Sentry Performance。
- 自建：上报到后端聚合。

---

## 4. 埋点事件

| 事件名 | 字段 | 说明 |
|---|---|---|
| `app_cold_start` | `duration_ms`, `device`, `os` | 冷启动 |
| `screen_view` | `screen_name`, `duration_ms` | 页面渲染 |
| `list_scroll` | `list_name`, `avg_fps`, `jank_rate` | 列表滚动 |
| `api_call` | `path`, `duration_ms`, `status`, `cache_hit` | 网络请求 |
| `memory_snapshot` | `used_mb`, `peak_mb` | 内存快照 |

---

## 5. 采集频率与采样

- 性能事件采样率：生产 10%，Debug 100%。
- 内存快照：每 30s 一次（前台）。
- 帧率：持续采集，聚合上报（每 60s）。

---

## 6. 本地性能面板（Debug）

- 设置页「性能」入口（仅 Debug）：
  - 实时帧率
  - 内存使用
  - 最近 API 耗时
  - 缓存命中率
- 使用 `PerformanceOverlay`（Debug 模式）。

---

## 7. CI 性能门禁

- 集成测试中测量启动时间与首屏渲染，超阈值失败。
- 包体积检查：`flutter build apk` 后检查产物大小。
- 帧率：关键页面滚动测试，断言 jank_rate < 5%。
- 使用 `flutter drive` / `patrol` 进行端到端性能测试。

---

## 8. 告警与仪表盘

- 告警阈值：冷启动 P95 > 2.5s；帧率 < 50fps；内存 > 250MB；崩溃率 > 1%。
- 仪表盘：版本维度、设备维度、网络类型维度。
- 回归检测：新版本性能劣化 > 10% 触发告警。

---

## 9. 优化策略（预留）

- 启动优化：延迟初始化非关键服务、预加载缓存。
- 渲染优化：`const` 构造、`ListView.builder`、图片缓存。
- 内存优化：及时释放大对象、分页加载。
- 网络优化：请求合并、缓存、压缩。

---

## 10. 测试

- 单元：指标计算、采样逻辑。
- 集成：启动时间测量、滚动帧率。
- 压力：长时间运行内存不增长。

---

## 11. 隐私

- 不上报 PII；设备信息仅用于聚合分析。
- 提供开关，默认开启，用户可关闭。
- 遵守隐私政策。
