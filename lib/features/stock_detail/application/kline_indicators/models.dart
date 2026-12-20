/// K 线指标的统一结果模型（与 Flutter / 主题无关）。
library;

/// 指标唯一标识。SQL / JSON 中一律使用枚举名。
enum IndicatorId {
  ma,
  ema,
  boll,
  macd,
  kdj,
  rsi,
  wr,
  atr,
  obv,
  dmi,
  cci,
  bias,
  roc,
  trix,
  psy,
  vol;

  /// 主图叠加指标（互斥单选）。
  bool get isOverlay => this == ma || this == ema || this == boll;

  /// 副图指标。
  bool get isPane => this == vol || !isOverlay;
}

/// 序列绘制方式。
enum IndicatorSeriesKind { line, histogram }

/// 柱体着色的声明式规则。
enum IndicatorBarColor { none, sign, priceDirection }

/// 副图纵轴量程策略。
enum IndicatorRangeMode {
  /// 按窗口内实际值自动扩展。
  auto,

  /// 自动扩展，且零轴始终在量程内。
  zeroIncluded,

  /// 自动扩展，下界不小于 0。
  nonNegative,

  /// 固定 0–100。
  fixedZeroHundred,

  /// 至少覆盖 0–100，并容纳越界值（KDJ 的 J）。
  expandedZeroHundred,
}

/// 一条指标序列，与输入 bars 等长。
class IndicatorSeries {
  const IndicatorSeries({
    required this.key,
    required this.label,
    required this.values,
    this.kind = IndicatorSeriesKind.line,
    this.colorRole = -1,
    this.barColor = IndicatorBarColor.none,
  });

  /// 稳定键（如 `dif` / `k` / `ma5`），用于取值与测试。
  final String key;

  /// 图例缩写（如 `MA5`、`DIF`）。
  final String label;
  final List<double?> values;
  final IndicatorSeriesKind kind;

  /// `-1` 表示 `AppPalette.brand`，其余取 `chartSeries[colorRole % 4]`。
  final int colorRole;
  final IndicatorBarColor barColor;
}

/// 一个指标的完整计算结果。
class IndicatorResult {
  const IndicatorResult({
    required this.id,
    required this.title,
    required this.requiredBars,
    required this.series,
    this.references = const <double>[],
    this.rangeMode = IndicatorRangeMode.auto,
  });

  final IndicatorId id;

  /// 标题及参数，如 `MACD(12,26,9)`。
  final String title;
  final int requiredBars;
  final List<IndicatorSeries> series;
  final List<double> references;
  final IndicatorRangeMode rangeMode;

  IndicatorSeries? seriesByKey(String key) {
    for (final item in series) {
      if (item.key == key) return item;
    }
    return null;
  }
}

/// 一次布局所需的全部指标结果（主图 + 有序副图）。
class IndicatorBundle {
  const IndicatorBundle({
    required this.totalBars,
    this.overlay,
    this.panes = const <IndicatorResult>[],
  });

  final int totalBars;
  final IndicatorResult? overlay;
  final List<IndicatorResult> panes;
}

/// 参数类型。
enum IndicatorParamType { intValue, doubleValue, intList }

/// 一个参数字段的元数据。
class IndicatorParamField {
  const IndicatorParamField({
    required this.key,
    required this.type,
    this.min,
    this.max,
    this.maxItems,
    this.unique = false,
  });

  final String key;
  final IndicatorParamType type;
  final num? min;
  final num? max;
  final int? maxItems;
  final bool unique;
}

/// 指标参数值（不可变）及访问器。
class IndicatorParams {
  IndicatorParams(Map<String, Object> values)
    : values = Map<String, Object>.unmodifiable(values);

  final Map<String, Object> values;

  int intOf(String key) => values[key]! as int;
  double doubleOf(String key) => values[key]! as double;
  List<int> intsOf(String key) => values[key]! as List<int>;

  IndicatorParams copyWith({Map<String, Object>? values}) =>
      IndicatorParams(values ?? this.values);

  @override
  bool operator ==(Object other) {
    if (other is! IndicatorParams || other.values.length != values.length) {
      return false;
    }
    for (final entry in values.entries) {
      final mine = entry.value;
      final theirs = other.values[entry.key];
      if (mine is List<int> && theirs is List<int>) {
        if (mine.length != theirs.length) return false;
        for (var i = 0; i < mine.length; i++) {
          if (mine[i] != theirs[i]) return false;
        }
      } else if (mine != theirs) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll([
    for (final entry in values.entries)
      entry.value is List<int>
          ? Object.hash(entry.key, Object.hashAll(entry.value as List<int>))
          : Object.hash(entry.key, entry.value),
  ]);
}
