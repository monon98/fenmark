# 数据模型与本地存储规格

> 适用范围：Flutter App 本地 SQLite（sqflite）+ 内存缓存；服务端为 hithink-finance REST API。

---

## 1. 设计原则

- 服务端为主数据源，本地为缓存与离线读取。
- 主键统一使用 `thscode`（带交易所后缀）。
- 所有时间戳以毫秒 Unix 时间戳存储（INTEGER）。
- 金额/价格使用 REAL（展示时格式化；计算时注意浮点误差）。
- Schema 变更通过版本化迁移，禁止直接改表。
- Repository 层封装所有 DB 访问，UI 不直接操作数据库。

---

## 2. 核心实体

### 2.1 Instrument（标的）

| 字段 | 类型 | 约束 | 说明 |
|---|---|---|---|
| thscode | TEXT | PK | 完整代码 |
| ticker | TEXT | NOT NULL | 纯代码 |
| name | TEXT | NOT NULL | 展示名称 |
| exchange | TEXT | NULL | SH/SZ/BJ/null |
| asset_type | TEXT | NOT NULL | 资产类型 |
| source_asset_type | TEXT | 可空 | 服务端原始类型（v5；`fund-etf`/`fund-lof`/`fund-otc`/`a-share-index` 等，仅用于展示细分标签） |
| currency | TEXT | NOT NULL | 币种 |
| list_date | TEXT | NULL | yyyy-MM-dd |
| end_date | TEXT | NULL | 合约到期日 |
| last_trade_date | TEXT | NULL | 最后交易日 |
| last_delivery_date | TEXT | NULL | 最后交割日 |
| updated_at | INTEGER | NOT NULL | 本地更新时间 ms |

索引：`idx_instrument_asset_type(asset_type)`、`idx_instrument_name(name)`。

### 2.2 Watchlist（自选列表）

| 字段 | 类型 | 约束 | 说明 |
|---|---|---|---|
| id | INTEGER | PK AUTOINCREMENT | - |
| name | TEXT | NOT NULL | 列表名称 |
| sort_order | INTEGER | NOT NULL DEFAULT 0 | 排序 |
| created_at | INTEGER | NOT NULL | - |
| updated_at | INTEGER | NOT NULL | - |

### 2.3 WatchlistItem（自选明细）

| 字段 | 类型 | 约束 | 说明 |
|---|---|---|---|
| watchlist_id | INTEGER | FK, NOT NULL | 所属列表 |
| thscode | TEXT | FK, NOT NULL | 标的 |
| sort_order | INTEGER | NOT NULL DEFAULT 0 | 排序 |
| added_at | INTEGER | NOT NULL | 加入时间 |
| PRIMARY KEY | (watchlist_id, thscode) | - | - |

索引：`idx_watchlist_item_thscode(thscode)`。

### 2.4 QuoteSnapshot（行情快照缓存）

| 字段 | 类型 | 约束 | 说明 |
|---|---|---|---|
| thscode | TEXT | PK, FK | 标的 |
| timestamp | INTEGER | NULL | 数据就绪时间 ms |
| last_price | REAL | NULL | 最新价 |
| price_change | REAL | NULL | 涨跌额 |
| price_change_ratio_pct | REAL | NULL | 涨跌幅 % |
| open_price | REAL | NULL | 开盘 |
| high_price | REAL | NULL | 最高 |
| low_price | REAL | NULL | 最低 |
| prev_price | REAL | NULL | 前收 |
| volume | REAL | NULL | 成交量 |
| turnover | REAL | NULL | 成交额 |
| cached_at | INTEGER | NOT NULL | 本地缓存时间 ms |
| stale | INTEGER | NOT NULL DEFAULT 0 | 是否过期 |

### 2.5 Kline（K 线缓存）

| 字段 | 类型 | 约束 | 说明 |
|---|---|---|---|
| thscode | TEXT | PK part | 标的 |
| interval | TEXT | PK part | `1d`/`1w`/`1mo` |
| adjust | TEXT | PK part | `none`/`forward`/`backward` |
| date_ms | INTEGER | PK part | K 线日期 ms |
| open_price | REAL | NULL | - |
| high_price | REAL | NULL | - |
| low_price | REAL | NULL | - |
| close_price | REAL | NULL | - |
| volume | REAL | NULL | - |
| turnover | REAL | NULL | - |
| cached_at | INTEGER | NOT NULL | - |

