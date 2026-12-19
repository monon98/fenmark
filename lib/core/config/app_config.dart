/// 全局运行配置。
///
/// 禁止在业务代码里硬编码 Base URL / 超时 / TTL，统一从这里取。
/// Base URL 通过 `--dart-define=API_BASE_URL=...` 注入（见 `docs/project-init-run-build.md` §3.1）。
abstract final class AppConfig {
  /// 应用展示名与版本（与 pubspec.yaml `version` 的 major.minor.patch 对齐）。
  static const String appName = 'Fenmark';
  static const String appVersion = '0.1.0';
  static const String androidPackageName = 'com.monon98.fenmark.fenmark';

  /// 应用内更新：GitHub Release 稳定清单地址与白名单仓库。
  static const String updateRepository = 'monon98/fenmark';
  static const String updateManifestUrl =
      'https://github.com/monon98/fenmark/releases/latest/download/latest.json';

  /// hithink-finance REST API 基址。
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://fuyao.aicubes.cn',
  );

  /// 认证 Header 名（`docs/api-contract.md` §0）。
  static const String apiKeyHeader = 'X-api-key';

  /// 开发期兜底 Key（**仅**本地联调使用，禁止提交真实值）。
  static const String devApiKey = String.fromEnvironment('HITHINK_API_KEY');

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 20);

  /// 网络错误最大重试次数（指数退避，`docs/api-contract.md` §1.5）。
  static const int maxRetries = 3;
  static const Duration retryBaseDelay = Duration(milliseconds: 200);

  /// 限流重试上限。
  static const int maxRateLimitRetries = 2;

  /// 历史/估值批量接口单次最大代码数（契约 ≤10）。
  static const int batchCodeLimit = 10;

  /// 快照批量上限（A 股/指数）：实测 600 个代码成功、650 个返回 HTTP 400
  /// （URL 约 8KB 限制，非业务码）；取 500 留余量。
  static const int snapshotBatchLimit = 500;

  /// 基金快照批量上限（服务端业务上限 100，超出返回 `code=1003`）。
  static const int fundSnapshotBatchLimit = 100;

  /// 搜索接口返回上限。
  static const int searchLimitMax = 50;

  /// 本地数据库版本（`docs/data-model-and-storage.md` §4）。
  static const int dbVersion = 5;

  /// 行情类页面自动刷新间隔（市场 / 自选 / 指数总览 / 成分股 / 详情行情头）。
  static const Duration quoteAutoRefreshInterval = Duration(seconds: 10);

  /// 快讯页自动刷新间隔。
  static const Duration newsAutoRefreshInterval = Duration(seconds: 60);

  /// 行情缓存 TTL：交易时段。
  static const Duration quoteTtlTrading = Duration(seconds: 30);

  /// 行情缓存 TTL：非交易时段。
  static const Duration quoteTtlClosed = Duration(minutes: 5);

  /// 详情页模块的 Provider 保活窗口：滑出屏幕后短时间内再回来，不再重新请求/闪加载。
  static const Duration detailKeepAlive = Duration(minutes: 5);

  /// 日 K 缓存 TTL。
  static const Duration klineTtl = Duration(days: 1);

  /// 资讯缓存 TTL。
  static const Duration newsTtl = Duration(minutes: 10);

  /// 过期缓存保留天数（启动清理）。
  static const int cacheRetentionDays = 30;
}
