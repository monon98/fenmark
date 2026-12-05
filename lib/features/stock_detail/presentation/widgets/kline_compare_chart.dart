import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/models/quote.dart';
import '../../../../shared/tokens/tokens.dart';
import 'kline_chart.dart';

/// 一根 K 线的「代表价」：高开低收 / 4 加权。
///
/// 对比图统一按涨跌幅展示，代表价用四价均值而不是只取收盘价，避免单日
/// 尾盘跳水/拉升把整条线的形态带偏；缺字段时按实际有值的项取平均。
double? typicalPriceOf(Quote bar) {
  final values = <double>[
    if (bar.openPrice != null) bar.openPrice!,
    if (bar.highPrice != null) bar.highPrice!,
    if (bar.lowPrice != null) bar.lowPrice!,
    if (bar.lastPrice != null) bar.lastPrice!,
  ];
  if (values.isEmpty) {
    return null;
  }
  return values.fold<double>(0, (sum, value) => sum + value) / values.length;
}

/// 一条对比线（个股/指数或基准）。
class CompareLine {
  const CompareLine({
    required this.label,
    required this.bars,
    required this.color,
  });

  final String label;

  /// 升序 K 线；只用 [typicalPriceOf] 的代表价。
  final List<Quote> bars;

  final Color color;

  /// 窗口内涨跌幅（%）：最后一根代表价相对第一根。
  double? get changePct {
    final prices = [for (final bar in bars) typicalPriceOf(bar)];
    final first = prices.firstWhere((v) => v != null, orElse: () => null);
    final last = prices.lastWhere((v) => v != null, orElse: () => null);
    if (first == null || last == null || first == 0) {
      return null;
    }
    return (last / first - 1) * 100;
  }
}

/// 「市场趋势图」：个股/指数与三条基准指数按涨跌幅叠加。
///
/// 与蜡烛图分开实现（不用 fl_chart）：蜡烛图不支持叠加折线，而趋势图只需要
/// 折线 + 坐标轴，自绘更可控。横轴严格跟随首条线的交易日，基准指数按
/// 「日期 ≤ 个股日期」的最近一根对齐，周/月 K 也能复用日线基准。
class KlineCompareChart extends StatelessWidget {
  const KlineCompareChart({
    super.key,
    required this.lines,
    this.height = 232,
    this.volumeBars,
    this.volumeHeight = 56,
  });

  /// 第一条必须是个股/指数本身，其余为基准。
  final List<CompareLine> lines;

  final double height;

  /// 成交量（与 [lines] 第一条同窗口）；为空则不画副图。
  final List<Quote>? volumeBars;

  /// 成交量副图高度。
  final double volumeHeight;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: [for (final line in lines) _LegendItem(line: line)],
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _ComparePainter(
              lines: lines,
              textColor: palette.muted,
              gridColor: palette.line,
            ),
          ),
        ),
        if (volumeBars != null && volumeBars!.isNotEmpty) ...[
          const SizedBox(height: 2),
          SizedBox(
            height: volumeHeight,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final slot = constraints.maxWidth / volumeBars!.length;
                return KlineVolumeBars(
                  bars: volumeBars!,
                  bodyWidth: slot * 0.55,
                  palette: palette,
                  // 折线图左轴 42，副图对齐。
                  leftPadding: 42,
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.line});

  final CompareLine line;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final pct = line.changePct;
    final color = pct == null
        ? palette.muted
        : (pct >= 0 ? palette.up : palette.down);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: line.color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(line.label, style: Theme.of(context).textTheme.bodySmall),
        if (pct != null) ...[
          const SizedBox(width: AppSpacing.xs),
          Text(
            '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(2)}%',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: color),
          ),
        ],
      ],
    );
  }
}

/// 对齐后的一条折线：横轴下标 = 首条线的第几个交易日。
class _AlignedLine {
  _AlignedLine(this.values);

  /// 与首条线等长的代表价序列；`null` 表示该交易日基准还没有数据。
  final List<double?> values;
}

class _ComparePainter extends CustomPainter {
  _ComparePainter({
    required this.lines,
    required this.textColor,
    required this.gridColor,
  });

  final List<CompareLine> lines;
  final Color textColor;
  final Color gridColor;

  static const double _leftPad = 42;
  static const double _rightPad = 6;
  static const double _topPad = 6;
  static const double _bottomPad = 18;

