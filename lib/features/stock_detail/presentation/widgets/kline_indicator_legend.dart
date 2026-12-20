import 'package:flutter/material.dart';

import '../../../../l10n/l10n.dart';
import '../../../../shared/tokens/tokens.dart';
import '../../../../shared/widgets/numeric.dart';
import '../../application/kline_indicators.dart';
import 'kline_indicator_style.dart';

/// 指标本地化名称。
String indicatorDisplayName(IndicatorId id) {
  final l = L10n.current;
  return switch (id) {
    IndicatorId.ma => l.stockIndicatorNameMa,
    IndicatorId.ema => l.stockIndicatorNameEma,
    IndicatorId.boll => l.stockIndicatorNameBoll,
    IndicatorId.vol => l.stockVolume,
    IndicatorId.macd => l.stockIndicatorNameMacd,
    IndicatorId.kdj => l.stockIndicatorNameKdj,
    IndicatorId.rsi => l.stockIndicatorNameRsi,
    IndicatorId.wr => l.stockIndicatorNameWr,
    IndicatorId.atr => l.stockIndicatorNameAtr,
    IndicatorId.obv => l.stockIndicatorNameObv,
    IndicatorId.dmi => l.stockIndicatorNameDmi,
    IndicatorId.cci => l.stockIndicatorNameCci,
    IndicatorId.bias => l.stockIndicatorNameBias,
    IndicatorId.roc => l.stockIndicatorNameRoc,
    IndicatorId.trix => l.stockIndicatorNameTrix,
    IndicatorId.psy => l.stockIndicatorNamePsy,
  };
}

/// 指标用途的简短本地化说明。
String indicatorDescription(IndicatorId id) {
  final l = L10n.current;
  return switch (id) {
    IndicatorId.ma => l.stockIndicatorDescMa,
    IndicatorId.ema => l.stockIndicatorDescEma,
    IndicatorId.boll => l.stockIndicatorDescBoll,
    IndicatorId.vol => l.stockIndicatorDescVol,
    IndicatorId.macd => l.stockIndicatorDescMacd,
    IndicatorId.kdj => l.stockIndicatorDescKdj,
    IndicatorId.rsi => l.stockIndicatorDescRsi,
    IndicatorId.wr => l.stockIndicatorDescWr,
    IndicatorId.atr => l.stockIndicatorDescAtr,
    IndicatorId.obv => l.stockIndicatorDescObv,
    IndicatorId.dmi => l.stockIndicatorDescDmi,
    IndicatorId.cci => l.stockIndicatorDescCci,
    IndicatorId.bias => l.stockIndicatorDescBias,
    IndicatorId.roc => l.stockIndicatorDescRoc,
    IndicatorId.trix => l.stockIndicatorDescTrix,
    IndicatorId.psy => l.stockIndicatorDescPsy,
  };
}

/// 指标配置的一行参数摘要，例如 `(12, 26, 9)`。
String indicatorParamsSummary(IndicatorId id, IndicatorParams params) {
  final List<Object?> values;
  switch (id) {
    case IndicatorId.ma:
    case IndicatorId.ema:
      values = params.intsOf('periods');
    case IndicatorId.boll:
      values = [params.intOf('period'), params.doubleOf('multiplier')];
    case IndicatorId.macd:
      values = [
        params.intOf('fast'),
        params.intOf('slow'),
        params.intOf('signal'),
      ];
    case IndicatorId.kdj:
      values = [params.intOf('n'), params.intOf('k'), params.intOf('d')];
    case IndicatorId.rsi:
      values = params.intsOf('periods');
    case IndicatorId.wr:
      values = params.intsOf('periods');
    case IndicatorId.atr:
      values = [params.intOf('period')];
    case IndicatorId.obv:
      values = [params.intOf('maPeriod')];
    case IndicatorId.vol:
      values = const [];
    case IndicatorId.dmi:
      values = [params.intOf('n'), params.intOf('m')];
    case IndicatorId.cci:
      values = [params.intOf('period')];
    case IndicatorId.bias:
      values = params.intsOf('periods');
    case IndicatorId.roc:
      values = [params.intOf('n'), params.intOf('m')];
    case IndicatorId.trix:
      values = [params.intOf('n'), params.intOf('m')];
    case IndicatorId.psy:
      values = [params.intOf('n'), params.intOf('m')];
  }
  if (values.isEmpty) return '';
  final text = values
      .map((v) => v is double ? _trimDouble(v) : v.toString())
      .join(', ');
  return '($text)';
}

