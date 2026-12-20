import 'models.dart';

/// 参数校验问题码；本地化文案由表现层映射。
enum IndicatorParamIssueCode {
  missing,
  wrongType,
  outOfRange,
  tooFew,
  tooMany,
  duplicate,
  slowNotGreaterThanFast,
}

class IndicatorParamIssue {
  const IndicatorParamIssue(
    this.field,
    this.code, {
    this.index,
    this.min,
    this.max,
    this.maxItems,
  });

  final String field;
  final IndicatorParamIssueCode code;
  final int? index;
  final num? min;
  final num? max;
  final int? maxItems;
}

/// 指标元数据：名称、分区、参数定义与默认值。
class IndicatorMeta {
  const IndicatorMeta({
    required this.id,
    required this.fields,
    required this.defaults,
    this.references = const <double>[],
    this.rangeMode = IndicatorRangeMode.auto,
  });

  final IndicatorId id;
  final List<IndicatorParamField> fields;
  final Map<String, Object> defaults;
  final List<double> references;
  final IndicatorRangeMode rangeMode;

  bool get isOverlay => id.isOverlay;
}

const _listMaxItems = 4;
const _erPeriod = IndicatorParamField(
  key: 'period',
  type: IndicatorParamType.intValue,
  min: 2,
  max: 250,
);
const _periods = IndicatorParamField(
  key: 'periods',
  type: IndicatorParamType.intList,
  min: 2,
  max: 250,
  maxItems: _listMaxItems,
  unique: true,
);
const _emaPeriods = IndicatorParamField(
  key: 'periods',
  type: IndicatorParamType.intList,
  min: 2,
  max: 250,
  maxItems: 3,
  unique: true,
);
const _rsiPeriods = IndicatorParamField(
  key: 'periods',
  type: IndicatorParamType.intList,
  min: 2,
  max: 100,
  maxItems: 3,
  unique: true,
);
const _wrPeriods = IndicatorParamField(
  key: 'periods',
  type: IndicatorParamType.intList,
  min: 2,
  max: 100,
  maxItems: 2,
  unique: true,
);

