import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';

import 'package:flutter/material.dart';

import '../../../../core/models/quote.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/tokens/tokens.dart';
import '../../../../shared/widgets/numeric.dart';

/// 轻量日 K 蜡烛图（`docs/ui-design-spec.md` §详情页「K 线」）。
///
/// 设计取舍：
/// - 只画蜡烛，不叠加均线/MACD：MVP 的目标是「看得出趋势与位置」，指标属于 Wave 3；
/// - 纵轴范围按实际最高/最低加 4% 留白，避免最高价贴边导致蜡烛被裁；
/// - 蜡烛宽度随可视宽度自适应（`bodyWidth`），横屏/窄屏都不至于糊成一团；
/// - 颜色遵循 A 股「红涨绿跌」，取自 [AppPalette]，深浅色主题自动跟随。
class KlineChart extends StatelessWidget {
  const KlineChart({super.key, required this.bars, this.height = 260});

  /// 按时间升序排列的日 K。
  final List<Quote> bars;

  final double height;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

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
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: palette.muted,
                                fontSize: 10,
                              ),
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
                    touchTooltipData: CandlestickTouchTooltipData(
                      maxContentWidth: 180,
                      tooltipBorderRadius: AppRadius.mdAll,
                      tooltipPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      tooltipBorder: BorderSide(color: palette.line),
                      getTooltipColor: (_) => palette.panel2,
                      getTooltipItems: (painter, spot, index) {
                        if (index < 0 || index >= bars.length) {
                          return null;
                        }
                        final bar = bars[index];
                        final date = bar.asOf;
                        final label = date == null
                            ? ''
                            : '${date.month}/${date.day}  ';
                        return CandlestickTooltipItem(
                          '$label开 ${Fmt.price(spot.open)}  高 ${Fmt.price(spot.high)}\n'
                          '低 ${Fmt.price(spot.low)}  收 ${Fmt.price(spot.close)}'
                          '${bar.volume == null ? '' : '\n量 ${Fmt.compact(bar.volume!)}'}',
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
                  Expanded(flex: 3, child: chart),
                  const SizedBox(height: 2),
                  Expanded(
                    flex: 1,
                    child: _VolumeBars(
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
class _VolumeBars extends StatelessWidget {
  const _VolumeBars({
    required this.bars,
    required this.bodyWidth,
    required this.palette,
  });

  final List<Quote> bars;
  final double bodyWidth;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final volumes = <double>[for (final bar in bars) bar.volume ?? 0];
    final maxVolume = volumes.fold<double>(0, math.max);
    if (maxVolume <= 0) {
      return const SizedBox.shrink();
    }

    return Padding(
      // 与蜡烛图纵轴刻度同宽，两图绘图区左右对齐。
      padding: const EdgeInsets.only(left: 48),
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
                    width: bodyWidth,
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

/// 可横向拖动的 K 线：在已加载区间内平移视窗（每次显示 [window] 根），不重新请求网络。
///
/// 只做视窗平移（每次显示 [window] 根），不重新请求网络——
/// 这解决的是「240 根挤在一屏看不清」。跨区间分页（滑到边缘再拉一年）
/// 涉及 repository/缓存分页，留到 Wave 3 后续任务，README 已登记。
class PannableKlineChart extends StatefulWidget {
  const PannableKlineChart({
    super.key,
    required this.bars,
    this.height = 260,
    this.window = 60,
    this.onLoadEarlier,
    this.loadingEarlier = false,
    this.fitAll = false,
  });

  final List<Quote> bars;
  final double height;

  /// 可视 K 线根数上限；实际根数按屏宽自适应（约 5.5px/根），
  /// 360dp 屏约 60 根、平板最多 70 根，避免蜡烛挤成一团。
  final int window;

  /// 视窗滑到最早一根后继续右拖时触发；为空表示不支持续拉。
  final VoidCallback? onLoadEarlier;

  /// 续拉请求进行中：期间不再重复触发，也避免同一手势连发。
  final bool loadingEarlier;

  /// 是否为「区间视图」：整段数据一屏画全，不做视窗平移与续拉。
  final bool fitAll;

  @override
  State<PannableKlineChart> createState() => _PannableKlineChartState();
}

class _PannableKlineChartState extends State<PannableKlineChart> {
  /// 视窗最右端在 [widget.bars] 中的下标；null 表示跟随最新一根。
  int? _end;

  /// 本次手势是否已经请求过更早数据（数据增长或请求结束后复位）。
  bool _askedEarlier = false;

  @override
  void didUpdateWidget(covariant PannableKlineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.bars.length < oldWidget.bars.length ||
        (widget.bars.length == oldWidget.bars.length &&
            !identical(oldWidget.bars, widget.bars))) {
      // 换周期/复权/刷新：回到最新。
      _end = null;
      return;
    }
    if (widget.bars.length > oldWidget.bars.length) {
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

  /// 按可用宽度估算视窗根数：约 5.5px 一根，夹在 40–[widget.window] 之间。
  int _windowFor(double width, int total) {
    final target = (width / 5.5).round().clamp(40, widget.window);
    return math.min(target, total);
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.bars.length;
    if (total == 0) {
      return KlineChart(bars: const [], height: widget.height);
    }
    if (widget.fitAll) {
      return KlineChart(bars: widget.bars, height: widget.height);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final window = _windowFor(constraints.maxWidth, total);
        return _buildWindow(context, window);
      },
    );
  }

  Widget _buildWindow(BuildContext context, int window) {
    final total = widget.bars.length;
    final end = (_end ?? total - 1).clamp(window - 1, total - 1);
    final start = end - window + 1;
    final visible = widget.bars.sublist(start, end + 1);
    void pan(double dx) {
      // 约 6px 移动一根 K 线；右拖（dx>0）看更早。
      final next = (end - dx / 6).round().clamp(window - 1, total - 1);
      if (next != end) {
        setState(() => _end = next);
      }
      final atEarliest = next == window - 1;
      if (atEarliest && dx > 0 && !widget.loadingEarlier && !_askedEarlier) {
        _askedEarlier = true;
        widget.onLoadEarlier?.call();
      }
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (details) => pan(details.delta.dx),
      child: KlineChart(bars: visible, height: widget.height),
    );
  }
}