  @override
  void paint(Canvas canvas, Size size) {
    if (lines.length < 2 || size.width <= _leftPad + 10) {
      return;
    }
    final stock = lines.first;
    final count = stock.bars.length;
    if (count < 2) {
      return;
    }
    final plot = Rect.fromLTRB(
      _leftPad,
      _topPad,
      size.width - _rightPad,
      size.height - _bottomPad,
    );

    final aligned = <_AlignedLine>[
      _AlignedLine([for (final bar in stock.bars) typicalPriceOf(bar)]),
      for (final line in lines.skip(1))
        _AlignedLine(_align(line.bars, stock.bars)),
    ];

    // 统一口径：每条线各自相对窗口首值算涨跌幅（%）。
    final transformed = <List<double?>>[
      for (final line in aligned) _toChangePct(line.values),
    ];
    var min = double.infinity;
    var max = double.negativeInfinity;
    for (final series in transformed) {
      for (final value in series) {
        if (value == null) {
          continue;
        }
        min = math.min(min, value);
        max = math.max(max, value);
      }
    }
    if (!min.isFinite || !max.isFinite || max - min < 1e-9) {
      return;
    }
    final pad = (max - min) * 0.08;
    min -= pad;
    max += pad;
    final range = max - min;
    double y(double value) => plot.bottom - (value - min) / range * plot.height;
    double x(int index) =>
        plot.left + (count <= 1 ? 0 : index / (count - 1) * plot.width);

    // 网格 + 纵轴刻度（%）。
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    final axisStyle = TextStyle(fontSize: 9, color: textColor);
    for (var i = 0; i <= 3; i++) {
      final value = max - range / 3 * i;
      final dy = y(value);
      canvas.drawLine(Offset(plot.left, dy), Offset(plot.right, dy), gridPaint);
      final tp = TextPainter(
        text: TextSpan(text: '${value.toStringAsFixed(1)}%', style: axisStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(plot.left - tp.width - 4, dy - tp.height / 2));
    }

    // 横轴日期：最多 4 个，取首/尾与等分点。
    final ticks = <int>{0, count - 1};
    for (var i = 1; i <= 2; i++) {
      ticks.add((count - 1) * i ~/ 3);
    }
    for (final index in ticks.toList()..sort()) {
      final date = _dateOf(stock.bars[index]);
      if (date == null) {
        continue;
      }
      final tp = TextPainter(
        text: TextSpan(text: '${date.month}-${date.day}', style: axisStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      final dx = (x(index) - tp.width / 2).clamp(0.0, size.width - tp.width);
      tp.paint(canvas, Offset(dx, plot.bottom + 4));
    }

    // 折线。
    for (var i = 0; i < transformed.length; i++) {
      final paint = Paint()
        ..color = lines[i].color
        ..style = PaintingStyle.stroke
        ..strokeWidth = i == 0 ? 1.9 : 1.2
        ..isAntiAlias = true;
      final path = Path();
      var started = false;
      for (var j = 0; j < transformed[i].length; j++) {
        final value = transformed[i][j];
        if (value == null) {
          continue;
        }
        final point = Offset(x(j), y(value));
        if (!started) {
          path.moveTo(point.dx, point.dy);
          started = true;
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      canvas.drawPath(path, paint);
    }
  }

  /// 把基准序列对齐到首条线的交易日：取「日期 ≤ 个股日期」的最近一根。
  List<double?> _align(List<Quote> benchmark, List<Quote> stockBars) {
    final points = <({int ms, double price})>[
      for (final bar in benchmark)
        if (bar.timestamp != null && typicalPriceOf(bar) != null)
          (ms: bar.timestamp!, price: typicalPriceOf(bar)!),
    ]..sort((a, b) => a.ms.compareTo(b.ms));
    var pointer = -1;
    final result = <double?>[];
    for (final bar in stockBars) {
      final ms = bar.timestamp;
      if (ms == null) {
        result.add(pointer >= 0 ? points[pointer].price : null);
        continue;
      }
      while (pointer + 1 < points.length && points[pointer + 1].ms <= ms) {
        pointer++;
      }
      result.add(pointer >= 0 ? points[pointer].price : null);
    }
    return result;
  }

  List<double?> _toChangePct(List<double?> values) {
    final first = values.firstWhere((v) => v != null, orElse: () => null);
    if (first == null || first == 0) {
      return const [];
    }
    return [for (final v in values) v == null ? null : (v / first - 1) * 100];
  }

  DateTime? _dateOf(Quote bar) {
    final ms = bar.timestamp;
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  @override
  bool shouldRepaint(covariant _ComparePainter oldDelegate) =>
      oldDelegate.lines != lines || oldDelegate.textColor != textColor;
}
