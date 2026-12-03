import 'package:fin_pulse/app/theme/app_theme.dart';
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
    expect(
      find.bySemanticsLabel(RegExp('K 线图，共 30 根')),
      findsOneWidget,
    );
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
}
