import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';

import 'package:flutter/material.dart';

import '../../../../core/models/quote.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/tokens/tokens.dart';
import '../../../../shared/widgets/numeric.dart';

/// 详情页 K 线区块的默认高度（含成交量副图）。
const double kKlineChartHeight = 300;

/// 主图（蜡烛）与成交量副图的高度配比：价格 4 : 成交量 1。
///
/// 成交量只用于判断「放量/缩量」，占比过大会挤压价格形态。
const int kKlinePriceFlex = 4;
const int kKlineVolumeFlex = 1;

/// 轻量日 K 蜡烛图（`docs/ui-design-spec.md` §详情页「K 线」）。
///
/// 设计取舍：
/// - 只画蜡烛，不叠加均线/MACD：MVP 的目标是「看得出趋势与位置」，指标属于 Wave 3；
/// - 纵轴范围按实际最高/最低加 4% 留白，避免最高价贴边导致蜡烛被裁；
/// - 蜡烛宽度随可视宽度自适应（`bodyWidth`），横屏/窄屏都不至于糊成一团；
/// - 颜色遵循 A 股「红涨绿跌」，取自 [AppPalette]，深浅色主题自动跟随。
class KlineChart extends StatelessWidget {
  const KlineChart({
    super.key,
    required this.bars,
    this.height = kKlineChartHeight,
    this.interactive = true,
    this.tooltipIndex,
  });

  /// 按时间升序排列的日 K。
  final List<Quote> bars;

  final double height;

  /// 是否启用 fl_chart 内置触摸（点按显示 tooltip）。
  /// 外层需要自己处理手势时置 false，改用 [tooltipIndex] 驱动 tooltip。
  final bool interactive;

  /// 非 null 时把内置 tooltip 固定显示在该下标上。
  final int? tooltipIndex;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    if (bars.isEmpty) {
      return SizedBox(height: height);
    }

    // 开盘价缺失时退回收盘价，保证蜡烛至少能画出一个「一字线」。
    double open(Quote bar) => bar.openPrice ?? bar.lastPrice ?? 0;
    double close(Quote bar) => bar.lastPrice ?? bar.openPrice ?? 0;
    double high(Quote bar) => math.max(
      bar.highPrice ?? math.max(open(bar), close(bar)),
      math.max(open(bar), close(bar)),
    );
    double low(Quote bar) => math.min(
      bar.lowPrice ?? math.min(open(bar), close(bar)),
      math.min(open(bar), close(bar)),
    );

    final spots = <CandlestickSpot>[
      for (var i = 0; i < bars.length; i++)
        CandlestickSpot(
          x: i.toDouble(),
          open: open(bars[i]),
          high: high(bars[i]),
          low: low(bars[i]),
          close: close(bars[i]),
        ),
    ];

    var minY = spots.first.low;
    var maxY = spots.first.high;
    for (final spot in spots) {
      minY = math.min(minY, spot.low);
      maxY = math.max(maxY, spot.high);
    }
    if (maxY - minY < 0.01) {
      // 一字板/停牌时区间为 0，撑开 1%，否则 fl_chart 会除以 0。
      minY -= 0.5;
      maxY += 0.5;
    }
    final padding = (maxY - minY) * 0.04;
    minY -= padding;
    maxY += padding;

    final yInterval = (maxY - minY) / 4;

    // 自定义绘制对读屏不可见，这里给出整图的语义摘要，再把内部绘制排除掉，
    // 避免 TalkBack 逐字念坐标轴刻度。
    final semanticsLabel = bars.isEmpty
        ? 'K 线图，暂无数据'
        : 'K 线图，共 ${bars.length} 根，最新收盘 ${Fmt.price(bars.last.lastPrice)}';

