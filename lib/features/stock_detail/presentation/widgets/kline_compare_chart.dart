import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/models/quote.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/tokens/tokens.dart';
import 'kline_chart.dart';

/// 对比图例 / 标的胶囊默认内联展示上限；超过时折叠为「前 N 条 + 展开」。
const int kCompareLegendInlineLimit = 6;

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

/// 「趋势图」：个股/指数与四条基准指数按涨跌幅叠加。
///
/// 与蜡烛图分开实现（不用 fl_chart）：蜡烛图不支持叠加折线，而趋势图只需要
/// 折线 + 坐标轴，自绘更可控。横轴严格跟随首条线的交易日，基准指数按
/// 「日期 ≤ 个股日期」的最近一根对齐，周/月 K 也能复用日线基准。
///
/// 交互与 [PannableKlineChart] 对齐：双指捏合缩放、单指左右拖动、点按显示
/// 当天各条线的涨跌幅 tooltip。
class KlineCompareChart extends StatefulWidget {
  const KlineCompareChart({
    super.key,
    required this.lines,
    this.height = 232,
    this.volumeBars,
    this.volumeHeight = 56,
    this.visibleBars,
    this.zoomToken = 0,
    this.normalizeTo100 = false,
    this.onZoomChanged,
  });

  /// 第一条必须是个股/指数本身，其余为基准。
  final List<CompareLine> lines;

  final double height;

  /// 成交量（与 [lines] 第一条同窗口）；为空则不画副图。
  final List<Quote>? volumeBars;

  /// 成交量副图高度。
  final double volumeHeight;

  /// 预设区间的可见根数；null 表示全部可见。
  final int? visibleBars;

  /// 与 [visibleBars] 配套：值变化时才应用。
  final int zoomToken;

  /// Y 轴口径：false = 区间涨跌幅（%），true = 归一化到 100（首根 = 100）。
  final bool normalizeTo100;

  /// 用户捏合改变了可见根数（父级据此取消预设高亮）。
  final ValueChanged<int>? onZoomChanged;

  @override
  State<KlineCompareChart> createState() => _KlineCompareChartState();
}

class _KlineCompareChartState extends State<KlineCompareChart> {
  int? _end;
  int? _visible;
  int? _selected;
  double _width = 1;
  double _panRemainder = 0;
  int _gestureStartVisible = 60;
  bool _legendExpanded = false;

  static const double _axisLeft = 30;
  static const double _axisRight = 6;
  static const int _minVisible = 8;

  List<Quote> get _stockBars => widget.lines.first.bars;

  int _resolveVisible(int total) {
    // 首次构建也要应用父级给的预设区间（例如「近 1 月」），而不是先铺满全量。
    final target = _visible ?? widget.visibleBars ?? total;
    return target.clamp(math.min(_minVisible, total), total);
  }

