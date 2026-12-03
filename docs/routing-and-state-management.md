# 路由与状态管理规格

> 适用范围：Flutter App（go_router + Riverpod 2.x）。

---

## 1. 路由设计（go_router）

### 1.1 路由表

| 路径 | 页面 | 说明 |
|---|---|---|
| `/onboarding` | OnboardingPage | 首次配置 Token |
| `/` | ShellRoute（底部导航） | 主框架 |
| `/market` | MarketPage | 首页/市场 |
| `/search` | SearchPage | 搜索 |
| `/stock/:thscode` | StockDetailPage | 个股详情 |
| `/stock/:thscode/kline` | KlineFullScreenPage | K 线全屏 |
| `/watchlist` | WatchlistPage | 自选 |
| `/settings` | SettingsPage | 设置 |
| `/settings/token` | ApiTokenPage | Token 管理 |

### 1.2 ShellRoute 底部导航

底部 Tab：市场 / 自选 / 设置（MVP 3 个）；后续可扩展资讯/基金。

### 1.3 路由守卫

- `redirect`：若 `apiTokenProvider` 为空且目标非 `/onboarding`，重定向到 `/onboarding`。
- Token 配置成功后重定向回原目标或 `/market`。
- 深链：`financialapp://stock/600519.SH` → `/stock/600519.SH`。

### 1.4 错误页

- 404：`ErrorPage` + 返回首页按钮。
- 路由参数非法：显示错误并返回。

---

## 2. 状态管理（Riverpod）

### 2.1 Provider 分层

| 层 | Provider 示例 | 说明 |
|---|---|---|
| 基础设施 | `apiClientProvider`, `databaseProvider`, `secureStorageProvider` | 单例 |
| Repository | `instrumentRepositoryProvider`, `quoteRepositoryProvider`, `watchlistRepositoryProvider` | 依赖基础设施 |
| 用例/服务 | `marketServiceProvider` | 可选 |
| UI 状态 | `marketControllerProvider`, `stockDetailControllerProvider` | AsyncNotifier |
| 偏好 | `themeModeProvider`, `apiTokenProvider` | StateNotifier/AsyncNotifier |

### 2.2 数据流

```
UI (ConsumerWidget)
  -> Controller (AsyncNotifier)
    -> Repository
      -> Remote DataSource (Dio) / Local DataSource (SQLite)
    -> State (AsyncValue)
  -> UI rebuild
```

### 2.3 错误传播

- Repository 抛出 Domain Exception（`NetworkException` 等）。
- Controller 捕获并写入 `AsyncValue.error`。
- UI 根据 `AsyncValue` 渲染 loading/error/data。

### 2.4 刷新策略

- `ref.invalidate(provider)` 触发重新拉取。
- 下拉刷新调用 Controller.refresh()。
- 定时刷新使用 `Timer` + `ref.onDispose` 清理。

---

## 3. 导航与状态保持

- 使用 `IndexedStack` 保持底部 Tab 状态。
- 详情页返回时保持滚动位置（`ScrollController` + `AutomaticKeepAliveClientMixin`）。
- 深链打开详情页时，返回栈包含市场页。

---

## 4. 代码生成

- Riverpod 使用 `@riverpod` 注解 + `build_runner`。
- Freezed 用于不可变状态类。
- 路由使用 `go_router` 的声明式配置，不生成代码（MVP）。

---

## 5. 测试

- 路由测试：`go_router` 的 `RouterConfig` 在 Widget 测试中注入。
- Provider 测试：使用 `ProviderContainer` + override。
- 导航守卫测试：模拟无 Token 状态，断言重定向。