String _trimDouble(double value) {
  if (value == value.roundToDouble()) return value.toStringAsFixed(0);
  return value
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

String _formatFor(
  IndicatorId id,
  IndicatorSeries series,
  int index, {
  required bool sufficient,
}) {
  if (!sufficient) return '--';
  final value = index >= 0 && index < series.values.length
      ? series.values[index]
      : null;
  return value == null ? '--' : formatIndicatorCompact(id, value);
}

/// 主图顶部图例。
///
/// [selectedIndex] 是整段历史中的绝对下标；为空时展示最新可见一根。
/// [totalBars] 为完整历史根数；不足 [result.requiredBars] 时数值统一显示 `--`。
class KlineMainIndicatorLegend extends StatelessWidget {
  const KlineMainIndicatorLegend({
    super.key,
    required this.result,
    required this.params,
    required this.selectedIndex,
    required this.palette,
    this.totalBars,
  });

  final IndicatorResult result;
  final IndicatorParams params;
  final int selectedIndex;
  final AppPalette palette;
  final int? totalBars;

  @override
  Widget build(BuildContext context) {
    final style = tabular(
      Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: palette.muted, fontSize: 10, height: 1.2),
    );
    final title =
        '${indicatorDisplayName(result.id)}'
        '${indicatorParamsSummary(result.id, params)}';
    final sufficient = totalBars == null || totalBars! >= result.requiredBars;
    return _LegendScroll(
      children: [
        Text(title, maxLines: 1, style: style),
        for (final series in result.series)
          _LegendItem(
            label: series.label,
            value: _formatFor(
              result.id,
              series,
              selectedIndex,
              sufficient: sufficient,
            ),
            color: indicatorSeriesColor(palette, series),
            style: style,
          ),
      ],
    );
  }
}

/// 副图顶部图例：标题加窗格内所有序列的当前值。
/// [totalBars] 为完整历史根数；不足 [result.requiredBars] 时数值统一显示 `--`。
class KlinePaneLegend extends StatelessWidget {
  const KlinePaneLegend({
    super.key,
    required this.result,
    required this.params,
    required this.selectedIndex,
    required this.palette,
    this.totalBars,
  });

  final IndicatorResult result;
  final IndicatorParams params;
  final int selectedIndex;
  final AppPalette palette;
  final int? totalBars;

  @override
  Widget build(BuildContext context) {
    final style = tabular(
      Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: palette.muted, fontSize: 10, height: 1.2),
    );
    final title =
        '${indicatorDisplayName(result.id)}'
        '${indicatorParamsSummary(result.id, params)}';
    final sufficient = totalBars == null || totalBars! >= result.requiredBars;
    return _LegendScroll(
      children: [
        Text(title, maxLines: 1, style: style),
        for (final series in result.series)
          _LegendItem(
            label: series.label,
            value: _formatFor(
              result.id,
              series,
              selectedIndex,
              sufficient: sufficient,
            ),
            color: indicatorSeriesColor(palette, series),
            style: style,
          ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.label,
    required this.value,
    required this.color,
    required this.style,
  });

  final String label;
  final String value;
  final Color color;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xs / 2),
        Text(label, maxLines: 1, style: style?.copyWith(color: color)),
        const SizedBox(width: AppSpacing.xs / 2),
        Text(value, maxLines: 1, style: style),
      ],
    );
  }
}

class _LegendScroll extends StatelessWidget {
  const _LegendScroll({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 18,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const ClampingScrollPhysics(),
        child: Row(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}
