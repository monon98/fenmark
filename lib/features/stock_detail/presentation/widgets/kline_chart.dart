import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/models/kline.dart';
import '../../../../core/models/quote.dart';
import '../../../../core/models/special_market.dart';
import '../../../../core/config/market_clock.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/tokens/tokens.dart';
import '../../../../shared/widgets/numeric.dart';
import '../../application/kline_indicator_prefs.dart';
import '../../application/kline_indicators.dart';
import 'kline_indicator_legend.dart';
import 'kline_indicator_pane.dart';
import 'kline_indicator_style.dart';

/// 详情页 K 线区块的默认高度（含成交量副图）。
const double kKlineChartHeight = 300;

/// 主图（蜡烛）与成交量副图的高度配比：价格 4 : 成交量 1。
///
/// 成交量只用于判断「放量/缩量」，占比过大会挤压价格形态。
const int kKlinePriceFlex = 4;
const int kKlineVolumeFlex = 1;

/// 多指标模式下副图绘图区的最小高度。
///
/// 横屏手机高度有限，若仍按 4:1:1 比例分配，两个副图会被压到
/// 只剩二三十像素。这里在比例分配低于该值时给副图保底，主图让出高度；
/// 空间充足时仍按 4:1（单副图）/ 4:1:1（双副图）分配。
const double kKlineManagedPaneMinPlotHeight = 72;

/// 双副图保底时允许主图绘图区保留的最小高度，极小高度下优先不溢出。
const double kKlineManagedPriceMinPlotHeight = 96;

/// K 线副图形态。
enum KlineSubchart {
  volume,
  macd;

  /// 展示名按当前语言取，不缓存。
  String get label => switch (this) {
    KlineSubchart.volume => L10n.current.stockVolume,
    KlineSubchart.macd => L10n.current.stockKlineMacd,
  };
}

/// 切周期时的默认缩放：日 K 看近 1 月、周 K 看近半年、月 K 看近 1 年。
KlineRange klineDefaultPreset(KlineInterval interval) => switch (interval) {
  KlineInterval.day => KlineRange.oneMonth,
  KlineInterval.week => KlineRange.sixMonths,
  KlineInterval.month => KlineRange.oneYear,
};

/// 每个周期可选的「预设区间」：只是把视窗缩放到该跨度，不是数据上限，
/// 继续左拖仍会按页续拉更早。
List<KlineRange> klinePresetsFor(KlineInterval interval) => switch (interval) {
  KlineInterval.day => const [
    KlineRange.oneMonth,
    KlineRange.threeMonths,
    KlineRange.sixMonths,
    KlineRange.oneYear,
  ],
  KlineInterval.week => const [
    KlineRange.sixMonths,
    KlineRange.oneYear,
    KlineRange.threeYears,
    KlineRange.fiveYears,
  ],
  KlineInterval.month => const [
    KlineRange.oneYear,
    KlineRange.threeYears,
    KlineRange.fiveYears,
    KlineRange.tenYears,
  ],
};

/// 除权除息事件的北京时间日期（`ex_date_ms` 按 UTC+8 取自然日）。
DateTime? klineEventDate(AdjustmentEvent event) {
  final ms = event.exDateMs;
  if (ms == null) return null;
  return MarketClock.dateOnlyFromMs(ms);
}

/// 某根 K 线当天（北京时间）发生的除权除息事件。
List<AdjustmentEvent> klineEventsOnBar(
  Quote bar,
  List<AdjustmentEvent> events,
) {
  final asOf = bar.asOf;
  if (asOf == null || events.isEmpty) {
    return const <AdjustmentEvent>[];
  }
  final cst = asOf.toUtc().add(const Duration(hours: 8));
  final matched = <AdjustmentEvent>[];
  for (final event in events) {
    final date = klineEventDate(event);
    if (date == null) continue;
    if (date.year == cst.year &&
        date.month == cst.month &&
        date.day == cst.day) {
      matched.add(event);
    }
  }
  return matched;
}

/// 除权除息事件的一行说明（派息 / 送转；字段全空时退化为「除权除息」）。
String klineAdjustmentLabel(AdjustmentEvent event) {
  final parts = <String>[];
  final dividend = event.dividendPerShare;
  if (dividend != null && dividend > 0) {
    parts.add(L10n.current.stockAdjustDividendPerShare(Fmt.price(dividend)));
  }
  final bonus = event.perShareBonus;
  if (bonus != null && bonus > 0) {
    parts.add(L10n.current.stockAdjustBonusPerShare(Fmt.price(bonus)));
  }
  return parts.isEmpty
      ? L10n.current.stockAdjustEventLabel
      : parts.join(L10n.current.stockListSeparator);
}

