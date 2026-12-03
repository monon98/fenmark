# 开发架构规格（Android-First）

> 本规格在产品/UI 规格基础上，定义 Flutter 工程的模块边界、依赖注入、数据流、API 集成、缓存、错误处理、测试钩子与发布结构。所有实现必须可验证、可回滚、可扩展。

---

## 1. 工程结构

### 1.1 仓库布局（推荐）

```text
financial_app/
  apps/
    mobile/                 # Android/iOS 入口
    web/                    # Web 入口（后续）
  packages/
    core/                   # 配置、网络、存储、平台抽象
    features/
      search/
      market/
      instrument_detail/
      watchlist/
      portfolio/
      fund/
      news/
      export/
      settings/
    ui/                     # 设计 Token 与通用组件
  tooling/
    scripts/
  docs/
```

### 1.2 模块依赖规则
- `apps/*` → `packages/*`
- `features/*` → `core` + `ui`
- `features/*` 之间禁止直接依赖，通过 `core` 的路由/事件
- `ui` 不依赖业务

---

## 2. 技术栈与版本

| 类别 | 选型 | 版本策略 |
| --- | --- | --- |
| Flutter | 3.x | 锁定 minor |
| Dart | 3.x | 锁定 minor |
| 状态管理 | Riverpod 2.x | 锁定 |
| 路由 | go_router | 锁定 |
| HTTP | dio | 锁定 |
| JSON | freezed + json_serializable | 锁定 |
| 本地 DB | Drift (SQLite) | 锁定 |
| 图表 | fl_chart | 锁定 |
| 安全存储 | flutter_secure_storage | 锁定 |
| 文件 | path_provider + file_picker | 锁定 |

---

## 3. 模块边界与职责

### 3.1 core
- `config/`：环境配置、功能开关
- `network/`：HTTP 客户端、拦截器、重试
- `storage/`：Drift DB、缓存、文件
- `platform/`：平台服务抽象
- `utils/`：日志、格式化、错误

### 3.2 features
每个 feature 包含：
- `data/`：Repository、DataSource、DTO
- `domain/`：UseCase、Entity、Repository 接口
- `presentation/`：Page、Widget、Controller

### 3.3 ui
- `tokens/`：AppPalette、AppSpacing、AppRadius、AppMotion、AppShadow
- `components/`：通用组件

---

## 4. 依赖注入（Riverpod）

### 4.1 Provider 层级
- `Provider`：无状态服务（Client、DB）
- `AsyncNotifier`：异步业务状态
- `StateNotifier`：同步业务状态

### 4.2 作用域
- App 级：Client、DB、Cache
- Feature 级：Repository、UseCase
- Page 级：Controller

### 4.3 测试覆盖
- Provider 可 override
- 使用 `ProviderContainer` 单元测试

---

## 5. 数据层架构

### 5.1 Repository 模式
```dart
abstract class InstrumentRepository {
  Future<Instrument> getById(String thscode);
  Future<List<Instrument>> search(String query);
}

class InstrumentRepositoryImpl implements InstrumentRepository {
  final InstrumentRemoteDataSource remote;
  final InstrumentLocalDataSource local;
  final CachePolicy cachePolicy;
}
```

### 5.2 DataSource
- `RemoteDataSource`：hithink-finance REST
- `LocalDataSource`：Drift + 文件

### 5.3 缓存策略
- Cache-First：先读缓存，再刷新
- Network-First：关键数据优先网络
- Stale-While-Revalidate：展示缓存并后台刷新

---

## 6. API 集成架构

### 6.1 Client
- `HithinkFinanceClient`（dio）
- 拦截器：认证、日志、重试
- 统一业务信封校验

### 6.2 认证
- `ApiKeyProvider`：安全存储
- `AuthInterceptor`：注入 Key
- 不写日志

### 6.3 错误模型
```dart
sealed class AppError {
  NetworkError
  AuthError
  RateLimitError
  BusinessError(code, message)
  UnknownError
}
```

### 6.4 重试策略
- 网络错误：指数退避（最多 3 次）
- 限流：读取 Retry-After
- 业务错误：不重试

---

## 7. 本地存储架构

### 7.1 Drift Schema
- 表：instruments, quotes_cache, kline_cache, watchlist, portfolios, export_tasks
- 索引：thscode, timestamp
- 迁移：版本化

### 7.2 文件存储
- 导出目录：App documents
- 缓存目录：App cache
- 清理策略：LRU + 时间

### 7.3 安全存储
- API Key：flutter_secure_storage
- 用户偏好：shared_preferences

---

## 8. 数据流（以 K 线为例）

1. UI 调用 `GetKLinesUseCase`
2. UseCase 调用 Repository
3. Repository 检查缓存
4. 缓存有效 → 返回
5. 缓存无效 → RemoteDataSource 请求
6. 校验业务信封
7. 写入缓存
8. 返回领域模型
9. UI 更新

---

## 9. 错误处理与恢复

### 9.1 分层
- Network → 重试/缓存
- Auth → 引导配置
- RateLimit → 退避
- Business → 提示
- Unknown → 日志 + 友好提示

### 9.2 离线降级
- 无网络 → 读缓存
- 缓存过期 → 提示“数据可能过时”

---

## 10. 测试架构

### 10.1 测试分层
- 单元：UseCase、Repository、Parser
- Widget：页面与组件
- 集成：端到端流程

### 10.2 Mock 策略
- HTTP：Mocktail
- DB：in-memory SQLite
- Provider：override

### 10.3 测试数据
- 固定 JSON fixture
- Golden tests（可选）

---

## 11. 构建与发布

### 11.1 环境
- dev / staging / prod
- 环境变量注入

### 11.2 Android
- minSdk 31
- targetSdk 最新
- 签名配置

### 11.3 CI
- analyze
- test
- build

---

## 12. 可观测性

### 12.1 日志
- 结构化日志
- 脱敏

### 12.2 崩溃
- Crashlytics（可选）

### 12.3 埋点
- 关键事件

---

## 13. 扩展性

- 新增 feature：创建目录 + 注册路由
- 新增 API：扩展 Client + Repository
- 新增平台：实现 PlatformService

---

## 14. 风险与缓解

| 风险 | 缓解 |
| --- | --- |
| 代码生成复杂 | 锁定版本 |
| DB 迁移 | 版本化 |
| API 变更 | 契约测试 |

---

## 15. 下一步

1. 确认工程结构
2. 初始化 Flutter 项目
3. 实现 core 模块
4. 实现 search + market + watchlist
5. 建立 CI
