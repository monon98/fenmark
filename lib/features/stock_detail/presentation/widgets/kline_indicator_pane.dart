import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/models/quote.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/tokens/tokens.dart';
import '../../../../shared/widgets/numeric.dart';
import '../../application/kline_indicators.dart';
import 'kline_indicator_style.dart';

/// 副图量程计算结果。
class IndicatorPaneBounds {
  const IndicatorPaneBounds({
    required this.min,
    required this.max,
    required this.hasData,
  });

  final double min;
  final double max;
  final bool hasData;
}

/// 按指标量程策略计算当前窗口的纵轴范围（只读取窗口切片，不重算指标）。
IndicatorPaneBounds computeIndicatorPaneBounds(
  IndicatorResult result, {
  required int offset,
  required int count,
}) {
  final values = <double>[];
  for (final series in result.series) {
    for (var i = 0; i < count; i++) {
      final index = offset + i;
      if (index < 0 || index >= series.values.length) continue;
      final value = series.values[index];
      if (value != null && value.isFinite) values.add(value);
    }
  }
  if (values.isEmpty) {
    return const IndicatorPaneBounds(min: 0, max: 1, hasData: false);
  }
  var min = values.reduce(math.min);
  var max = values.reduce(math.max);
  switch (result.rangeMode) {
    case IndicatorRangeMode.fixedZeroHundred:
      return const IndicatorPaneBounds(min: 0, max: 100, hasData: true);
    case IndicatorRangeMode.expandedZeroHundred:
      // 基准区间固定为 0–100；只有数据越界的一侧才按 8% 外扩，
      // 避免在基准区间内画出无意义的负轴或超过 100 的留白。
      final lo = math.min(min, 0.0);
      final hi = math.max(max, 100.0);
      final pad = (hi - lo) * 0.08;
      return IndicatorPaneBounds(
        min: min < 0 ? lo - pad : lo,
        max: max > 100 ? hi + pad : hi,
        hasData: true,
      );
    case IndicatorRangeMode.zeroIncluded:
      min = math.min(min, 0);
      max = math.max(max, 0);
      break;
    case IndicatorRangeMode.nonNegative:
      min = 0;
      max = math.max(max, 0);
      break;
    case IndicatorRangeMode.auto:
      break;
  }
  if (result.id == IndicatorId.vol) {
    // 成交量沿用旧图 15% 顶部留白。
    return IndicatorPaneBounds(
      min: 0,
      max: max > 0 ? max * 1.15 : 1,
      hasData: true,
    );
  }
  var span = max - min;
  if (span < 1e-6) {
    // 极小量程防抖：居中撑开 ±1，再走统一 8% padding。
    min -= 1;
    max += 1;
    span = max - min;
  }
  final pad = span * 0.08;
  min -= pad;
  max += pad;
  if (result.rangeMode == IndicatorRangeMode.nonNegative && min < 0) {
    min = 0;
  }
  return IndicatorPaneBounds(min: min, max: max, hasData: true);
}

/// 通用副图窗格：线/柱、参考线、量程、柱色、数据不足占位。
///
/// 高度由父级 Expanded 决定，本组件只负责绘制当前窗口切片。
class KlineIndicatorPane extends StatelessWidget {
  const KlineIndicatorPane({
    super.key,
    required this.result,
    required this.bars,
    required this.offset,
    required this.count,
    required this.bodyWidth,
    required this.palette,
    this.leftPadding = 48,
  });

  final IndicatorResult result;
  final List<Quote> bars;
  final int offset;
  final int count;
  final double bodyWidth;
  final AppPalette palette;
  final double leftPadding;