/// 单根 K 线 tooltip 文本（日期、涨跌、OHLC、量额、除权除息），
/// 供图表绘制与测试共用。
String? klineTooltipText(
  List<Quote> bars,
  int index, {
  List<AdjustmentEvent> events = const <AdjustmentEvent>[],
}) {
  if (index < 0 || index >= bars.length) {
    return null;
  }
  double openOf(Quote bar) => bar.openPrice ?? bar.lastPrice ?? 0;
  double closeOf(Quote bar) => bar.lastPrice ?? bar.openPrice ?? 0;
  double highOf(Quote bar) => math.max(
    bar.highPrice ?? math.max(openOf(bar), closeOf(bar)),
    math.max(openOf(bar), closeOf(bar)),
  );
  double lowOf(Quote bar) => math.min(
    bar.lowPrice ?? math.min(openOf(bar), closeOf(bar)),
    math.min(openOf(bar), closeOf(bar)),
  );
  final bar = bars[index];
  final date = bar.asOf;
  final header = date == null ? '' : Fmt.date(date);
  final prevClose = index > 0 ? bars[index - 1].lastPrice : null;
  final change = prevClose == null || prevClose == 0
      ? null
      : (closeOf(bar) / prevClose - 1) * 100;
  final changeText = change == null
      ? ''
      : L10n.current.stockTooltipChange(Fmt.percent(change));
  final volume = bar.volume == null
      ? ''
      : L10n.current.stockTooltipVolume(Fmt.compact(bar.volume!));
  final amount = bar.turnover == null
      ? ''
      : L10n.current.stockTooltipAmount(Fmt.compact(bar.turnover!));
  final matched = klineEventsOnBar(bar, events);
  final eventText = matched.isEmpty
      ? ''
      : L10n.current.stockTooltipAdjustEvents(
          matched
              .map(klineAdjustmentLabel)
              .join(L10n.current.stockSemicolonSeparator),
        );
  final ohlc = L10n.current.stockTooltipOhlc(
    Fmt.price(openOf(bar)),
    Fmt.price(highOf(bar)),
    Fmt.price(lowOf(bar)),
    Fmt.price(closeOf(bar)),
  );
  return '$header$changeText\n$ohlc'
      '${volume.isEmpty && amount.isEmpty ? '' : volume + amount}$eventText';
}

