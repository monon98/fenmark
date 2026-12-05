import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/shared/tokens/app_palette.dart';
import 'package:fin_pulse/core/models/quote.dart';
import 'package:fin_pulse/features/stock_detail/presentation/widgets/kline_chart.dart';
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

  testWidgets('区间视图 fitAll 整段一屏画全且不触发续拉', (tester) async {
    var earlierCalls = 0;
    await tester.pumpWidget(
      wrap(
        PannableKlineChart(
          bars: bars(120, volume: 1000),
          fitAll: true,
          onLoadEarlier: () => earlierCalls++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final handle = tester.ensureSemantics();
    // 视窗模式只会画 60 根；fitAll 应画全 120 根。
    expect(find.bySemanticsLabel(RegExp('K 线图，共 120 根')), findsOneWidget);
    handle.dispose();
    await tester.drag(find.byType(KlineChart), const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(earlierCalls, 0);
  });
}
