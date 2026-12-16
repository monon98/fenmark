import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/shared/tokens/app_palette.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/core/models/special_market.dart';
import 'package:fenmark/features/stock_detail/presentation/widgets/kline_chart.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 日 K 图是纯展示组件，这里用最少的假数据锁住「能画出来、不抛异常」。
///
/// 图表库的坐标轴/区间计算对极值很敏感（一字板、只有一根、缺字段），
/// 这些边界在真机上往往表现为空白或异常，用 widget test 拦住回归成本最低。
void main() {
  List<Quote> bars(int count, {double? volume}) => [
    for (var i = 0; i < count; i++)
      Quote(
        thscode: '600519.SH',
        timestamp: DateTime(2026, 9, 1 + i).millisecondsSinceEpoch,
        openPrice: 1500 + i.toDouble(),
        highPrice: 1520 + i.toDouble(),
        lowPrice: 1490 + i.toDouble(),
        lastPrice: i.isEven ? 1510 + i.toDouble() : 1495 + i.toDouble(),
        prevPrice: 1505 + i.toDouble(),
        volume: volume,
      ),
  ];

  Widget wrap(Widget child) => MaterialApp(
    theme: AppTheme.dark(),
    home: Scaffold(
      body: Padding(padding: const EdgeInsets.all(12), child: child),
    ),
  );

  testWidgets('正常行情渲染蜡烛图且不抛异常', (tester) async {
    await tester.pumpWidget(wrap(KlineChart(bars: bars(30, volume: 1000))));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(CandlestickChart), findsOneWidget);
    expect(find.byType(BarChart), findsOneWidget);
  });

  testWidgets('均线叠加：默认画 MA 折线，关闭后只剩蜡烛', (tester) async {
    await tester.pumpWidget(wrap(KlineChart(bars: bars(30, volume: 1000))));
    await tester.pumpAndSettle();
    expect(find.byType(LineChart), findsOneWidget);

    await tester.pumpWidget(
      wrap(KlineChart(bars: bars(30, volume: 1000), showMovingAverages: false)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LineChart), findsNothing);
  });

  testWidgets('副图可切到 MACD：MACD 柱 + DIF/DEA 线', (tester) async {
    await tester.pumpWidget(
      wrap(
        KlineChart(bars: bars(30, volume: 1000), subchart: KlineSubchart.macd),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(BarChart), findsOneWidget);
    // MA 叠加层 + MACD 的 DIF/DEA 折线。
    expect(find.byType(LineChart), findsNWidgets(2));
  });

  testWidgets('区间统计条输出涨跌、振幅、量额与根数', (tester) async {
    await tester.pumpWidget(
      wrap(
        KlineRangeStatsBar(bars: bars(30, volume: 1000), start: 10, end: 19),
      ),
    );
    for (final piece in [
      '区间涨跌 -0.39%',
      '最高 1,539.00',
      '最低 1,500.00',
      '振幅 2.57%',
      '成交量 1.00万',
      '成交额 0',
      '根数 10',
    ]) {
      expect(find.text(piece, findRichText: true), findsOneWidget);
    }
    final change = tester.widget<Text>(
      find.byWidgetPredicate(
        (w) =>
            w is Text && w.textSpan?.toPlainText().startsWith('区间涨跌 ') == true,
      ),
    );
    final value = (change.textSpan! as TextSpan).children!.last as TextSpan;
    expect(value.style?.color, AppPalette.dark.down);
  });

  testWidgets('区间统计条越界参数自动夹取并按上涨着色', (tester) async {
    await tester.pumpWidget(
      wrap(
        KlineRangeStatsBar(bars: bars(30, volume: 1000), start: -5, end: 999),
      ),
    );
    for (final piece in [
      '区间涨跌 +0.93%',
      '最高 1,549.00',
      '最低 1,490.00',
      '振幅 3.91%',
      '成交量 3.00万',
      '根数 30',
    ]) {
      expect(find.text(piece, findRichText: true), findsOneWidget);
    }
    final change = tester.widget<Text>(
      find.byWidgetPredicate(
        (w) =>
            w is Text && w.textSpan?.toPlainText().startsWith('区间涨跌 ') == true,
      ),
    );
    final value = (change.textSpan! as TextSpan).children!.last as TextSpan;
    expect(value.style?.color, AppPalette.dark.up);
  });

  testWidgets('区间统计条少于 2 根或起止相同自动收窄', (tester) async {
    await tester.pumpWidget(
      wrap(KlineRangeStatsBar(bars: bars(1), start: 0, end: 0)),
    );
    expect(find.textContaining('区间涨跌', findRichText: true), findsNothing);

    await tester.pumpWidget(
      wrap(KlineRangeStatsBar(bars: bars(30), start: 10, end: 10)),
    );
    // 起止相同 → 至少吞入下一根（10、11），最高 1,531.00、最低 1,500.00。
    expect(find.text('区间涨跌 -0.92%', findRichText: true), findsOneWidget);
    expect(find.text('最高 1,531.00', findRichText: true), findsOneWidget);
    expect(find.text('最低 1,500.00', findRichText: true), findsOneWidget);
    expect(find.text('根数 2', findRichText: true), findsOneWidget);
  });

  test('K 线 tooltip 文本含日期、涨跌、OHLC 与量额', () {
    final data = bars(30, volume: 1000);
    expect(
      klineTooltipText(data, 1),
      '2026-09-02  涨跌 -0.93%\n'
      '开 1,501.00  高 1,521.00\n'
      '低 1,491.00  收 1,496.00\n'
      '  量 1,000',
    );
    expect(klineTooltipText(data, -1), isNull);
    expect(klineTooltipText(data, 30), isNull);
    // 缺少量额时省略量额行；首根无前收 → 不显示涨跌。
    final sparse = [
      for (var i = 0; i < 2; i++)
        Quote(thscode: '600519.SH', lastPrice: 1500 + i.toDouble()),
    ];
    final first = klineTooltipText(sparse, 0)!;
    expect(first, contains('开 1,500.00'));
    expect(first, isNot(contains('涨跌')));
    expect(first, isNot(contains('量')));
    final second = klineTooltipText(sparse, 1)!;
    expect(second, contains('涨跌 +0.07%'));
    expect(second, isNot(contains('量')));
  });

  test('除权除息事件按北京时间匹配日 K，并补充 tooltip 说明', () {
    final data = bars(5, volume: 1000);
    final dividend = AdjustmentEvent(
      ticker: '600519.SH',
      exDateMs: DateTime(2026, 9, 2).millisecondsSinceEpoch,
      dividendPerShare: 0.5,
      perShareBonus: 1.2,
    );
    final plain = AdjustmentEvent(
      ticker: '600519.SH',
      exDateMs: DateTime(2026, 9, 4).millisecondsSinceEpoch,
    );
    // 缺 exDateMs 的事件忽略。
    const incomplete = AdjustmentEvent(ticker: '600519.SH');
    expect(klineEventsOnBar(data[0], [dividend]), isEmpty);
    expect(klineEventsOnBar(data[1], [dividend]), [dividend]);
    expect(klineEventsOnBar(data[1], [incomplete]), isEmpty);
    expect(klineAdjustmentLabel(dividend), '每股派息 0.50 元，每股送转 1.20 股');
    expect(klineAdjustmentLabel(plain), '除权除息');
    final tip = klineTooltipText(data, 1, events: [dividend, plain])!;
    expect(tip, endsWith('\n除权除息：每股派息 0.50 元，每股送转 1.20 股'));
    expect(
      klineTooltipText(data, 0, events: [dividend]),
      isNot(contains('除权除息')),
    );
    expect(
      klineTooltipText(data, 3, events: [dividend, plain]),
      endsWith('\n除权除息：除权除息'),
    );
  });

  testWidgets('日 K 命中除权除息日时显示「除」标记并计入语义摘要', (tester) async {
    final semantics = tester.ensureSemantics();
    final event = AdjustmentEvent(
      ticker: '600519.SH',
      exDateMs: DateTime(2026, 9, 2).millisecondsSinceEpoch,
      dividendPerShare: 0.5,
    );
    await tester.pumpWidget(
      wrap(KlineChart(bars: bars(5, volume: 1000), adjustmentEvents: [event])),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('kline-event-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('kline-event-0')), findsNothing);
    expect(find.text('除'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'共 5 根.*含 1 个除权除息日')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('没有成交量数据时退化为纯蜡烛（不画副图）', (tester) async {
    await tester.pumpWidget(wrap(KlineChart(bars: bars(30))));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(CandlestickChart), findsOneWidget);
    expect(find.byType(BarChart), findsNothing);
  });

  testWidgets('一字线（开高低收相同）不会除零崩溃', (tester) async {
    final flat = [
      for (var i = 0; i < 5; i++)
        Quote(
          thscode: '600519.SH',
          timestamp: DateTime(2026, 9, 1 + i).millisecondsSinceEpoch,
          openPrice: 1500,
          highPrice: 1500,
          lowPrice: 1500,
          lastPrice: 1500,
        ),
    ];
    await tester.pumpWidget(wrap(KlineChart(bars: flat)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('整图暴露一条可读的语义摘要（读屏可用）', (tester) async {
    await tester.pumpWidget(wrap(KlineChart(bars: bars(30, volume: 1000))));
    await tester.pumpAndSettle();
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel(RegExp('K 线图，共 30 根')), findsOneWidget);
    // 内部坐标轴刻度不应再被逐个朗读。
    expect(find.bySemanticsLabel(RegExp(r'^\d+/\d+$')), findsNothing);
    handle.dispose();
  });

  testWidgets('字段缺失时仍能绘制', (tester) async {
    final sparse = [
      for (var i = 0; i < 3; i++)
        Quote(
          thscode: '600519.SH',
          timestamp: DateTime(2026, 9, 1 + i).millisecondsSinceEpoch,
          lastPrice: 1500 + i.toDouble(),
        ),
    ];
    await tester.pumpWidget(wrap(KlineChart(bars: sparse)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('成交量柱按涨跌分色（红涨绿跌）', (tester) async {
    await tester.pumpWidget(wrap(KlineChart(bars: bars(30, volume: 1000))));
    await tester.pumpAndSettle();
    final chart = tester.widget<BarChart>(find.byType(BarChart));
    final palette = AppPalette.of(tester.element(find.byType(BarChart)));
    final rods = [
      for (final group in chart.data.barGroups) group.barRods.single,
    ];
    expect(rods, hasLength(30));
    for (var i = 0; i < rods.length; i++) {
      // bars(): 偶数下标收涨、奇数下标收跌。
      expect(rods[i].color, i.isEven ? palette.up : palette.down);
    }
  });

  test('成交量方向：priceChange 优先，其次前收，再次今开', () {
    expect(
      volumeIsUp(const Quote(thscode: '600519.SH', priceChange: 1)),
      isTrue,
    );
    expect(
      volumeIsUp(const Quote(thscode: '600519.SH', priceChange: -1)),
      isFalse,
    );
    // 历史 K 线没有 priceChange：前收比较。
    expect(
      volumeIsUp(
        const Quote(thscode: '600519.SH', lastPrice: 10, prevPrice: 9.5),
      ),
      isTrue,
    );
    expect(
      volumeIsUp(
        const Quote(thscode: '600519.SH', lastPrice: 10, prevPrice: 10.5),
      ),
      isFalse,
    );
    // 连前收都没有：今开比较；全缺省时按上涨处理（不自造绿色海洋）。
    expect(
      volumeIsUp(
        const Quote(thscode: '600519.SH', lastPrice: 10, openPrice: 9.8),
      ),
      isTrue,
    );
    expect(volumeIsUp(const Quote(thscode: '600519.SH')), isTrue);
  });

  testWidgets('预设区间只缩放视窗，不改变数据；捏合缩放回调新根数', (tester) async {
    var zoomed = 0;
    await tester.pumpWidget(
      wrap(
        PannableKlineChart(
          bars: bars(120, volume: 1000),
          visibleBars: 30,
          zoomToken: 1,
          onZoomChanged: (visible) => zoomed = visible,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel(RegExp('K 线图，共 30 根')), findsOneWidget);
    handle.dispose();

    // 双指张开放大：可见根数应变少。
    final center = tester.getCenter(find.byType(CandlestickChart));
    final first = await tester.startGesture(
      center - const Offset(50, 0),
      pointer: 1,
    );
    await tester.pump(const Duration(milliseconds: 16));
    final second = await tester.startGesture(
      center + const Offset(50, 0),
      pointer: 2,
    );
    await tester.pump(const Duration(milliseconds: 16));
    for (var step = 0; step < 8; step++) {
      await first.moveBy(const Offset(-12, 0));
      await second.moveBy(const Offset(12, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await first.up();
    await second.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(zoomed, lessThan(30));
    expect(zoomed, greaterThanOrEqualTo(8));
  });

  testWidgets('价格区高度约为成交量区的 4 倍', (tester) async {
    await tester.pumpWidget(wrap(KlineChart(bars: bars(30, volume: 1000))));
    await tester.pumpAndSettle();

    final price = tester.getSize(find.byType(CandlestickChart)).height;
    final volume = tester.getSize(find.byType(BarChart)).height;
    expect(volume, greaterThan(0));
    expect(price / volume, closeTo(4, 0.35));
  });

  testWidgets('网格线使用 chartGrid token 且不透明', (tester) async {
    await tester.pumpWidget(wrap(KlineChart(bars: bars(30, volume: 1000))));
    await tester.pumpAndSettle();
    final candle = tester.widget<CandlestickChart>(
      find.byType(CandlestickChart),
    );
    final grid = candle.data.gridData.getDrawingHorizontalLine(0);
    expect(grid.color, AppPalette.dark.chartGrid);
    expect(grid.color!.a, 1.0);
  });

  testWidgets('点按蜡烛图把 tooltipIndex 传入蜡烛图层', (tester) async {
    await tester.pumpWidget(
      wrap(
        PannableKlineChart(
          bars: bars(120, volume: 1000),
          visibleBars: 30,
          zoomToken: 1,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(find.byType(CandlestickChart)));
    await tester.pump();
    expect(tester.takeException(), isNull);
    final candle = tester.widget<CandlestickChart>(
      find.byType(CandlestickChart),
    );
    expect(candle.data.showingTooltipIndicators, isNotEmpty);
  });
}