/// 轻量日 K 蜡烛图（`docs/ui-design-spec.md` §详情页「K 线」）。
///
/// 设计取舍：
/// - 蜡烛 + 可选 MA 叠加层：均线用一层同轴 `LineChart` 覆盖在蜡烛上，
///   左右各预留 48/24 的标题留白与蜡烛图对齐；
/// - 副图支持成交量 / MACD，区间统计用同一份可视下标；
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
    this.subchart = KlineSubchart.volume,
    this.showMovingAverages = true,
    this.maPeriods = const [5, 10, 20],
    this.macdFast = 12,
    this.macdSlow = 26,
    this.macdSignal = 9,
    this.maSeries,
    this.macdSeries,
    this.seriesOffset = 0,
    this.adjustmentEvents = const <AdjustmentEvent>[],
    this.indicatorBundle,
    this.indicatorSettings,
    this.indicatorBars,
  });

  /// 按时间升序排列的日 K。
  final List<Quote> bars;

  final double height;

  /// 是否启用 fl_chart 内置触摸（点按显示 tooltip）。
  /// 外层需要自己处理手势时置 false，改用 [tooltipIndex] 驱动 tooltip。
  final bool interactive;

  /// 非 null 时把内置 tooltip 固定显示在该下标上。
  final int? tooltipIndex;

  /// 副图：成交量或 MACD。
  final KlineSubchart subchart;

  /// 是否叠加均线。
  final bool showMovingAverages;

  /// 叠加的均线周期，默认 MA5/10/20。
  final List<int> maPeriods;

  /// MACD 参数（快线/慢线/信号线周期），来自全局指标设置。
  final int macdFast;
  final int macdSlow;
  final int macdSignal;

  /// 整段历史（含视窗之前）的均线序列，键为周期；为空时按 [bars] 现算。
  final Map<int, List<double?>>? maSeries;

  /// 整段历史的 MACD；为空时按 [bars] 现算。
  final MacdSeries? macdSeries;

  /// [bars] 在整段历史中的起始下标（[maSeries]/[macdSeries] 的下标基准）。
  final int seriesOffset;

  /// 除权除息事件（复用基本面「复权事件」同源数据）；仅日 K 日期能命中。
  final List<AdjustmentEvent> adjustmentEvents;

  /// v2 多指标布局（由 [PannableKlineChart] 基于完整历史计算并缓存）。
  /// 传入后走通用指标渲染，忽略旧 `subchart` / MA 参数。
  final IndicatorBundle? indicatorBundle;
  final KlineIndicatorSettings? indicatorSettings;

  /// 指标坐标对应的完整历史；为空时等于 [bars]（非分页场景）。
  final List<Quote>? indicatorBars;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final fullBars = indicatorBars ?? bars;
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
    if (indicatorBundle != null && indicatorSettings != null) {
      final overlay = indicatorBundle!.overlay;
      if (overlay != null && fullBars.length >= overlay.requiredBars) {
        final visibleMa = indicatorSettings!.visibleMaPeriods.toSet();
        for (final series in overlay.series) {
          if (series.kind != IndicatorSeriesKind.line) continue;
          if (overlay.id == IndicatorId.ma) {
            final period =
                int.tryParse(series.key.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
            if (!visibleMa.contains(period)) continue;
          }
          for (var i = 0; i < spots.length; i++) {
            final absolute = seriesOffset + i;
            if (absolute < 0 || absolute >= series.values.length) continue;
            final value = series.values[absolute];
            if (value == null || !value.isFinite) continue;
            minY = math.min(minY, value);
            maxY = math.max(maxY, value);
          }
        }
      }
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

    // 均线/MACD：视窗内绘制，但序列基于整段历史计算（PannableKlineChart 传入），
    // 否则每次平移后窗口首段都会缺指标。
    final ma = <int, List<double?>>{
      for (final period in maPeriods)
        period:
            maSeries?[period] ?? KlineIndicators.movingAverage(bars, period),
    };
    final macd =
        macdSeries ??
        KlineIndicators.macd(
          bars,
          fast: macdFast,
          slow: macdSlow,
          signal: macdSignal,
        );
    final eventIndexes = <int>[
      for (var i = 0; i < bars.length; i++)
        if (klineEventsOnBar(bars[i], adjustmentEvents).isNotEmpty) i,
    ];

    // 自定义绘制对读屏不可见，这里给出整图的语义摘要，再把内部绘制排除掉，
    // 避免 TalkBack 逐字念坐标轴刻度。
    final baseLabel = bars.isEmpty
        ? L10n.current.stockKlineSemanticsEmpty
        : L10n.current.stockKlineSemantics(
            bars.length,
            Fmt.price(bars.last.lastPrice),
          );
    var semanticsLabel = eventIndexes.isEmpty
        ? baseLabel
        : L10n.current.stockKlineSemanticsEvents(
            baseLabel,
            eventIndexes.length,
          );
    if (indicatorBundle != null && indicatorSettings != null) {
      final l = L10n.current;
      final overlay = indicatorBundle!.overlay;
      final paneNames = indicatorBundle!.panes
          .map((pane) => indicatorDisplayName(pane.id))
          .join(l.stockListSeparator);
      semanticsLabel = l.stockKlineSemanticsIndicators(
        semanticsLabel,
        overlay == null
            ? l.stockIndicatorNone
            : indicatorDisplayName(overlay.id),
        paneNames.isEmpty ? l.stockIndicatorNone : paneNames,
      );
    }

    final managed = indicatorBundle != null && indicatorSettings != null;
    final content = SizedBox(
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
                getDrawingHorizontalLine: (_) =>
                    FlLine(color: palette.chartGrid, strokeWidth: 1),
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
                              ?.copyWith(color: palette.muted, fontSize: 10),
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
                    final text = klineTooltipText(
                      bars,
                      index,
                      events: adjustmentEvents,
                    );
                    if (text == null) {
                      return null;
                    }
                    return CandlestickTooltipItem(
                      text,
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
          if (indicatorBundle != null && indicatorSettings != null) {
            return _buildManaged(
              context: context,
              palette: palette,
              spots: spots,
              chart: chart,
              eventIndexes: eventIndexes,
              constraints: constraints,
              minY: minY,
              maxY: maxY,
              yInterval: yInterval,
            );
          }
          final xStep = bars.isEmpty
              ? 0.0
              : (constraints.maxWidth - 48) / bars.length;
          final price = Stack(
            children: [
              for (final index in eventIndexes)
                Positioned(
                  left: 48 + (index + 0.5) * xStep - 8,
                  bottom: 26,
                  child: IgnorePointer(
                    child: _KlineEventMarker(
                      key: ValueKey<String>('kline-event-$index'),
                    ),
                  ),
                ),
              if (showMovingAverages && spots.length >= 2)
                Positioned.fill(
                  child: IgnorePointer(
                    child: _MaLineOverlay(
                      ma: ma,
                      periods: maPeriods,
                      offset: seriesOffset,
                      count: spots.length,
                      minY: minY,
                      maxY: maxY,
                      yInterval: yInterval,
                      palette: palette,
                    ),
                  ),
                ),
              Positioned.fill(child: chart),
            ],
          );
          return Column(
            children: [
              Expanded(flex: kKlinePriceFlex, child: price),
              const SizedBox(height: 2),
              Expanded(
                flex: kKlineVolumeFlex,
                child: subchart == KlineSubchart.macd
                    ? KlineMacdBars(
                        macd: macd,
                        offset: seriesOffset,
                        count: spots.length,
                        bodyWidth: bodyWidth,
                        palette: palette,
                      )
                    : KlineVolumeBars(
                        bars: bars,
                        bodyWidth: bodyWidth,
                        palette: palette,
                      ),
              ),
            ],
          );
        },
      ),
    );
    return Semantics(
      container: true,
      label: semanticsLabel,
      child: managed ? content : ExcludeSemantics(child: content),
    );
  }

  /// v2 多指标布局：主图叠加 + 最多两个有序副图窗格。
  ///
  /// 蜡烛图仍然是同一条共享横轴的底层；指标只绘制 [indicatorBundle] 中
  /// 已按完整历史算好的序列，按 [seriesOffset] 切片，不在手势过程中重算。
  Widget _buildManaged({
    required BuildContext context,
    required AppPalette palette,
    required List<CandlestickSpot> spots,
    required Widget chart,
    required List<int> eventIndexes,
    required BoxConstraints constraints,
    required double minY,
    required double maxY,
    required double yInterval,
  }) {
    final bundle = indicatorBundle!;
    final settings = indicatorSettings!;
    final fullBars = indicatorBars ?? bars;
    final count = spots.length;
    final maxWidth = constraints.maxWidth;
    final xStep = count == 0 ? 0.0 : math.max(0.0, (maxWidth - 48) / count);
    final slot = count == 0 ? 0.0 : math.max(0.0, (maxWidth - 48) / count);
    final bodyWidth = count == 0
        ? 1.0
        : (slot * 0.55).clamp(math.min(2.0, slot * 0.85), 9.0).toDouble();
    final selectedAbs =
        seriesOffset +
        (tooltipIndex != null && tooltipIndex! >= 0 && tooltipIndex! < count
            ? tooltipIndex!
            : count - 1);
    final overlay = bundle.overlay;
    final paneCount = bundle.panes.length;
    // 图例、窗格间距是固定开销，其余高度由主图与副图绘图区分配。
    final fixedHeight =
        (overlay != null ? 18.0 : 0.0) + paneCount * (18.0 + 2.0);
    final plotBudget = math.max(0.0, constraints.maxHeight - fixedHeight);
    final desiredPaneHeight = paneCount == 0
        ? 0.0
        : plotBudget / (kKlinePriceFlex + paneCount);
    final paneFloor = paneCount == 0
        ? 0.0
        : math.min(
            kKlineManagedPaneMinPlotHeight,
            math.max(
              0.0,
              (plotBudget - kKlineManagedPriceMinPlotHeight) / paneCount,
            ),
          );
    final panePlotHeight = paneCount == 0 || !plotBudget.isFinite
        ? 0.0
        : math
              .max(desiredPaneHeight, paneFloor)
              .clamp(0.0, plotBudget / paneCount)
              .toDouble();
    final price = Stack(
      children: [
        for (final index in eventIndexes)
          Positioned(
            left: 48 + (index + 0.5) * xStep - 8,
            bottom: 26,
            child: IgnorePointer(
              child: _KlineEventMarker(
                key: ValueKey<String>('kline-event-$index'),
              ),
            ),
          ),
        Positioned.fill(child: chart),
        if (overlay != null &&
            fullBars.length >= overlay.requiredBars &&
            count >= 2)
          Positioned.fill(
            child: IgnorePointer(
              child: _ManagedOverlay(
                key: const ValueKey('kline-managed-overlay'),
                result: overlay,
                offset: seriesOffset,
                count: count,
                visibleMaPeriods: overlay.id == IndicatorId.ma
                    ? settings.visibleMaPeriods.toSet()
                    : null,
                minY: minY,
                maxY: maxY,
                yInterval: yInterval,
                palette: palette,
              ),
            ),
          ),
      ],
    );
    final children = <Widget>[
      if (overlay != null)
        SizedBox(
          height: 18,
          child: Padding(
            padding: const EdgeInsets.only(left: 48, right: 4),
            child: KlineMainIndicatorLegend(
              result: overlay,
              params: settings.paramsOf(overlay.id),
              selectedIndex: selectedAbs,
              visibleMaPeriods: settings.visibleMaPeriods,
              palette: palette,
              totalBars: fullBars.length,
            ),
          ),
        ),
      Expanded(child: price),
      for (final result in bundle.panes) ...[
        const SizedBox(height: 2),
        SizedBox(
          height: 18 + panePlotHeight,
          child: Column(
            children: [
              SizedBox(
                height: 18,
                width: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.only(left: 48, right: 4),
                  child: IgnorePointer(
                    child: KlinePaneLegend(
                      result: result,
                      params: settings.paramsOf(result.id),
                      selectedIndex: selectedAbs,
                      palette: palette,
                      totalBars: fullBars.length,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: KlineIndicatorPane(
                  result: result,
                  bars: fullBars,
                  offset: seriesOffset,
                  count: count,
                  bodyWidth: bodyWidth,
                  palette: palette,
                ),
              ),
            ],
          ),
        ),
      ],
    ];
    return Column(children: children);
  }
}

/// 通用主图叠加层：与蜡烛图相同的绘图区留白（左 48 / 底 24）。
class _ManagedOverlay extends StatelessWidget {
  const _ManagedOverlay({
    super.key,
    required this.result,
    required this.offset,
    required this.count,
    required this.minY,
    required this.maxY,
    required this.yInterval,
    required this.palette,
    this.visibleMaPeriods,
  });

  final IndicatorResult result;
  final int offset;
  final int count;
  final double minY;
  final double maxY;
  final double yInterval;
  final AppPalette palette;
  final Set<int>? visibleMaPeriods;

  int _periodOf(String key) =>
      int.tryParse(key.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  @override
  Widget build(BuildContext context) {
    final lines = <LineChartBarData>[];
    for (final series in result.series) {
      if (series.kind != IndicatorSeriesKind.line) continue;
      if (visibleMaPeriods != null &&
          !visibleMaPeriods!.contains(_periodOf(series.key))) {
        continue;
      }
      final spots = <FlSpot>[];
      void flush() {
        if (spots.length < 2) {
          spots.clear();
          return;
        }
        lines.add(
          LineChartBarData(
            spots: List<FlSpot>.of(spots),
            isCurved: false,
            barWidth: 1.2,
            color: indicatorSeriesColor(palette, series),
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(show: false),
          ),
        );
        spots.clear();
      }

      for (var j = 0; j < count; j++) {
        final absolute = offset + j;
        if (absolute >= series.values.length) break;
        final value = series.values[absolute];
        if (value != null && value.isFinite) {
          spots.add(FlSpot(j.toDouble(), value));
        } else {
          flush();
        }
      }
      flush();
    }
    if (lines.isEmpty) return const SizedBox.shrink();
    return LineChart(
      LineChartData(
        minX: -0.5,
        maxX: count - 0.5,
        minY: minY,
        maxY: maxY,
        lineBarsData: lines,
        lineTouchData: const LineTouchData(enabled: false),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
              interval: yInterval,
              getTitlesWidget: (_, _) => const SizedBox.shrink(),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              getTitlesWidget: (_, _) => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}

/// 除权除息日标记：贴在对应 K 线正下方的「除」字小胶囊。
class _KlineEventMarker extends StatelessWidget {
  const _KlineEventMarker({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      width: 16,
      height: 14,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.warning.withValues(alpha: 0.14),
        borderRadius: AppRadius.smAll,
      ),
      child: Text(
        L10n.current.stockKlineExMarker,
        style: TextStyle(
          color: palette.warningText,
          fontSize: 9,
          height: 1,
          fontWeight: FontWeight.w600,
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

/// 均线叠加层：与蜡烛图共用同一套坐标轴配置（左 48/底 24/右 0/顶 0），
/// 因此两者绘图区完全重合，线才会落在正确的价格位置上。
class _MaLineOverlay extends StatelessWidget {
  const _MaLineOverlay({
    required this.ma,
    required this.periods,
    required this.offset,
    required this.count,
    required this.minY,
    required this.maxY,
    required this.yInterval,
    required this.palette,
  });

  final Map<int, List<double?>> ma;
  final List<int> periods;
  final int offset;
  final int count;
  final double minY;
  final double maxY;
  final double yInterval;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final lines = <LineChartBarData>[];
    for (var i = 0; i < periods.length; i++) {
      final series = ma[periods[i]];
      if (series == null) {
        continue;
      }
      final spots = <FlSpot>[];
      for (var j = 0; j < count; j++) {
        final absolute = offset + j;
        if (absolute >= series.length) {
          break;
        }
        final value = series[absolute];
        if (value != null) {
          spots.add(FlSpot(j.toDouble(), value));
        }
      }
      if (spots.length < 2) {
        continue;
      }
      lines.add(
        LineChartBarData(
          spots: spots,
          isCurved: false,
          barWidth: 1.2,
          color: palette.chartSeries[i % palette.chartSeries.length],
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(show: false),
        ),
      );
    }
    if (lines.isEmpty) {
      return const SizedBox.shrink();
    }
    return LineChart(
      LineChartData(
        minX: -0.5,
        maxX: count - 0.5,
        minY: minY,
        maxY: maxY,
        lineBarsData: lines,
        lineTouchData: const LineTouchData(enabled: false),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
              interval: yInterval,
              getTitlesWidget: (_, _) => const SizedBox.shrink(),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: 1,
              getTitlesWidget: (_, _) => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}

/// MACD 副图：柱（2 × (DIF - DEA)）+ DIF/DEA 两条线，零轴参考。
class KlineMacdBars extends StatelessWidget {
  const KlineMacdBars({
    super.key,
    required this.macd,
    required this.offset,
    required this.count,
    required this.bodyWidth,
    required this.palette,
    this.leftPadding = 48,
  });

  final MacdSeries macd;
  final int offset;
  final int count;
  final double bodyWidth;
  final AppPalette palette;
  final double leftPadding;

  @override
  Widget build(BuildContext context) {
    final dif = <double?>[];
    final dea = <double?>[];
    final hist = <double?>[];
    for (var i = 0; i < count; i++) {
      final absolute = offset + i;
      dif.add(absolute < macd.dif.length ? macd.dif[absolute] : null);
      dea.add(absolute < macd.dea.length ? macd.dea[absolute] : null);
      hist.add(
        absolute < macd.histogram.length ? macd.histogram[absolute] : null,
      );
    }
    final values = <double>[
      for (final value in [...dif, ...dea, ...hist]) ?value,
    ];
    if (values.isEmpty) {
      return const SizedBox.shrink();
    }
    var minY = values.reduce(math.min);
    var maxY = values.reduce(math.max);
    if (maxY - minY < 1e-6) {
      minY -= 1;
      maxY += 1;
    }
    final pad = (maxY - minY) * 0.08;
    minY -= pad;
    maxY += pad;

    final zeroLine = FlLine(color: palette.chartGrid, strokeWidth: 0.8);
    final barChart = BarChart(
      BarChartData(
        minY: minY,
        maxY: maxY,
        barTouchData: BarTouchData(enabled: false),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: const FlTitlesData(show: false),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(y: 0, color: zeroLine.color, strokeWidth: 0.8),
          ],
        ),
        barGroups: <BarChartGroupData>[
          for (var i = 0; i < count; i++)
            BarChartGroupData(
              x: i,
              barRods: <BarChartRodData>[
                if (hist[i] != null)
                  BarChartRodData(
                    toY: hist[i]!,
                    width: math.max(1.0, bodyWidth),
                    color: hist[i]! >= 0 ? palette.up : palette.down,
                  ),
              ],
            ),
        ],
      ),
    );
    final lineChart = LineChart(
      LineChartData(
        minX: -0.5,
        maxX: count - 0.5,
        minY: minY,
        maxY: maxY,
        lineBarsData: <LineChartBarData>[
          ?_macdLine(dif, palette.brand),
          ?_macdLine(dea, palette.chartSeries[2 % palette.chartSeries.length]),
        ],
        lineTouchData: const LineTouchData(enabled: false),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: const FlTitlesData(show: false),
      ),
    );
    return Padding(
      padding: EdgeInsets.only(left: leftPadding),
      child: Stack(
        children: [
          Positioned.fill(child: barChart),
          Positioned.fill(child: IgnorePointer(child: lineChart)),
        ],
      ),
    );
  }

  LineChartBarData? _macdLine(List<double?> values, Color color) {
    final spots = <FlSpot>[];
    for (var i = 0; i < values.length; i++) {
      final value = values[i];
      if (value != null) {
        spots.add(FlSpot(i.toDouble(), value));
      }
    }
    if (spots.length < 2) {
      return null;
    }
    return LineChartBarData(
      spots: spots,
      isCurved: false,
      barWidth: 1.1,
      color: color,
      dotData: const FlDotData(show: false),
      belowBarData: BarAreaData(show: false),
    );
  }
}

/// 成交量柱方向：优先用服务端 [Quote.priceChange]；历史 K 线没有该字段时
/// 退化为「收盘 vs 前收」，再退化为「收盘 vs 今开」，避免整片柱子同色。
@visibleForTesting
bool volumeIsUp(Quote bar) => _volumeIsUp(bar);

bool _volumeIsUp(Quote bar) {
  return indicatorVolumeIsUp(bar);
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
    this.subchart = KlineSubchart.volume,
    this.showMovingAverages = true,
    this.maPeriods = const [5, 10, 20],
    this.macdFast = 12,
    this.macdSlow = 26,
    this.macdSignal = 9,
    this.onDoubleTap,
    this.onWindowChanged,
    this.focusStart,
    this.focusEnd,
    this.focusToken = 0,
    this.adjustmentEvents = const <AdjustmentEvent>[],
    this.indicatorSettings,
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

  /// 副图形态（成交量 / MACD）。
  final KlineSubchart subchart;

  /// 是否叠加均线。
  final bool showMovingAverages;

  /// 双击图表（父级用来进入横屏全屏）。
  final VoidCallback? onDoubleTap;

  /// 视窗变化回调：`start`/`end` 为绝对下标（含端点）。
  final void Function(int start, int end)? onWindowChanged;

  /// 周线概览联动：聚焦的日线下标区间（含端点）与令牌。
  ///
  /// [focusToken] 变化时才应用，避免父级重建把用户手动平移的视窗刷回去。
  final int? focusStart;
  final int? focusEnd;
  final int focusToken;

  /// 除权除息事件：传给 [KlineChart] 做日 K 标记与 tooltip 提示。
  final List<AdjustmentEvent> adjustmentEvents;

  /// v2 指标设置。非 null 时启用 MA/EMA/BOLL 主图叠加与最多两个副图，
  /// 指标基于完整 [bars] 计算并按视窗切片；null 时走旧的内嵌图路径。
  final KlineIndicatorSettings? indicatorSettings;

  /// 均线周期（来自全局指标设置），与图例颜色一一对应。
  final List<int> maPeriods;
  final int macdFast;
  final int macdSlow;
  final int macdSignal;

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

  /// 上一次上报的视窗（避免每帧都向父级 setState）。
  int? _reportedStart;
  int? _reportedEnd;

  /// 指标缓存：仅完整历史或设置变化时重算；平移、缩放、点选只重绘。
  IndicatorBundle? _indicatorBundle;
  List<Quote>? _bundleBars;
  KlineIndicatorSettings? _bundleSettings;

  IndicatorBundle? _resolveIndicatorBundle() {
    final settings = widget.indicatorSettings;
    if (settings == null) {
      _indicatorBundle = null;
      _bundleBars = null;
      _bundleSettings = null;
      return null;
    }
    if (!identical(_bundleBars, widget.bars) || _bundleSettings != settings) {
      _indicatorBundle = computeIndicatorBundle(
        bars: widget.bars,
        overlay: settings.selectedOverlay,
        panes: settings.panes,
        params: settings.params,
      );
      _bundleBars = widget.bars;
      _bundleSettings = settings;
    }
    return _indicatorBundle;
  }

  void _reportWindow(int start, int end) {
    if (_reportedStart == start && _reportedEnd == end) {
      return;
    }
    _reportedStart = start;
    _reportedEnd = end;
    final callback = widget.onWindowChanged;
    if (callback == null) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        callback(start, end);
      }
    });
  }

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
    if (widget.focusToken != oldWidget.focusToken &&
        widget.focusStart != null &&
        widget.focusEnd != null) {
      // 周线概览点选：聚焦到该周对应的日线区间。
      final total = widget.bars.length;
      final end = widget.focusEnd!.clamp(0, total - 1);
      final start = widget.focusStart!.clamp(0, end);
      final minVisible = math.min(_minVisible, total).clamp(1, total);
      _end = end;
      _visible = (end - start + 1).clamp(minVisible, total);
      _selectedIndex = null;
      _askedEarlier = false;
      return;
    }
    if (widget.zoomToken != oldWidget.zoomToken) {
      // 预设区间切换：缩放到目标根数并回到最新一端。
      _visible = widget.visibleBars;
      _end = null;
      _askedEarlier = false;
      return;
    }
    final grew = widget.bars.length > oldWidget.bars.length;
    // 同长度但内容换了（切周期/复权）才复位；父级 build 每次重建 List 但时间戳不变时保持视窗，
    // 否则拖拽会被父级 setState 反复打回最新端，表现成「抖动但不滑动」。
    final sameRange =
        widget.bars.length == oldWidget.bars.length &&
        (widget.bars.isEmpty ||
            (widget.bars.first.timestamp == oldWidget.bars.first.timestamp &&
                widget.bars.last.timestamp == oldWidget.bars.last.timestamp));
    if (widget.bars.length < oldWidget.bars.length ||
        (widget.bars.length == oldWidget.bars.length && !sameRange)) {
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

  void _beginGesture() {
    _gestureStartVisible = _resolveVisible(widget.bars.length);
    // 手势内的基准用状态字段而不是 build 捕获值：一次拖动会连续发多帧，
    // 闭包里的 end 不会随 setState 更新，否则平移会「原地踏步」。
    if (_selectedIndex != null) {
      setState(() => _selectedIndex = null);
    }
  }

  void _onScaleStart(ScaleStartDetails details) => _beginGesture();

  /// 单指水平平移。
  ///
  /// 详情页是滚动列表，`ScaleGestureRecognizer` 接受手势需要约 36px 位移，
  /// 会被列表的垂直拖动先抢走；这里同时注册 `HorizontalDragGestureRecognizer`
  /// （阈值更小、只认水平方向），保证列表页里单指也能拖动 K 线，双指缩放仍走 scale。
  void _panBy(double dx) {
    final total = widget.bars.length;
    if (total == 0 || dx == 0) {
      return;
    }
    final visible = _resolveVisible(total);
    final end = (_end ?? total - 1).clamp(visible - 1, total - 1);
    // 全宽滑动 ≈ 平移一屏，缩放后手感一致；用绘图区宽度换算。
    final plotWidth = _width - _axisLeft - _axisRight;
    final barsPerPx = visible / (plotWidth <= 0 ? 1 : plotWidth);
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

  void _endGesture() {
    widget.onZoomChanged?.call(_resolveVisible(widget.bars.length));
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
    // 用绘图区宽度（扣除左右刻度区）换算，否则全宽滑动会明显「拖不动」。
    final plotWidth = _width - _axisLeft - _axisRight;
    final barsPerPx = visible / (plotWidth <= 0 ? 1 : plotWidth);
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

  void _onScaleEnd(ScaleEndDetails details) => _endGesture();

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
        final bundle = _resolveIndicatorBundle();
        final indicatorSettings = widget.indicatorSettings;
        final managed = bundle != null && indicatorSettings != null;
        _reportWindow(start, end);
        return RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: <Type, GestureRecognizerFactory>{
            // 列表页外层是可滚动列表：用「零阈值」的水平识别器，手指横向移动
            // 一两个像素就接管，避免被垂直滚动的 18px 阈值抢先。
            EarlyHorizontalDragRecognizer:
                GestureRecognizerFactoryWithHandlers<
                  EarlyHorizontalDragRecognizer
                >(() => EarlyHorizontalDragRecognizer(debugOwner: this), (
                  instance,
                ) {
                  instance.onStart = (_) => _beginGesture();
                  instance.onUpdate = (details) => _panBy(details.delta.dx);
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
            onDoubleTap: widget.onDoubleTap,
            child: KlineChart(
              bars: windowBars,
              height: widget.height,
              interactive: false,
              tooltipIndex: _selectedIndex == null
                  ? null
                  : _selectedIndex! - start,
              subchart: widget.subchart,
              showMovingAverages: widget.showMovingAverages,
              adjustmentEvents: widget.adjustmentEvents,
              maPeriods: widget.maPeriods,
              macdFast: widget.macdFast,
              macdSlow: widget.macdSlow,
              macdSignal: widget.macdSignal,
              seriesOffset: start,
              indicatorBundle: bundle,
              indicatorSettings: indicatorSettings,
              indicatorBars: managed ? widget.bars : null,
              maSeries: !managed && widget.showMovingAverages
                  ? <int, List<double?>>{
                      for (final period in widget.maPeriods)
                        period: KlineIndicators.movingAverage(
                          widget.bars,
                          period,
                        ),
                    }
                  : null,
              macdSeries: !managed && widget.subchart == KlineSubchart.macd
                  ? KlineIndicators.macd(
                      widget.bars,
                      fast: widget.macdFast,
                      slow: widget.macdSlow,
                      signal: widget.macdSignal,
                    )
                  : null,
            ),
          ),
        );
      },
    );
  }
}

/// K 线可视区间统计：涨跌幅、最高/最低、振幅、量额与根数。
///
/// 全部由客户端根据窗口内的 OHLCV 计算（`docs/derived-data.md`「K 线指标」），
/// 上游不提供区间统计字段；`start/end` 为整段数据中的闭区间索引。
class KlineRangeStatsBar extends StatelessWidget {
  const KlineRangeStatsBar({
    super.key,
    required this.bars,
    this.start,
    this.end,
  });

  final List<Quote> bars;
  final int? start;
  final int? end;

  @override
  Widget build(BuildContext context) {
    if (bars.length < 2) {
      return const SizedBox.shrink();
    }
    final palette = AppPalette.of(context);
    final first = (start ?? 0).clamp(0, bars.length - 2);
    final last = (end ?? bars.length - 1).clamp(first + 1, bars.length - 1);
    final headClose = bars[first].lastPrice;
    double? high;
    double? low;
    var volume = 0.0;
    var turnover = 0.0;
    for (var i = first; i <= last; i++) {
      final bar = bars[i];
      final h = bar.highPrice;
      final l = bar.lowPrice;
      if (h != null) {
        high = high == null ? h : (h > high ? h : high);
      }
      if (l != null) {
        low = low == null ? l : (l < low ? l : low);
      }
      volume += bar.volume ?? 0;
      turnover += bar.turnover ?? 0;
    }
    final close = bars[last].lastPrice;
    final change = (headClose != null && headClose > 0 && close != null)
        ? (close - headClose) / headClose * 100
        : null;
    final amplitude =
        (headClose != null &&
            headClose > 0 &&
            high != null &&
            low != null &&
            high > 0)
        ? (high - low) / headClose * 100
        : null;
    final changeColor = change == null
        ? palette.muted
        : (change > 0
              ? palette.up
              : change < 0
              ? palette.down
              : palette.muted);
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: palette.muted);

    Widget piece(
      String label,
      String value, {
      Color? color,
      bool emphasize = false,
    }) {
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(text: '$label '),
            TextSpan(
              text: value,
              style: emphasize
                  ? style?.copyWith(
                      color: color ?? palette.text,
                      fontWeight: FontWeight.w600,
                    )
                  : (color == null
                        ? style?.copyWith(color: palette.text)
                        : style?.copyWith(color: color)),
            ),
          ],
        ),
        style: style,
      );
    }

    // 单行展示：全屏横屏高度宝贵，换行会挤压主图/副图比例；
    // 内容超宽时横向滚动，而不是折行。
    final parts = <Widget>[
      piece(
        L10n.current.stockStatRangeChange,
        Fmt.percent(change),
        color: changeColor,
        emphasize: true,
      ),
      piece(L10n.current.stockHigh, Fmt.price(high)),
      piece(L10n.current.stockLow, Fmt.price(low)),
      piece(
        L10n.current.stockStatAmplitude,
        amplitude == null ? '--' : '${amplitude.toStringAsFixed(2)}%',
      ),
      piece(L10n.current.stockVolume, Fmt.compact(volume)),
      piece(L10n.current.stockTurnover, Fmt.amount(turnover)),
      piece(L10n.current.stockStatBarCount, '${last - first + 1}'),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < parts.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.md),
              parts[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// 水平拖动识别器：横向位移超过 3px 且横向主导时立刻接受手势。
///
/// 默认 `HorizontalDragGestureRecognizer` 与列表垂直拖动同为 18px 阈值，
/// 斜向滑动时会被列表先抢走；详情页 K 线是主要交互区，这里提前锁定横滑。
class EarlyHorizontalDragRecognizer extends HorizontalDragGestureRecognizer {
  EarlyHorizontalDragRecognizer({super.debugOwner});

  double _dx = 0;
  double _dy = 0;
  bool _decided = false;
  int _pointers = 0;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    _dx = 0;
    _dy = 0;
    _decided = false;
    _pointers++;
    super.addAllowedPointer(event);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      _pointers = math.max(0, _pointers - 1);
    } else if (!_decided && event is PointerMoveEvent && _pointers <= 1) {
      _dx += event.delta.dx;
      _dy += event.delta.dy;
      if (_dx.abs() > 3 && _dx.abs() >= _dy.abs()) {
        _decided = true;
        resolve(GestureDisposition.accepted);
      }
    }
    super.handleEvent(event);
  }
}