  @override
  void didUpdateWidget(covariant KlineCompareChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.zoomToken != oldWidget.zoomToken) {
      _visible = widget.visibleBars;
      _end = null;
      _selected = null;
      return;
    }
    // 只有数据本身变了才复位视窗：父级每次重建都会新建 lines 列表，
    // 若按 identical 判断，用户捏合后的视窗会被立刻打回原样。
    final newBars = widget.lines.first.bars;
    final oldBars = oldWidget.lines.first.bars;
    final changed =
        newBars.length != oldBars.length ||
        (newBars.isNotEmpty &&
            oldBars.isNotEmpty &&
            (newBars.first.timestamp != oldBars.first.timestamp ||
                newBars.last.timestamp != oldBars.last.timestamp));
    if (changed) {
      _end = null;
      _visible = widget.visibleBars ?? _visible;
      _selected = null;
    }
  }

  void _beginGesture() {
    _gestureStartVisible = _resolveVisible(_stockBars.length);
    _panRemainder = 0;
    if (_selected != null) {
      setState(() => _selected = null);
    }
  }

  void _onScaleStart(ScaleStartDetails details) => _beginGesture();

  /// 单指水平平移：详情页在滚动列表里，`ScaleGestureRecognizer` 约 36px
  /// 才接受手势，会被列表的垂直拖动抢走，因此横向拖动走提前锁定的识别器。
  void _panBy(double dx) {
    final total = _stockBars.length;
    if (total == 0 || dx == 0) {
      return;
    }
    final visible = _resolveVisible(total);
    final end = (_end ?? total - 1).clamp(visible - 1, total - 1);
    final barsPerPx = visible / (_width <= 0 ? 1 : _width);
    // 累加不足一根 K 线的零头，避免宽屏/长区间时每次事件四舍五入后原地不动。
    final pending = dx * barsPerPx + _panRemainder;
    final steps = pending.round();
    _panRemainder = pending - steps;
    final next = (end - steps).clamp(visible - 1, total - 1);
    if (next != end && (next == visible - 1 || next == total - 1)) {
      _panRemainder = 0;
    }
    if (next != end) {
      setState(() => _end = next);
    }
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final total = _stockBars.length;
    if (total == 0) {
      return;
    }
    final visible = _resolveVisible(total);
    final end = (_end ?? total - 1).clamp(visible - 1, total - 1);
    if (details.pointerCount >= 2) {
      final scaled = (_gestureStartVisible / details.scale).round();
      final next = scaled.clamp(math.min(_minVisible, total), total).toInt();
      if (next != visible) {
        setState(() {
          _visible = next;
          _end = (_end ?? total - 1).clamp(next - 1, total - 1).toInt();
        });
      }
      return;
    }
    final dx = details.focalPointDelta.dx;
    if (dx == 0) {
      return;
    }
    // 全宽滑动 ≈ 平移一屏，缩放后手感一致。
    final barsPerPx = visible / (_width <= 0 ? 1 : _width);
    final next = (end - dx * barsPerPx).round().clamp(visible - 1, total - 1);
    if (next != end) {
      setState(() => _end = next);
    }
  }

  void _endGesture() {
    widget.onZoomChanged?.call(_resolveVisible(_stockBars.length));
  }

  void _onScaleEnd(ScaleEndDetails details) => _endGesture();

  void _selectAt(double dx, int start, int visible) {
    final plotWidth = _width - _axisLeft - _axisRight;
    if (plotWidth <= 0) {
      return;
    }
    final offset = ((dx - _axisLeft) / plotWidth * visible).floor();
    final index = (start + offset).clamp(start, start + visible - 1);
    setState(() => _selected = _selected == index ? null : index);
  }

  /// 把基准序列对齐到个股交易日：取「日期 ≤ 个股日期」的最近一根。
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

  double? _windowPct(List<double?> prices, int start, int end) {
    if (end >= prices.length) {
      return null;
    }
    final first = prices
        .getRange(start, end + 1)
        .firstWhere((v) => v != null, orElse: () => null);
    final last = prices
        .getRange(start, end + 1)
        .lastWhere((v) => v != null, orElse: () => null);
    if (first == null || last == null || first == 0) {
      return null;
    }
    return (last / first - 1) * 100;
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final stockBars = _stockBars;
    final total = stockBars.length;
    final visible = _resolveVisible(total);
    final endIndex = (_end ?? total - 1).clamp(visible - 1, total - 1);
    final startIndex = endIndex - visible + 1;
    // 图例涨跌幅与图形同口径：按「当前可见区间」的首尾计算，而不是整段数据。
    final legendPcts = <double?>[
      if (total >= 2)
        for (var i = 0; i < widget.lines.length; i++)
          _windowPct(
            i == 0
                ? [for (final bar in stockBars) typicalPriceOf(bar)]
                : _align(widget.lines[i].bars, stockBars),
            startIndex,
            endIndex,
          )
      else
        for (var i = 0; i < widget.lines.length; i++) null,
    ];
    final inlineLimit = kCompareLegendInlineLimit;
    final collapsed = !_legendExpanded && widget.lines.length > inlineLimit;
    final legendCount = collapsed ? inlineLimit : widget.lines.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (var i = 0; i < legendCount; i++)
              _LegendItem(line: widget.lines[i], pct: legendPcts[i]),
            if (widget.lines.length > inlineLimit)
              InkWell(
                key: const ValueKey('klineCompareLegendToggle'),
                borderRadius: AppRadius.smAll,
                onTap: () => setState(() => _legendExpanded = !_legendExpanded),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xs,
                  ),
                  child: Text(
                    collapsed
                        ? L10n.current.stockCompareMoreCount(
                            widget.lines.length - legendCount,
                          )
                        : L10n.current.stockCollapse,
                    style: TextStyle(
                      color: palette.brand,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        LayoutBuilder(
          builder: (context, constraints) {
            _width = constraints.maxWidth;
            if (total < 2) {
              return const SizedBox.shrink();
            }
            final visible = _resolveVisible(total);
            final end = (_end ?? total - 1).clamp(visible - 1, total - 1);
            final start = end - visible + 1;
            final windowBars = stockBars.sublist(start, end + 1);
            final series = <List<double?>>[
              [for (final bar in stockBars) typicalPriceOf(bar)],
              for (final line in widget.lines.skip(1))
                _align(line.bars, stockBars),
            ];
            final windows = <List<double?>>[
              for (final values in series) values.sublist(start, end + 1),
            ];
            final selected = _selected == null
                ? null
                : (_selected! - start).clamp(0, visible - 1);
            return Semantics(
              container: true,
              label: L10n.current.stockCompareSemantics(
                widget.lines.length,
                visible,
              ),
              child: RawGestureDetector(
                behavior: HitTestBehavior.opaque,
                gestures: <Type, GestureRecognizerFactory>{
                  EarlyHorizontalDragRecognizer:
                      GestureRecognizerFactoryWithHandlers<
                        EarlyHorizontalDragRecognizer
                      >(() => EarlyHorizontalDragRecognizer(debugOwner: this), (
                        instance,
                      ) {
                        instance.onStart = (_) => _beginGesture();
                        instance.onUpdate = (details) =>
                            _panBy(details.delta.dx);
                        instance.onEnd = (_) => _endGesture();
                      }),
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onScaleStart: _onScaleStart,
                  onScaleUpdate: _onScaleUpdate,
                  onScaleEnd: _onScaleEnd,
                  onTapUp: (details) =>
                      _selectAt(details.localPosition.dx, start, visible),
                  child: SizedBox(
                    height: widget.height,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _ComparePainter(
                        series: windows,
                        colors: [for (final line in widget.lines) line.color],
                        labels: [for (final line in widget.lines) line.label],
                        dates: [for (final bar in windowBars) _dateOf(bar)],
                        selected: selected,
                        normalizeTo100: widget.normalizeTo100,
                        textColor: palette.muted,
                        gridColor: palette.chartGrid,
                        surface: palette.panel,
                        border: palette.line,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        if (widget.volumeBars != null && widget.volumeBars!.isNotEmpty) ...[
          const SizedBox(height: 2),
          SizedBox(
            height: widget.volumeHeight,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final volume = widget.volumeBars!;
                final visible = _resolveVisible(total);
                final end = (_end ?? total - 1).clamp(visible - 1, total - 1);
                final start = math.max(0, end - visible + 1);
                final window = volume.length <= end
                    ? volume
                    : volume.sublist(
                        math.min(start, volume.length),
                        math.min(end + 1, volume.length),
                      );
                final slot = constraints.maxWidth / window.length;
                return KlineVolumeBars(
                  bars: window,
                  bodyWidth: slot * 0.55,
                  palette: palette,
                  // 折线图左轴 30，副图对齐。
                  leftPadding: _axisLeft,
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  DateTime? _dateOf(Quote bar) {
    final ms = bar.timestamp;
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.line, required this.pct});

  final CompareLine line;

  /// 当前可见区间的涨跌幅（与图形口径一致）。
  final double? pct;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final value = pct;
    final color = value == null
        ? palette.muted
        : (value >= 0 ? palette.upText : palette.downText);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: line.color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(line.label, style: Theme.of(context).textTheme.bodySmall),
        ),
        if (value != null) ...[
          const SizedBox(width: AppSpacing.xs),
          Text(
            '${value >= 0 ? '+' : ''}${value.toStringAsFixed(2)}%',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: color),
          ),
        ],
      ],
    );
  }
}

/// 对比图 tooltip 内容：日期标题 + 各条线名称与涨跌幅（相对可见区间首值），
/// 供自绘与 widget 断言共用。
@visibleForTesting
({String header, List<({int index, String label, String text})> rows})?
compareTooltipData({
  required List<List<double?>> pctSeries,
  required List<String> labels,
  required List<DateTime?> dates,
  required int picked,
}) {
  if (pctSeries.isEmpty || picked < 0 || picked >= pctSeries.first.length) {
    return null;
  }
  final date = dates.length > picked ? dates[picked] : null;
  final header = date == null
      ? ''
      : '${date.year}-${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')}';
  final rows = <({int index, String label, String text})>[
    for (var i = 0; i < pctSeries.length; i++)
      if (i < labels.length &&
          picked < pctSeries[i].length &&
          pctSeries[i][picked] != null)
        (
          index: i,
          label: labels[i],
          text:
              '${pctSeries[i][picked]! >= 0 ? '+' : ''}${pctSeries[i][picked]!.toStringAsFixed(2)}%',
        ),
  ];
  if (rows.isEmpty) {
    return null;
  }
  return (header: header, rows: rows);
}

class _ComparePainter extends CustomPainter {
  _ComparePainter({
    required this.series,
    required this.colors,
    required this.labels,
    required this.dates,
    required this.selected,
    required this.normalizeTo100,
    required this.textColor,
    required this.gridColor,
    required this.surface,
    required this.border,
  });

  /// 已按窗口切片、并按首条线日期对齐后的代表价序列。
  final List<List<double?>> series;
  final List<Color> colors;
  final List<String> labels;
  final List<DateTime?> dates;
  final int? selected;
  final bool normalizeTo100;
  final Color textColor;
  final Color gridColor;
  final Color surface;
  final Color border;

  static const double _leftPad = 30;
  static const double _rightPad = 6;
  static const double _topPad = 6;
  static const double _bottomPad = 18;

  @override
  void paint(Canvas canvas, Size size) {
    if (series.isEmpty || size.width <= _leftPad + 10) {
      return;
    }
    final count = series.first.length;
    if (count < 2) {
      return;
    }
    final plot = Rect.fromLTRB(
      _leftPad,
      _topPad,
      size.width - _rightPad,
      size.height - _bottomPad,
    );

    // 统一口径：每条线各自相对窗口首值；默认涨跌幅（%），可切换归一化到 100。
    final pctSeries = <List<double?>>[
      for (final line in series) _toChangePct(line),
    ];
    final transformed = normalizeTo100
        ? <List<double?>>[for (final line in series) _toIndex100(line)]
        : pctSeries;
    var min = double.infinity;
    var max = double.negativeInfinity;
    for (final line in transformed) {
      for (final value in line) {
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
        text: TextSpan(
          text: normalizeTo100
              ? value.toStringAsFixed(1)
              : '${value.toStringAsFixed(1)}%',
          style: axisStyle,
        ),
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
      final date = dates.length > index ? dates[index] : null;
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
        ..color = colors[i]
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

    final picked = selected;
    if (picked == null || picked < 0 || picked >= count) {
      return;
    }

    // 选中十字线 + 各线圆点。
    final cross = Offset(x(picked), plot.top);
    canvas.drawLine(
      cross,
      Offset(cross.dx, plot.bottom),
      Paint()
        ..color = textColor.withValues(alpha: 0.45)
        ..strokeWidth = 1,
    );
    for (var i = 0; i < transformed.length; i++) {
      final value = transformed[i][picked];
      if (value == null) {
        continue;
      }
      canvas.drawCircle(
        Offset(x(picked), y(value)),
        2.6,
        Paint()..color = colors[i],
      );
    }

    // tooltip：日期 + 每条线的涨跌幅。
    final tip = compareTooltipData(
      pctSeries: pctSeries,
      labels: labels,
      dates: dates,
      picked: picked,
    );
    if (tip == null) {
      return;
    }
    final header = tip.header;
    final rows = [
      for (final row in tip.rows)
        (label: row.label, text: row.text, color: colors[row.index]),
    ];
    final headerStyle = TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.w600,
      color: textColor.withValues(alpha: 0.9),
    );
    final bodyStyle = const TextStyle(fontSize: 10);
    final layout = <TextPainter>[];
    var width = 0.0;
    final headerPainter = TextPainter(
      text: TextSpan(text: header, style: headerStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    layout.add(headerPainter);
    width = headerPainter.width;
    for (final row in rows) {
      final tp = TextPainter(
        text: TextSpan(
          children: [
            TextSpan(
              text: '${row.label} ',
              style: bodyStyle.copyWith(color: textColor),
            ),
            TextSpan(
              text: row.text,
              style: bodyStyle.copyWith(
                color: row.color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      layout.add(tp);
      width = math.max(width, tp.width);
    }
    const hPad = 6.0;
    const vPad = 5.0;
    const lineHeight = 14.0;
    final boxWidth = width + hPad * 2;
    final boxHeight = layout.length * lineHeight + vPad * 2 - (lineHeight - 10);
    var left = cross.dx + 10;
    if (left + boxWidth > size.width - 2) {
      left = cross.dx - 10 - boxWidth;
    }
    left = left.clamp(2.0, math.max(2.0, size.width - boxWidth - 2));
    var top = plot.top + 4;
    if (top + boxHeight > plot.bottom) {
      top = plot.bottom - boxHeight;
    }
    final box = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, boxWidth, boxHeight),
      const Radius.circular(6),
    );
    canvas.drawRRect(box, Paint()..color = surface.withValues(alpha: 0.96));
    canvas.drawRRect(
      box,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    var dy = top + vPad;
    for (var i = 0; i < layout.length; i++) {
      layout[i].paint(canvas, Offset(left + hPad, dy));
      dy += lineHeight;
    }
  }

  List<double?> _toChangePct(List<double?> values) {
    final first = values.firstWhere((v) => v != null, orElse: () => null);
    if (first == null || first == 0) {
      return const [];
    }
    return [for (final v in values) v == null ? null : (v / first - 1) * 100];
  }

  /// 归一化到 100：首根代表价记为 100，后续按比例缩放。
  List<double?> _toIndex100(List<double?> values) {
    final first = values.firstWhere((v) => v != null, orElse: () => null);
    if (first == null || first == 0) {
      return const [];
    }
    return [for (final v in values) v == null ? null : v / first * 100];
  }

  @override
  bool shouldRepaint(covariant _ComparePainter oldDelegate) =>
      oldDelegate.series != series ||
      oldDelegate.selected != selected ||
      oldDelegate.normalizeTo100 != normalizeTo100 ||
      oldDelegate.textColor != textColor ||
      oldDelegate.colors != colors;
}
