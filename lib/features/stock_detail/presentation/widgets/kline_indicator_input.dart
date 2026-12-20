import '../../../../l10n/l10n.dart';
import '../../application/kline_indicators.dart';

/// 参数编辑框的初始文本（与 [parseIndicatorFieldTexts] 互逆）。
Map<String, String> initialIndicatorFieldTexts(
  IndicatorId id,
  IndicatorParams params,
) => {
  for (final field in indicatorMeta(id).fields)
    field.key: switch (field.type) {
      IndicatorParamType.intList =>
        (params.values[field.key] as List<int>).join(', '),
      IndicatorParamType.intValue => '${params.values[field.key]}',
      IndicatorParamType.doubleValue => editableIndicatorDouble(
        params.values[field.key] as double,
      ),
    },
};

String editableIndicatorDouble(double value) {
  if (value == value.roundToDouble()) return value.toStringAsFixed(0);
  return value
      .toStringAsFixed(3)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

/// 把输入框文本解析成参数；任一字段无法解析或校验失败返回 null。
IndicatorParams? parseIndicatorFieldTexts(
  IndicatorId id,
  Map<String, String> texts,
) {
  final values = <String, Object>{};
  for (final field in indicatorMeta(id).fields) {
    final raw = (texts[field.key] ?? '').trim();
    final Object? parsed;
    switch (field.type) {
      case IndicatorParamType.intValue:
        parsed = int.tryParse(raw);
      case IndicatorParamType.doubleValue:
        parsed = double.tryParse(raw.replaceAll('，', '.'));
      case IndicatorParamType.intList:
        if (raw.isEmpty) {
          parsed = <int>[];
        } else {
          final parts = raw
              .split(RegExp(r'[,，\s]+'))
              .where((part) => part.isNotEmpty);
          final list = <int>[];
          var ok = true;
          for (final part in parts) {
            final value = int.tryParse(part);
            if (value == null) {
              ok = false;
              break;
            }
            list.add(value);
          }
          parsed = ok ? list : null;
        }
    }
    if (parsed == null) return null;
    values[field.key] = parsed;
  }
  final rawParams = IndicatorParams(values);
  if (!isValidIndicatorParams(id, rawParams)) return null;
  return normalizeIndicatorParams(id, rawParams);
}

String indicatorFieldLabel(IndicatorParamField field) {
  final l = L10n.current;
  return switch (field.key) {
    'periods' => l.stockIndicatorParamPeriods,
    'n' => l.stockIndicatorParamN,
    'm' => l.stockIndicatorParamM,
    'k' => l.stockIndicatorParamK,
    'd' => l.stockIndicatorParamD,
    'fast' => l.stockIndicatorParamFast,
    'slow' => l.stockIndicatorParamSlow,
    'signal' => l.stockIndicatorParamSignal,
    'period' => l.stockIndicatorParamPeriod,
    'maPeriod' => l.stockIndicatorParamMaPeriod,
    'multiplier' => l.stockIndicatorParamMultiplier,
    _ => field.key,
  };
}