final Map<IndicatorId, IndicatorMeta> _metas = <IndicatorId, IndicatorMeta>{
  IndicatorId.ma: const IndicatorMeta(
    id: IndicatorId.ma,
    fields: [_periods],
    defaults: {
      'periods': [5, 10, 20],
    },
  ),
  IndicatorId.ema: const IndicatorMeta(
    id: IndicatorId.ema,
    fields: [_emaPeriods],
    defaults: {
      'periods': [12, 26],
    },
  ),
  IndicatorId.boll: const IndicatorMeta(
    id: IndicatorId.boll,
    fields: [
      IndicatorParamField(
        key: 'period',
        type: IndicatorParamType.intValue,
        min: 5,
        max: 250,
      ),
      IndicatorParamField(
        key: 'multiplier',
        type: IndicatorParamType.doubleValue,
        min: 0.5,
        max: 4.0,
      ),
    ],
    defaults: {'period': 20, 'multiplier': 2.0},
  ),
  IndicatorId.macd: const IndicatorMeta(
    id: IndicatorId.macd,
    fields: [
      IndicatorParamField(
        key: 'fast',
        type: IndicatorParamType.intValue,
        min: 2,
        max: 100,
      ),
      IndicatorParamField(
        key: 'slow',
        type: IndicatorParamType.intValue,
        min: 3,
        max: 200,
      ),
      IndicatorParamField(
        key: 'signal',
        type: IndicatorParamType.intValue,
        min: 1,
        max: 100,
      ),
    ],
    defaults: {'fast': 12, 'slow': 26, 'signal': 9},
    rangeMode: IndicatorRangeMode.zeroIncluded,
  ),
  IndicatorId.kdj: const IndicatorMeta(
    id: IndicatorId.kdj,
    fields: [
      IndicatorParamField(
        key: 'n',
        type: IndicatorParamType.intValue,
        min: 2,
        max: 250,
      ),
      IndicatorParamField(
        key: 'k',
        type: IndicatorParamType.intValue,
        min: 1,
        max: 20,
      ),
      IndicatorParamField(
        key: 'd',
        type: IndicatorParamType.intValue,
        min: 1,
        max: 20,
      ),
    ],
    defaults: {'n': 9, 'k': 3, 'd': 3},
    references: [20, 80],
    rangeMode: IndicatorRangeMode.expandedZeroHundred,
  ),
  IndicatorId.rsi: const IndicatorMeta(
    id: IndicatorId.rsi,
    fields: [_rsiPeriods],
    defaults: {
      'periods': [6, 12, 24],
    },
    references: [30, 70],
    rangeMode: IndicatorRangeMode.fixedZeroHundred,
  ),
  IndicatorId.wr: const IndicatorMeta(
    id: IndicatorId.wr,
    fields: [_wrPeriods],
    defaults: {
      'periods': [6, 10],
    },
    references: [20, 80],
    rangeMode: IndicatorRangeMode.fixedZeroHundred,
  ),
  IndicatorId.atr: const IndicatorMeta(
    id: IndicatorId.atr,
    fields: [_erPeriod],
    defaults: {'period': 14},
    rangeMode: IndicatorRangeMode.nonNegative,
  ),
  IndicatorId.obv: const IndicatorMeta(
    id: IndicatorId.obv,
    fields: [
      IndicatorParamField(
        key: 'maPeriod',
        type: IndicatorParamType.intValue,
        min: 2,
        max: 250,
      ),
    ],
    defaults: {'maPeriod': 30},
  ),
  IndicatorId.dmi: const IndicatorMeta(
    id: IndicatorId.dmi,
    fields: [
      IndicatorParamField(
        key: 'n',
        type: IndicatorParamType.intValue,
        min: 2,
        max: 100,
      ),
      IndicatorParamField(
        key: 'm',
        type: IndicatorParamType.intValue,
        min: 2,
        max: 50,
      ),
    ],
    defaults: {'n': 14, 'm': 6},
    references: [20],
  ),
  IndicatorId.cci: const IndicatorMeta(
    id: IndicatorId.cci,
    fields: [_erPeriod],
    defaults: {'period': 14},
    references: [-100, 0, 100],
    rangeMode: IndicatorRangeMode.zeroIncluded,
  ),
  IndicatorId.bias: const IndicatorMeta(
    id: IndicatorId.bias,
    fields: [_rsiPeriods],
    defaults: {
      'periods': [6, 12, 24],
    },
    rangeMode: IndicatorRangeMode.zeroIncluded,
  ),
  IndicatorId.roc: const IndicatorMeta(
    id: IndicatorId.roc,
    fields: [
      IndicatorParamField(
        key: 'n',
        type: IndicatorParamType.intValue,
        min: 2,
        max: 100,
      ),
      IndicatorParamField(
        key: 'm',
        type: IndicatorParamType.intValue,
        min: 2,
        max: 100,
      ),
    ],
    defaults: {'n': 12, 'm': 6},
    rangeMode: IndicatorRangeMode.zeroIncluded,
  ),
  IndicatorId.trix: const IndicatorMeta(
    id: IndicatorId.trix,
    fields: [
      IndicatorParamField(
        key: 'n',
        type: IndicatorParamType.intValue,
        min: 2,
        max: 100,
      ),
      IndicatorParamField(
        key: 'm',
        type: IndicatorParamType.intValue,
        min: 2,
        max: 100,
      ),
    ],
    defaults: {'n': 12, 'm': 20},
    rangeMode: IndicatorRangeMode.zeroIncluded,
  ),
  IndicatorId.psy: const IndicatorMeta(
    id: IndicatorId.psy,
    fields: [
      IndicatorParamField(
        key: 'n',
        type: IndicatorParamType.intValue,
        min: 2,
        max: 100,
      ),
      IndicatorParamField(
        key: 'm',
        type: IndicatorParamType.intValue,
        min: 2,
        max: 100,
      ),
    ],
    defaults: {'n': 12, 'm': 6},
    references: [25, 75],
    rangeMode: IndicatorRangeMode.fixedZeroHundred,
  ),
  IndicatorId.vol: const IndicatorMeta(
    id: IndicatorId.vol,
    fields: [],
    defaults: {},
    rangeMode: IndicatorRangeMode.nonNegative,
  ),
};

