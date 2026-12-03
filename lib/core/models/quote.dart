import 'json_utils.dart';

/// A 股行情快照（`docs/api-contract.md` §3.1 `PriceSnapshotItem`）。
///
/// 手写模型而非 freezed：本仓库在沙箱内无法运行 build_runner（见
/// `docs/development-plan.md` §7），手写可保证 `dart analyze` 直接可用。
class Quote {
  const Quote({
    required this.thscode,
    this.ticker,
    this.timestamp,
    this.lastPrice,
    this.priceChange,
    this.priceChangeRatioPct,
    this.openPrice,
    this.highPrice,
    this.lowPrice,
    this.prevPrice,
    this.volume,
    this.turnover,
    this.cachedAt,
    this.stale = false,
  });

  factory Quote.fromJson(Map<String, dynamic> json) => Quote(
    thscode: asString(json['thscode']) ?? '',
    ticker: asString(json['ticker']),
    timestamp: asInt(json['timestamp']),
    lastPrice: asDouble(json['last_price']),
    priceChange: asDouble(json['price_change']),
    priceChangeRatioPct: asDouble(json['price_change_ratio_pct']),
    openPrice: asDouble(json['open_price']),
    highPrice: asDouble(json['high_price']),
    lowPrice: asDouble(json['low_price']),
    prevPrice: asDouble(json['prev_price']),
    volume: asDouble(json['volume']),
    turnover: asDouble(json['turnover']),
    cachedAt: asInt(json['cached_at']),
    stale: asBool(json['stale']),
  );

  /// 完整 thscode，如 `600519.SH`。
  final String thscode;

  /// 纯代码，如 `600519`。
  final String? ticker;

  /// 数据就绪时间（毫秒 Unix 时间戳，来自 `data.timestamp`）。
  final int? timestamp;

  final double? lastPrice;
  final double? priceChange;

  /// 涨跌幅百分比数值（`1.74` 表示 +1.74%）。
  final double? priceChangeRatioPct;
  final double? openPrice;
  final double? highPrice;
  final double? lowPrice;
  final double? prevPrice;
  final double? volume;
  final double? turnover;

  /// 本地缓存时间（毫秒），仅本地写入时使用。
  final int? cachedAt;

  /// 数据是否已被判定为过期（展示"数据可能过时"提示）。
  final bool stale;

  /// 交易日时间；服务端未返回时为 `null`。
  DateTime? get asOf => timestamp == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(timestamp!);

  bool get isUp => (priceChange ?? 0) > 0;

  bool get isDown => (priceChange ?? 0) < 0;

  Quote copyWith({
    String? thscode,
    String? ticker,
    int? timestamp,
    double? lastPrice,
    double? priceChange,
    double? priceChangeRatioPct,
    double? openPrice,
    double? highPrice,
    double? lowPrice,
    double? prevPrice,
    double? volume,
    double? turnover,
    int? cachedAt,
    bool? stale,
  }) => Quote(
    thscode: thscode ?? this.thscode,
    ticker: ticker ?? this.ticker,
    timestamp: timestamp ?? this.timestamp,
    lastPrice: lastPrice ?? this.lastPrice,
    priceChange: priceChange ?? this.priceChange,
    priceChangeRatioPct: priceChangeRatioPct ?? this.priceChangeRatioPct,
    openPrice: openPrice ?? this.openPrice,
    highPrice: highPrice ?? this.highPrice,
    lowPrice: lowPrice ?? this.lowPrice,
    prevPrice: prevPrice ?? this.prevPrice,
    volume: volume ?? this.volume,
    turnover: turnover ?? this.turnover,
    cachedAt: cachedAt ?? this.cachedAt,
    stale: stale ?? this.stale,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'thscode': thscode,
    'ticker': ticker,
    'timestamp': timestamp,
    'last_price': lastPrice,
    'price_change': priceChange,
    'price_change_ratio_pct': priceChangeRatioPct,
    'open_price': openPrice,
    'high_price': highPrice,
    'low_price': lowPrice,
    'prev_price': prevPrice,
    'volume': volume,
    'turnover': turnover,
    'cached_at': cachedAt,
    'stale': stale,
  };

  @override
  String toString() =>
      'Quote($thscode, last=$lastPrice, chg=$priceChangeRatioPct%)';
}
