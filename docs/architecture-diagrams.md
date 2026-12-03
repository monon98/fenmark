# 代码架构与 UI 架构流程图

> 使用 Mermaid 绘制，可在支持 Mermaid 的 Markdown 预览器中渲染。

---

## 1. 系统上下文

```mermaid
flowchart LR
    User[用户] --> App[Flutter App]
    App --> API[同花顺 hithink-finance REST API]
    App --> LocalDB[(SQLite 本地缓存)]
    App --> Secure[Secure Storage\nAPI Token]
    App --> Store[应用商店/更新服务]
```

---

## 2. 代码分层架构

```mermaid
flowchart TB
    subgraph Presentation[表现层 Presentation]
        Pages[Pages / Widgets]
        Controllers[Riverpod Controllers]
    end
    subgraph Domain[领域层 Domain]
        Entities[Entities]
        UseCases[Use Cases]
        RepoIf[Repository Interfaces]
    end
    subgraph Data[数据层 Data]
        RepoImpl[Repository Impl]
        Remote[Remote DataSource\nDio]
        Local[Local DataSource\nSQLite]
        Mappers[Mappers DTO↔Entity]
    end
    subgraph Core[基础设施 Core]
        Network[Network Client]
        Storage[Storage / Secure]
        Logger[Logger / Telemetry]
    end

    Pages --> Controllers
    Controllers --> UseCases
    UseCases --> RepoIf
    RepoImpl --> RepoIf
    RepoImpl --> Remote
    RepoImpl --> Local
    Remote --> Network
    Local --> Storage
    Controllers --> Logger
```

---

## 3. 功能模块依赖

```mermaid
flowchart LR
    App[app/] --> Core[core/]
    App --> Features[features/]
    Features --> Market[market/]
    Features --> StockDetail[stock_detail/]
    Features --> Watchlist[watchlist/]
    Features --> Settings[settings/]
    Features --> Shared[shared/]
    Market --> Core
    StockDetail --> Core
    Watchlist --> Core
    Settings --> Core
    Shared --> Core
```

---

## 4. 数据请求与缓存流程

```mermaid
sequenceDiagram
    participant UI as UI (Widget)
    participant C as Controller (Riverpod)
    participant R as Repository
    participant L as Local DataSource
    participant Rem as Remote DataSource
    participant API as hithink-finance API

    UI->>C: 请求数据
    C->>R: getQuote(thscode)
    R->>L: 读取缓存
    alt 缓存有效
        L-->>R: 返回缓存
        R-->>C: Entity
        C-->>UI: 渲染
    else 缓存过期/缺失
        R->>Rem: fetchQuote
        Rem->>API: GET /prices/snapshot
        API-->>Rem: ApiResponse
        Rem-->>R: DTO
        R->>L: 写入缓存
        R-->>C: Entity
        C-->>UI: 渲染
    end
```

---

## 5. Riverpod Provider 图

```mermaid
flowchart TB
    ApiClient[apiClientProvider] --> QuoteRepo[quoteRepositoryProvider]
    Database[databaseProvider] --> QuoteRepo
    SecureStorage[secureStorageProvider] --> TokenCtrl[apiTokenControllerProvider]
    QuoteRepo --> MarketCtrl[marketControllerProvider]
    QuoteRepo --> StockCtrl[stockDetailControllerProvider]
    WatchlistRepo[watchlistRepositoryProvider] --> WatchlistCtrl[watchlistControllerProvider]
    SettingsRepo[settingsRepositoryProvider] --> ThemeCtrl[themeModeProvider]
    TokenCtrl --> MarketCtrl
```

---

## 6. UI 导航与页面结构

```mermaid
flowchart TD
    Root[MaterialApp.router] --> Onboard[/onboarding]
    Root --> Shell[ShellRoute 底部导航]
    Shell --> Market[/market]
    Shell --> Watchlist[/watchlist]
    Shell --> Settings[/settings]
    Market --> Search[/search]
    Market --> StockDetail[/stock/:thscode]
    StockDetail --> Kline[/stock/:thscode/kline]
    Settings --> Token[/settings/token]
    Settings --> Update[检查更新]
```

---

## 7. 离线与错误处理流程

```mermaid
flowchart TD
    Start[请求数据] --> Network{网络可用?}
    Network -- 是 --> Fetch[调用 API]
    Fetch --> Success{code==0?}
    Success -- 是 --> Cache[更新缓存] --> Render[渲染数据]
    Success -- 否 --> BizErr[业务错误] --> ShowErr[错误页/Toast]
    Network -- 否 --> CacheRead[读取缓存]
    CacheRead --> HasCache{有缓存?}
    HasCache -- 是 --> Stale[标记 stale] --> RenderCache[渲染缓存+离线提示]
    HasCache -- 否 --> Empty[空态/错误页]
```

---

## 8. 构建与发布流程

```mermaid
flowchart LR
    Code[代码提交] --> CI[CI: analyze + test]
    CI --> Build[flutter build apk/aab]
    Build --> Sign[签名]
    Sign --> Artifact[产物]
    Artifact --> Store[应用商店]
    Artifact --> SelfHost[自建更新服务]
```

---

## 9. 设置页与 Token 流程

```mermaid
sequenceDiagram
    participant U as 用户
    participant S as 设置页
    participant SS as Secure Storage
    participant Dio as Dio Client

    U->>S: 输入 Token
    S->>S: 校验
    S->>SS: 保存 Token
    SS-->>S: 成功
    S->>Dio: 更新 Header
    U->>S: 测试连接
    S->>Dio: GET /meta/tickers/search
    Dio-->>S: 结果
    S-->>U: 成功/失败提示
```

---

## 10. 更新检查流程

```mermaid
flowchart TD
    Trigger[手动/自动触发] --> Check[请求更新接口]
    Check --> Result{有新版本?}
    Result -- 否 --> Latest[提示已是最新]
    Result -- 是 --> Force{强制更新?}
    Force -- 是 --> Block[全屏阻断页]
    Force -- 否 --> Dialog[更新对话框]
    Dialog --> Download[下载 APK]
    Download --> Verify[SHA-256 校验]
    Verify --> Install[调起安装器]
```