List<IndicatorId> get overlayIndicators => const [
  IndicatorId.ma,
  IndicatorId.ema,
  IndicatorId.boll,
];

List<IndicatorId> get paneIndicators => const [
  IndicatorId.vol,
  IndicatorId.macd,
  IndicatorId.kdj,
  IndicatorId.rsi,
  IndicatorId.wr,
  IndicatorId.atr,
  IndicatorId.obv,
  IndicatorId.dmi,
  IndicatorId.cci,
  IndicatorId.bias,
  IndicatorId.roc,
  IndicatorId.trix,
  IndicatorId.psy,
];

IndicatorMeta indicatorMeta(IndicatorId id) => _metas[id]!;

IndicatorParams defaultIndicatorParams(IndicatorId id) =>
    IndicatorParams(Map<String, Object>.of(indicatorMeta(id).defaults));

Map<IndicatorId, IndicatorParams> defaultIndicatorParamMap() => {
  for (final id in IndicatorId.values) id: defaultIndicatorParams(id),
};

bool _validNumber(num value) => value.isFinite;

List<IndicatorParamIssue> validateIndicatorParams(
  IndicatorId id,
  IndicatorParams params,
) {
  final meta = indicatorMeta(id);
  final issues = <IndicatorParamIssue>[];
  for (final field in meta.fields) {
    final value = params.values[field.key];
    if (value == null) {
      issues.add(
        IndicatorParamIssue(field.key, IndicatorParamIssueCode.missing),
      );
      continue;
    }
    switch (field.type) {
      case IndicatorParamType.intValue:
      case IndicatorParamType.doubleValue:
        if (value is! num ||
            !_validNumber(value) ||
            (field.type == IndicatorParamType.intValue && value is! int)) {
          issues.add(
            IndicatorParamIssue(field.key, IndicatorParamIssueCode.wrongType),
          );
          continue;
        }
        if ((field.min != null && value < field.min!) ||
            (field.max != null && value > field.max!)) {
          issues.add(
            IndicatorParamIssue(
              field.key,
              IndicatorParamIssueCode.outOfRange,
              min: field.min,
              max: field.max,
            ),
          );
        }
      case IndicatorParamType.intList:
        if (value is! List<int>) {
          issues.add(
            IndicatorParamIssue(field.key, IndicatorParamIssueCode.wrongType),
          );
          continue;
        }
        if (value.isEmpty) {
          issues.add(
            IndicatorParamIssue(field.key, IndicatorParamIssueCode.tooFew),
          );
          continue;
        }
        if (field.maxItems != null && value.length > field.maxItems!) {
          issues.add(
            IndicatorParamIssue(
              field.key,
              IndicatorParamIssueCode.tooMany,
              maxItems: field.maxItems,
            ),
          );
        }
        final seen = <int>{};
        for (var i = 0; i < value.length; i++) {
          final item = value[i];
          if ((field.min != null && item < field.min!) ||
              (field.max != null && item > field.max!)) {
            issues.add(
              IndicatorParamIssue(
                field.key,
                IndicatorParamIssueCode.outOfRange,
                index: i,
                min: field.min,
                max: field.max,
              ),
            );
          }
          if (field.unique && !seen.add(item)) {
            issues.add(
              IndicatorParamIssue(
                field.key,
                IndicatorParamIssueCode.duplicate,
                index: i,
              ),
            );
          }
        }
    }
  }
  if (id == IndicatorId.macd &&
      params.values['fast'] is int &&
      params.values['slow'] is int &&
      (params.values['slow']! as int) <= (params.values['fast']! as int)) {
    issues.add(
      const IndicatorParamIssue(
        'slow',
        IndicatorParamIssueCode.slowNotGreaterThanFast,
      ),
    );
  }
  return issues;
}

