import 'json_utils.dart';

/// K 线周期（`docs/api-contract.md` §1.4：单标的仅 `1d`，批量支持 `1d/1w/1mo`）。
enum KlineInterval {
  day('1d', '日K'),
  week('1w', '周K'),
  month('1mo', '月K');

  const KlineInterval(this.wire, this.label);

  final String wire;
  final String label;

  static KlineInterval fromWire(String? value) => KlineInterval.values
      .firstWhere((e) => e.wire == value, orElse: () => KlineInterval.day);
}

/// 复权方式，A 股历史默认前复权。
enum AdjustType {
  none('none', '不复权'),
  forward('forward', '前复权'),
  backward('backward', '后复权');

  const AdjustType(this.wire, this.label);

  final String wire;
  final String label;

  static AdjustType fromWire(String? value) => AdjustType.values.firstWhere(
    (e) => e.wire == value,
    orElse: () => AdjustType.forward,
  );
}

/// 一根 K 线（`docs/data-model-and-storage.md` §2.5）。
class Kline {
  const Kline({
    required this.thscode,
    required this.dateMs,
    this.interval = KlineInterval.day,
    this.adjust = AdjustType.forward,
    this.openPrice,
    this.highPrice,
    this.lowPrice,
    this.closePrice,
    this.volume,
    this.turnover,
    this.cachedAt,
  });

  factory Kline.fromJson(Map<String, dynamic> json) => Kline(
    thscode: asString(json['thscode']) ?? '',
    interval: KlineInterval.fromWire(asString(json['interval'])),
    adjust: AdjustType.fromWire(asString(json['adjust'])),
    dateMs: asInt(json['date_ms']) ?? 0,
    openPrice: asDouble(json['open_price']),
    highPrice: asDouble(json['high_price']),
    lowPrice: asDouble(json['low_price']),
    closePrice: asDouble(json['close_price']),
    volume: asDouble(json['volume']),
    turnover: asDouble(json['turnover']),
    cachedAt: asInt(json['cached_at']),
  );

  final String thscode;
  final KlineInterval interval;
  final AdjustType adjust;

  /// 该根 K 线的日期，毫秒 Unix 时间戳（服务端字段 `date_ms`）。
  final int dateMs;
  final double? openPrice;
  final double? highPrice;
  final double? lowPrice;
  final double? closePrice;
  final double? volume;
  final double? turnover;

  /// 本地缓存时间（毫秒）。
  final int? cachedAt;

  DateTime get date => DateTime.fromMillisecondsSinceEpoch(dateMs);

  /// 涨跌方向（相对开盘价，用于 K 线着色）。
  bool get isUp => (closePrice ?? 0) >= (openPrice ?? 0);

  Kline copyWith({
    String? thscode,
    KlineInterval? interval,
    AdjustType? adjust,
    int? dateMs,
    double? openPrice,
    double? highPrice,
    double? lowPrice,
    double? closePrice,
    double? volume,
    double? turnover,
    int? cachedAt,
  }) => Kline(
    thscode: thscode ?? this.thscode,
    interval: interval ?? this.interval,
    adjust: adjust ?? this.adjust,
    dateMs: dateMs ?? this.dateMs,
    openPrice: openPrice ?? this.openPrice,
    highPrice: highPrice ?? this.highPrice,
    lowPrice: lowPrice ?? this.lowPrice,
    closePrice: closePrice ?? this.closePrice,
    volume: volume ?? this.volume,
    turnover: turnover ?? this.turnover,
    cachedAt: cachedAt ?? this.cachedAt,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'thscode': thscode,
    'interval': interval.wire,
    'adjust': adjust.wire,
    'date_ms': dateMs,
    'open_price': openPrice,
    'high_price': highPrice,
    'low_price': lowPrice,
    'close_price': closePrice,
    'volume': volume,
    'turnover': turnover,
    'cached_at': cachedAt,
  };

  @override
  String toString() => 'Kline($thscode ${interval.wire} close=$closePrice)';
}
