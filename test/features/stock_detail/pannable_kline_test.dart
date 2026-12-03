import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/models/quote.dart';
import 'package:fin_pulse/features/stock_detail/presentation/widgets/kline_chart.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 「向前滚动」只做视窗平移：已加载区间内左右拖动，不触发网络。
void main() {
  List<Quote> bars(int count) => [
    for (var i = 0; i < count; i++)
      Quote(
        thscode: '600519.SH',
        timestamp: DateTime(
          2025,
          1,
          1,
        ).add(Duration(days: i)).millisecondsSinceEpoch,
        openPrice: 1500 + i.toDouble(),
        highPrice: 1520 + i.toDouble(),
        lowPrice: 1490 + i.toDouble(),
        lastPrice: 1510 + i.toDouble(),
        volume: 1000.0 + i,
      ),
  ];

  Widget wrap(Widget child) => MaterialApp(
    theme: AppTheme.dark(),
    home: Scaffold(body: child),
  );

  testWidgets('数据多于视窗时可右滑看到更早，且不抛异常', (tester) async {
    await tester.pumpWidget(wrap(PannableKlineChart(bars: bars(120))));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(CandlestickChart), findsOneWidget);
    // 拖动提示已按用户反馈移除，只保留纯手势。
    expect(find.text('← 右滑看更早'), findsNothing);

    await tester.drag(find.byType(CandlestickChart), const Offset(180, 0));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('← 右滑看更早'), findsNothing);
  });

  testWidgets('数据不足一屏时拖动无副作用', (tester) async {
    await tester.pumpWidget(wrap(PannableKlineChart(bars: bars(20))));
    await tester.pumpAndSettle();
    expect(find.text('已到最早'), findsNothing);
    await tester.drag(find.byType(CandlestickChart), const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