bool isValidIndicatorParams(IndicatorId id, IndicatorParams params) =>
    validateIndicatorParams(id, params).isEmpty;

/// 保存前规范化：列表升序去重并限制条数；缺失字段取默认值。
/// 不把越界值悄悄改成默认值，越界仍由 [validateIndicatorParams] 拦截。
IndicatorParams normalizeIndicatorParams(
  IndicatorId id,
  IndicatorParams params,
) {
  final meta = indicatorMeta(id);
  final values = <String, Object>{};
  for (final field in meta.fields) {
    final value = params.values.containsKey(field.key)
        ? params.values[field.key]!
        : meta.defaults[field.key]!;
    if (field.type == IndicatorParamType.intList && value is List<int>) {
      final list = value.toSet().toList()..sort();
      final limit = field.maxItems;
      values[field.key] = limit == null
          ? list
          : (list.length > limit ? list.sublist(0, limit) : list);
    } else {
      values[field.key] = value;
    }
  }
  return IndicatorParams(values);
}

/// 把任意持久化 JSON 片段解析为该指标参数；任何字段缺失/非法都整体回退默认。
IndicatorParams decodeIndicatorParams(IndicatorId id, Object? raw) {
  final fallback = defaultIndicatorParams(id);
  if (raw is! Map) return fallback;
  final meta = indicatorMeta(id);
  final values = <String, Object>{};
  try {
    for (final field in meta.fields) {
      final value = raw[field.key];
      switch (field.type) {
        case IndicatorParamType.intValue:
          if (value is! num ||
              !value.isFinite ||
              value != value.roundToDouble()) {
            return fallback;
          }
          values[field.key] = value.toInt();
        case IndicatorParamType.doubleValue:
          if (value is! num || !value.isFinite) return fallback;
          values[field.key] = value.toDouble();
        case IndicatorParamType.intList:
          if (value is! List) return fallback;
          final list = <int>[];
          for (final item in value) {
            if (item is! num ||
                !item.isFinite ||
                item != item.roundToDouble()) {
              return fallback;
            }
            list.add(item.toInt());
          }
          values[field.key] = list;
      }
    }
  } on Object {
    return fallback;
  }
  final parsed = normalizeIndicatorParams(id, IndicatorParams(values));
  return isValidIndicatorParams(id, parsed) ? parsed : fallback;
}

/// 历史不足时的最低根数（只用于图表占位；计算器仍会按公式输出可用值）。
int requiredIndicatorBars(IndicatorId id, IndicatorParams params) {
  switch (id) {
    case IndicatorId.ma:
    case IndicatorId.ema:
    case IndicatorId.rsi:
    case IndicatorId.wr:
    case IndicatorId.bias:
      return params.intsOf('periods').reduce((a, b) => a > b ? a : b);
    case IndicatorId.boll:
    case IndicatorId.cci:
    case IndicatorId.atr:
      return params.intOf('period');
    case IndicatorId.macd:
      return params.intOf('slow') + params.intOf('signal');
    case IndicatorId.kdj:
      return params.intOf('n');
    case IndicatorId.obv:
      return params.intOf('maPeriod');
    case IndicatorId.dmi:
    case IndicatorId.roc:
    case IndicatorId.psy:
      return params.intOf('n') + params.intOf('m');
    case IndicatorId.trix:
      return params.intOf('n') * 3 + params.intOf('m');
    case IndicatorId.vol:
      return 1;
  }
}
