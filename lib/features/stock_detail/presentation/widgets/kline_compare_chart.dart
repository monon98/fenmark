import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/models/quote.dart';
import '../../../../shared/tokens/tokens.dart';
import 'kline_chart.dart';

/// 对比图的计算口径。
enum CompareMetric {
  /// 相对窗口内第一根收盘价的涨跌幅（%）。
  changePct('涨跌幅'),

  /// 相对第一根收盘价的归一化值（首根 = 1）。
  normalized('归一化'),

  /// 每条线各自在窗口内 min-max 拉伸到 0..1（只看走势形状）。
  minMax('独立缩放');

  const CompareMetric(this.label);

  final String label;
}

/// 一条对比线（个股或基准指数）。
class CompareLine {
  const CompareLine({
    required this.label,
    required this.bars,
    required this.color,
  });

  final String label;

  /// 升序 K 线；只用到 [Quote.timestamp] 与 [Quote.lastPrice]（收盘价）。
  final List<Quote> bars;

  final Color color;

  /// 窗口内涨跌幅（%）：最后一根相对第一根。
  double? get changePct {
    final first = _firstClose;
    final last = _lastClose;
    if (first == null || last == null || first == 0) {
      return null;
    }
    return (last / first - 1) * 100;
  }

  double? get _firstClose {
    for (final bar in bars) {
      if (bar.lastPrice != null) {
        return bar.lastPrice;
      }
    }
    return null;
  }

  double? get _lastClose {
    for (var i = bars.length - 1; i >= 0; i--) {
      if (bars[i].lastPrice != null) {
        return bars[i].lastPrice;
      }
    }
    return null;
  }
}

/// K 线「对比图」：个股收盘价 + 三条基准指数，按选定口径画折线。
///
/// 与蜡烛图分开实现（不用 fl_chart）：蜡烛图不支持叠加折线，而对比图只需要
/// 折线 + 坐标轴，自绘更可控。横轴严格跟随个股的交易日，基准指数按
/// 「日期 ≤ 个股日期」的最近一根对齐，周/月 K 也能复用日线基准。
class KlineCompareChart extends StatelessWidget {
  const KlineCompareChart({
    super.key,
    required this.lines,
    this.metric = CompareMetric.changePct,
    this.height = 232,
    this.volumeBars,
    this.volumeHeight = 56,
  });

  /// 第一条必须是个股，其余为基准。
  final List<CompareLine> lines;

  final CompareMetric metric;
  final double height;

  /// 个股成交量（与 [lines] 第一条同窗口）；为空则不画副图。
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
          children: [
            for (final line in lines) _LegendItem(line: line, metric: metric),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _ComparePainter(
              lines: lines,
              metric: metric,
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
  const _LegendItem({required this.line, required this.metric});

  final CompareLine line;
  final CompareMetric metric;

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

/// 对齐后的一条折线：横轴下标 = 个股第几个交易日。
class _AlignedLine {
  _AlignedLine(this.values);

  /// 与个股 K 线等长的取值序列；`null` 表示该交易日基准还没有数据。
  final List<double?> values;
}

class _ComparePainter extends CustomPainter {
  _ComparePainter({
    required this.lines,
    required this.metric,
    required this.textColor,
    required this.gridColor,
  });

  final List<CompareLine> lines;
  final CompareMetric metric;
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
      _AlignedLine([for (final bar in stock.bars) bar.lastPrice]),
      for (final line in lines.skip(1))
        _AlignedLine(_align(line.bars, stock.bars)),
    ];

    // 每一行做口径变换（各自基准），再求全局范围。
    final transformed = <List<double?>>[
      for (var i = 0; i < aligned.length; i++)
        _transform(aligned[i].values, metric),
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

    // 网格 + 纵轴刻度。
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    final axisStyle = TextStyle(fontSize: 9, color: textColor);
    for (var i = 0; i <= 3; i++) {
      final value = max - range / 3 * i;
      final dy = y(value);
      canvas.drawLine(Offset(plot.left, dy), Offset(plot.right, dy), gridPaint);
      final label = _formatAxis(value, metric);
      final tp = TextPainter(
        text: TextSpan(text: label, style: axisStyle),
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

  /// 把基准序列对齐到个股交易日：取「日期 ≤ 个股日期」的最近一根。
  List<double?> _align(List<Quote> benchmark, List<Quote> stockBars) {
    final points = <({int ms, double close})>[
      for (final bar in benchmark)
        if (bar.timestamp != null && bar.lastPrice != null)
          (ms: bar.timestamp!, close: bar.lastPrice!),
    ]..sort((a, b) => a.ms.compareTo(b.ms));
    var pointer = -1;
    final result = <double?>[];
    for (final bar in stockBars) {
      final ms = bar.timestamp;
      if (ms == null) {
        result.add(pointer >= 0 ? points[pointer].close : null);
        continue;
      }
      while (pointer + 1 < points.length && points[pointer + 1].ms <= ms) {
        pointer++;
      }
      result.add(pointer >= 0 ? points[pointer].close : null);
    }
    return result;
  }

  List<double?> _transform(List<double?> values, CompareMetric metric) {
    final first = values.firstWhere((v) => v != null, orElse: () => null);
    switch (metric) {
      case CompareMetric.changePct:
        if (first == null || first == 0) {
          return const [];
        }
        return [
          for (final v in values) v == null ? null : (v / first - 1) * 100,
        ];
      case CompareMetric.normalized:
        if (first == null || first == 0) {
          return const [];
        }
        return [for (final v in values) v == null ? null : v / first];
      case CompareMetric.minMax:
        var min = double.infinity;
        var max = double.negativeInfinity;
        for (final v in values) {
          if (v == null) {
            continue;
          }
          min = math.min(min, v);
          max = math.max(max, v);
        }
        if (!min.isFinite || max - min < 1e-9) {
          return const [];
        }
        return [
          for (final v in values) v == null ? null : (v - min) / (max - min),
        ];
    }
  }

  String _formatAxis(double value, CompareMetric metric) => switch (metric) {
    CompareMetric.changePct => '${value.toStringAsFixed(1)}%',
    _ => value.toStringAsFixed(2),
  };

  DateTime? _dateOf(Quote bar) {
    final ms = bar.timestamp;
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  @override
  bool shouldRepaint(covariant _ComparePainter oldDelegate) =>
      oldDelegate.lines != lines ||
      oldDelegate.metric != metric ||
      oldDelegate.textColor != textColor;
}