    return Semantics(
      container: true,
      label: semanticsLabel,
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // 蜡烛体宽：可视宽度均分后取 55%，夹在 9 px 以内；
              // 长区间（近 3 年约 700+ 根）允许细到 0.5 px，否则会挤成色块。
              final slot = constraints.maxWidth / spots.length;
              final bodyWidth = (slot * 0.55)
                  .clamp(math.min(2.0, slot * 0.85), 9.0)
                  .toDouble();
              final lineWidth = slot < 1.5 ? 0.6 : 1.0;
              final chart = CandlestickChart(
                CandlestickChartData(
                  showingTooltipIndicators: [
                    if (tooltipIndex != null &&
                        tooltipIndex! >= 0 &&
                        tooltipIndex! < bars.length)
                      tooltipIndex!,
                  ],
                  candlestickSpots: spots,
                  minX: -0.5,
                  maxX: spots.length - 0.5,
                  minY: minY,
                  maxY: maxY,
                  candlestickPainter: DefaultCandlestickPainter(
                    candlestickStyleProvider: (spot, _) {
                      final color = spot.isUp ? palette.up : palette.down;
                      return CandlestickStyle(
                        lineColor: color,
                        lineWidth: lineWidth,
                        bodyStrokeColor: color,
                        bodyStrokeWidth: 0,
                        bodyFillColor: color,
                        bodyWidth: bodyWidth,
                        bodyRadius: 1,
                      );
                    },
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: yInterval,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: palette.line.withValues(alpha: 0.55),
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    // 纵轴展示刻度值，但两端（最大值/最小值）不标：
                    // 贴边标签会被裁切，也会把「看形状」的视线挤出去。
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 48,
                        interval: yInterval,
                        getTitlesWidget: (value, meta) {
                          if (!showsAxisLabel(
                            value,
                            min: meta.min,
                            max: meta.max,
                          )) {
                            return const SizedBox.shrink();
                          }
                          return Text(
                            Fmt.price(value),
                            maxLines: 1,
                            style: tabular(
                              Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: palette.muted, fontSize: 9),
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 24,
                        // 最多 4 个日期标签，避免拥挤。
                        interval: math
                            .max(1, (spots.length / 4).floor())
                            .toDouble(),
                        getTitlesWidget: (value, meta) {
                          final index = value.round();
                          if (value != index.toDouble() ||
                              index < 0 ||
                              index >= bars.length) {
                            return const SizedBox.shrink();
                          }
                          final at = bars[index].asOf;
                          if (at == null) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '${at.month}/${at.day}',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: palette.muted,
                                    fontSize: 10,
                                  ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  candlestickTouchData: CandlestickTouchData(
                    enabled: interactive,
                    touchTooltipData: CandlestickTouchTooltipData(
                      maxContentWidth: 190,
                      tooltipBorderRadius: AppRadius.mdAll,
                      tooltipPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      tooltipBorder: BorderSide(color: palette.line),
                      getTooltipColor: (_) => palette.panel2,
                      // 靠边时把 tooltip 拉回图内，避免在窄屏被裁掉。
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipItems: (painter, spot, index) {
                        if (index < 0 || index >= bars.length) {
                          return null;
                        }
                        final bar = bars[index];
                        final date = bar.asOf;
                        final header = date == null
                            ? ''
                            : '${date.month}/${date.day}';
                        final prevClose = index > 0
                            ? bars[index - 1].lastPrice
                            : null;
                        final change = prevClose == null || prevClose == 0
                            ? null
                            : (spot.close / prevClose - 1) * 100;
                        final changeText = change == null
                            ? ''
                            : '  涨跌 ${Fmt.percent(change)}';
                        final volume = bar.volume == null
                            ? ''
                            : '  量 ${Fmt.compact(bar.volume!)}';
                        final amount = bar.turnover == null
                            ? ''
                            : '  额 ${Fmt.compact(bar.turnover!)}';
                        return CandlestickTooltipItem(
                          '$header$changeText\n'
                          '开 ${Fmt.price(spot.open)}  高 ${Fmt.price(spot.high)}\n'
                          '低 ${Fmt.price(spot.low)}  收 ${Fmt.price(spot.close)}\n'
                          '${volume.isEmpty && amount.isEmpty ? '' : volume + amount}',
                          textStyle: tabular(
                            Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: palette.text, fontSize: 11),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              );
              return Column(
                children: [
                  Expanded(flex: kKlinePriceFlex, child: chart),
                  const SizedBox(height: 2),
                  Expanded(
                    flex: kKlineVolumeFlex,
                    child: KlineVolumeBars(
                      bars: bars,
                      bodyWidth: bodyWidth,
                      palette: palette,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// 成交量副图：与蜡烛共享横轴下标、同宽柱体，红涨绿跌。
///
/// 不做独立纵轴标签（数值参考意义弱于形状），只有长按提示里给出成交量。
class KlineVolumeBars extends StatelessWidget {
  const KlineVolumeBars({
    super.key,
    required this.bars,
    required this.bodyWidth,
    required this.palette,
    this.leftPadding = 48,
    this.minWidth = 1.2,
  });

  final List<Quote> bars;
  final double bodyWidth;
  final AppPalette palette;

  /// 左侧留白：与上方蜡烛图的纵轴刻度对齐。
  final double leftPadding;

  /// 柱体最小宽度：长区间下按 0.55 比例会细到看不见，强制至少 1.2px。
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    final volumes = <double>[for (final bar in bars) bar.volume ?? 0];
    final maxVolume = volumes.fold<double>(0, math.max);
    if (maxVolume <= 0) {
      return const SizedBox.shrink();
    }

    return Padding(
      // 与蜡烛图纵轴刻度同宽，两图绘图区左右对齐。
      padding: EdgeInsets.only(left: leftPadding),
      child: BarChart(
        BarChartData(
          minY: 0,
          maxY: maxVolume * 1.15,
          barTouchData: BarTouchData(enabled: false),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: const FlTitlesData(show: false),
          barGroups: <BarChartGroupData>[
            for (var i = 0; i < bars.length; i++)
              BarChartGroupData(
                x: i,
                barRods: <BarChartRodData>[
                  BarChartRodData(
                    toY: volumes[i],
                    width: math.max(minWidth, bodyWidth),
                    color: _volumeIsUp(bars[i]) ? palette.up : palette.down,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(1),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// 成交量柱方向：优先用服务端 [Quote.priceChange]；历史 K 线没有该字段时
/// 退化为「收盘 vs 前收」，再退化为「收盘 vs 今开」，避免整片柱子同色。
@visibleForTesting
bool volumeIsUp(Quote bar) => _volumeIsUp(bar);

bool _volumeIsUp(Quote bar) {
  final change = bar.priceChange;
  if (change != null && change != 0) {
    return change > 0;
  }
  final price = bar.lastPrice;
  final prev = bar.prevPrice;
  if (price != null && prev != null) {
    return price >= prev;
  }
  final open = bar.openPrice;
  if (price != null && open != null) {
    return price >= open;
  }
  return true;
}

/// 坐标轴刻度是否展示：内部刻度显示，最上/最下的边界值隐藏。
@visibleForTesting
bool showsAxisLabel(double value, {required double min, required double max}) =>
    value > min + 1e-6 && value < max - 1e-6;

/// 可缩放、可横向平移的 K 线视窗。
///
/// - 预设区间（近1月/近3月/…）由父级换算成 [visibleBars] + [zoomToken] 传入：
///   token 变化时把视窗缩放到该区间，但**不重新请求网络**；
/// - 双指捏合继续缩放（8 根 ~ 全量），捏合后通过 [onZoomChanged] 通知父级取消预设高亮；
/// - 单指左右拖动平移视窗；滑到最早一根后继续右拖触发 [onLoadEarlier] 续拉更早数据。
class PannableKlineChart extends StatefulWidget {
  const PannableKlineChart({
    super.key,
    required this.bars,
    this.height = kKlineChartHeight,
    this.window = 60,
    this.onLoadEarlier,
    this.loadingEarlier = false,
    this.visibleBars,
    this.zoomToken = 0,
    this.onZoomChanged,
  });

  final List<Quote> bars;
  final double height;

  /// 未指定 [visibleBars] 时的默认可见根数（也是缩放的初始值）。
  final int window;

  /// 视窗滑到最早一根后继续右拖时触发；为空表示不支持续拉。
  final VoidCallback? onLoadEarlier;

  /// 续拉请求进行中：期间不再重复触发，也避免同一手势连发。
  final bool loadingEarlier;

  /// 预设区间的可见根数；null 表示沿用 [window]。
  final int? visibleBars;

  /// 与 [visibleBars] 配套：值变化时才应用（避免用户捏合后又被父级刷回去）。
  final int zoomToken;

  /// 用户捏合改变了可见根数（父级据此取消预设高亮）。
  final ValueChanged<int>? onZoomChanged;

  @override
  State<PannableKlineChart> createState() => _PannableKlineChartState();
}

class _PannableKlineChartState extends State<PannableKlineChart> {
  /// 视窗最右端在 [widget.bars] 中的下标；null 表示跟随最新一根。
  int? _end;

  /// 当前可见根数；null 表示用默认值。
  int? _visible;

  /// 本次手势是否已经请求过更早数据（数据增长或请求结束后复位）。
  bool _askedEarlier = false;

  /// 手势起点快照，用于缩放时保持基准。
  int _gestureStartVisible = 60;

  /// 布局宽度，用于把像素位移换算成「根」。
  double _width = 1;

  /// 点按选中的 bar 下标（绝对值）；拖动/缩放时清空。
  int? _selectedIndex;

  /// 图表左侧价格轴占位、右侧留白（与 [KlineChart] 内部一致）。
  static const double _axisLeft = 48;
  static const double _axisRight = 12;

  /// 缩放下限：再少就没有形态可言了。
  static const int _minVisible = 8;

  @override
  void initState() {
    super.initState();
    _visible = widget.visibleBars;
  }

  int _defaultVisible(int total) =>
      widget.window < total ? widget.window : total;

  int _resolveVisible(int total) {
    final target = _visible ?? _defaultVisible(total);
    return target.clamp(math.min(_minVisible, total).clamp(1, total), total);
  }

  @override
  void didUpdateWidget(covariant PannableKlineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.zoomToken != oldWidget.zoomToken) {
      // 预设区间切换：缩放到目标根数并回到最新一端。
      _visible = widget.visibleBars;
      _end = null;
      _askedEarlier = false;
      return;
    }
    final grew = widget.bars.length > oldWidget.bars.length;
    if (widget.bars.length < oldWidget.bars.length ||
        (widget.bars.length == oldWidget.bars.length &&
            !identical(oldWidget.bars, widget.bars))) {
      // 换周期/复权/刷新：回到最新。
      _end = null;
      _visible = widget.visibleBars ?? _visible;
      return;
    }
    if (grew) {
      // 向头部补了更早的数据：按右端那根的 timestamp 重新定位，视窗不跳。
      final oldEnd = _end ?? oldWidget.bars.length - 1;
      if (oldEnd >= 0 && oldEnd < oldWidget.bars.length) {
        final anchor = oldWidget.bars[oldEnd].timestamp;
        final index = anchor == null
            ? -1
            : widget.bars.indexWhere((bar) => bar.timestamp == anchor);
        if (index >= 0) {
          _end = index;
        }
      }
      _askedEarlier = false;
    }
    if (oldWidget.loadingEarlier && !widget.loadingEarlier) {
      // 上次请求失败也允许再试。
      _askedEarlier = false;
    }
  }

  void _onScaleStart(ScaleStartDetails details) {
    _gestureStartVisible = _resolveVisible(widget.bars.length);
    // 手势内的基准用状态字段而不是 build 捕获值：一次拖动会连续发多帧，
    // 闭包里的 end 不会随 setState 更新，否则平移会「原地踏步」。
    if (_selectedIndex != null) {
      setState(() => _selectedIndex = null);
    }
  }

  /// 点按选中最近的 bar：把 x 坐标换算成视窗内下标。
  void _selectAt(double dx, int start, int visible) {
    final plotWidth = _width - _axisLeft - _axisRight;
    if (plotWidth <= 0) {
      return;
    }
    final offset = ((dx - _axisLeft) / plotWidth * visible).floor();
    final index = (start + offset).clamp(start, start + visible - 1);
    setState(() {
      _selectedIndex = _selectedIndex == index ? null : index;
    });
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final total = widget.bars.length;
    if (total == 0) {
      return;
    }
    final visible = _resolveVisible(total);
    final end = (_end ?? total - 1).clamp(visible - 1, total - 1);
    if (details.pointerCount >= 2) {
      final scaled = (_gestureStartVisible / details.scale).round();
      final nextVisible = scaled.clamp(
        math.min(_minVisible, total).clamp(1, total),
        total,
      );
      if (nextVisible != visible) {
        setState(() {
          _visible = nextVisible;
          _end = (_end ?? total - 1).clamp(nextVisible - 1, total - 1);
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
    final atEarliest = next == visible - 1;
    if (atEarliest && dx > 0 && !widget.loadingEarlier && !_askedEarlier) {
      _askedEarlier = true;
      widget.onLoadEarlier?.call();
    }
  }

  void _onScaleEnd(ScaleEndDetails details) {
    widget.onZoomChanged?.call(_resolveVisible(widget.bars.length));
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.bars.length;
    if (total == 0) {
      return KlineChart(bars: const [], height: widget.height);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        _width = constraints.maxWidth;
        final visible = _resolveVisible(total);
        final end = (_end ?? total - 1).clamp(visible - 1, total - 1);
        final start = end - visible + 1;
        final windowBars = widget.bars.sublist(start, end + 1);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onScaleStart: _onScaleStart,
          onScaleUpdate: _onScaleUpdate,
          onScaleEnd: _onScaleEnd,
          onTapUp: (details) =>
              _selectAt(details.localPosition.dx, start, visible),
          child: KlineChart(
            bars: windowBars,
            height: widget.height,
            interactive: false,
            tooltipIndex: _selectedIndex == null
                ? null
                : _selectedIndex! - start,
          ),
        );
      },
    );
  }
}