  Widget _placeholder(BuildContext context, String message) => Center(
    child: Text(
      message,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: palette.muted),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (bars.length < result.requiredBars) {
      return _placeholder(
        context,
        L10n.current.stockIndicatorInsufficientBars(result.requiredBars),
      );
    }
    final bounds = computeIndicatorPaneBounds(
      result,
      offset: offset,
      count: count,
    );
    if (!bounds.hasData) {
      return _placeholder(context, L10n.current.stockIndicatorNoValidData);
    }
    final lines = result.series
        .where((s) => s.kind == IndicatorSeriesKind.line)
        .toList();
    final barsSeries = result.series
        .where((s) => s.kind == IndicatorSeriesKind.histogram)
        .toList();
    final referenceValues = <double>{
      if (result.rangeMode == IndicatorRangeMode.zeroIncluded) 0,
      ...result.references,
    }.where((v) => v >= bounds.min && v <= bounds.max).toList()..sort();

    final lineChart = LineChart(
      LineChartData(
        minX: -0.5,
        maxX: count - 0.5,
        minY: bounds.min,
        maxY: bounds.max,
        lineBarsData: <LineChartBarData>[
          for (final series in lines)
            ..._segmentedLines(
              _slice(series.values, offset, count),
              indicatorSeriesColor(palette, series),
              1.2,
            ),
        ],
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            for (final value in referenceValues)
              HorizontalLine(
                y: value,
                color: palette.chartGrid,
                strokeWidth: 0.8,
                dashArray: value == 0 ? null : const [3, 3],
              ),
          ],
        ),
        lineTouchData: const LineTouchData(enabled: false),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: const FlTitlesData(show: false),
      ),
    );

    Widget? barChart;
    if (barsSeries.isNotEmpty) {
      final groups = <BarChartGroupData>[];
      for (var i = 0; i < count; i++) {
        final absolute = offset + i;
        final rods = <BarChartRodData>[];
        for (final series in barsSeries) {
          final value = absolute < series.values.length
              ? series.values[absolute]
              : null;
          if (value == null || !value.isFinite) continue;
          final bar = absolute >= 0 && absolute < bars.length
              ? bars[absolute]
              : null;
          rods.add(
            BarChartRodData(
              toY: value,
              fromY: 0,
              width: math.max(1.0, bodyWidth),
              color: indicatorBarColor(palette, series, value: value, bar: bar),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(1),
              ),
            ),
          );
        }
        if (rods.isNotEmpty) {
          groups.add(BarChartGroupData(x: i, barRods: rods));
        }
      }
      barChart = BarChart(
        BarChartData(
          minY: bounds.min,
          maxY: bounds.max,
          barTouchData: BarTouchData(enabled: false),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: const FlTitlesData(show: false),
          barGroups: groups,
        ),
      );
    }

    return Stack(
      children: [
        Positioned(
          left: 0,
          top: 2,
          bottom: 2,
          width: leftPadding - 6,
          child: _PaneAxisLabels(
            result: result,
            bounds: bounds,
            palette: palette,
          ),
        ),
        Positioned(
          left: leftPadding,
          right: 0,
          top: 0,
          bottom: 0,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ?barChart,
              IgnorePointer(child: lineChart),
            ],
          ),
        ),
      ],
    );
  }

  static List<double?> _slice(List<double?> values, int offset, int count) {
    final out = <double?>[];
    for (var i = 0; i < count; i++) {
      final index = offset + i;
      final value = index >= 0 && index < values.length ? values[index] : null;
      out.add(value != null && value.isFinite ? value : null);
    }
    return out;
  }

  /// 空值分段：不画跨缺口的伪连线；每段长度不足 2 点不画。
  static List<LineChartBarData> _segmentedLines(
    List<double?> values,
    Color color,
    double width,
  ) {
    final result = <LineChartBarData>[];
    var spots = <FlSpot>[];
    void flush() {
      if (spots.length >= 2) {
        result.add(
          LineChartBarData(
            spots: spots,
            isCurved: false,
            barWidth: width,
            color: color,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(show: false),
          ),
        );
      }
      spots = <FlSpot>[];
    }

    for (var i = 0; i < values.length; i++) {
      final value = values[i];
      if (value == null) {
        flush();
      } else {
        spots.add(FlSpot(i.toDouble(), value));
      }
    }
    flush();
    return result;
  }
}

class _PaneAxisLabels extends StatelessWidget {
  const _PaneAxisLabels({
    required this.result,
    required this.bounds,
    required this.palette,
  });

  final IndicatorResult result;
  final IndicatorPaneBounds bounds;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final style = tabular(
      Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: palette.muted, fontSize: 8),
    );
    final top = formatIndicatorCompact(result.id, bounds.max);
    final middle = formatIndicatorCompact(
      result.id,
      (bounds.max + bounds.min) / 2,
    );
    final bottom = formatIndicatorCompact(result.id, bounds.min);
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(top, maxLines: 1, overflow: TextOverflow.clip, style: style),
        if (result.id == IndicatorId.vol)
          const SizedBox.shrink()
        else
          Text(middle, maxLines: 1, overflow: TextOverflow.clip, style: style),
        Text(bottom, maxLines: 1, overflow: TextOverflow.clip, style: style),
      ],
    );
  }
}