索引：`idx_kline_thscode_interval(thscode, interval, adjust, date_ms)`。

### 2.6 CacheMeta（缓存元数据）

| 字段 | 类型 | 说明 |
|---|---|---|
| cache_key | TEXT PK | 如 `snapshot:600519.SH` |
| last_fetched_at | INTEGER | 最后拉取时间 |
| expires_at | INTEGER | 过期时间 |
| etag | TEXT NULL | 可选 |
| status | TEXT | `fresh` / `stale` / `error` |

### 2.7 AppSetting（偏好设置，非敏感）

| 字段 | 类型 | 说明 |
|---|---|---|
| key | TEXT PK | 如 `theme_mode` |
| value | TEXT | JSON/字符串 |
| updated_at | INTEGER | - |

> API Token 不存于此表，使用 `flutter_secure_storage`。

---

## 3. TTL 与失效策略

| 数据 | TTL（交易时段） | TTL（非交易时段） | 失效触发 |
|---|---|---|---|
| QuoteSnapshot | 30s | 5min | 手动刷新/下拉 |
| Kline（日线） | 1 天 | 1 天 | 新交易日 |
| Instrument | 7 天 | 7 天 | 版本号 |
| News | 10min | 10min | 下拉刷新 |
| CacheMeta.status | — | — | 请求失败置 `stale` |

清理任务：启动时删除 `expires_at < now - 30天` 的缓存行；K 线保留最近 2 年（MVP 可配置）。

---

## 4. 迁移策略

- 数据库版本号：`DB_VERSION` 常量。
- 迁移脚本目录：`lib/core/storage/migrations/`，文件命名 `migration_vN.sql` 或 Dart 函数。
- 升级时按版本号顺序执行，事务包裹；失败回滚并上报。
- 降级不支持；大版本升级可重建并重新同步代码表。

---

## 5. 并发与事务

- 使用单例 `Database` 实例，所有读写通过 Repository。
- 批量写入（如代码表同步）使用 `transaction`。
- UI 读取使用只读查询，避免锁竞争。
- 大量 K 线写入分批（每 500 条一个事务）。

---

## 6. 导出

- 支持导出自选为 CSV 与整库 SQLite 备份。
- 每次导出弹系统保存框（`file_picker.saveFile`）由用户选择目录与文件名：Android `ACTION_CREATE_DOCUMENT`、iOS 系统导出界面、Windows/macOS/Linux 原生另存为；取消静默返回。
- 临时文件先生成在系统临时目录，再读取字节经保存框写入所选位置；Android 文档树路径对外只展示文件名，桌面/iOS 展示路径；Web 不支持导出。
- 截图保存（分享替代）复用同一保存框，PNG 字节经临时文件写入用户选择的位置；个股 / 指数 / 基金详情保存当前页签的整页长图，固定行情头与完整正文在内存中按默认 2 倍密度绘制，长边超过 12000px 时等比缩小，超长正文分段绘制后纵向拼接，单张图不落盘缓存。macOS 不再需要 Downloads entitlement，保留 `com.apple.security.files.user-selected.read-write` 供系统保存框写入。

---

## 7. 测试

- 使用内存数据库（`sqflite_common_ffi`）进行 Repository 单元测试。
- 迁移测试：从旧版本 fixture 升级并断言 schema。
- 并发测试：多线程读写不崩溃。

## 8. 缓存读写流程（Mermaid）

```mermaid
flowchart TD
    A["UI Provider"] --> B["Repository"]
    B --> C{"内存缓存未过期?"}
    C -- "是" --> D["返回数据"]
    C -- "否" --> E{"SQLite 缓存未过期?"}
    E -- "是" --> F["回填内存"]
    F --> D
    E -- "否" --> G["HithinkFinanceClient 请求上游"]
    G --> H["写入 SQLite + 内存"]
    H --> D
```
