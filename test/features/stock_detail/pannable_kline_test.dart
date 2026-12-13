import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/features/stock_detail/presentation/widgets/kline_chart.dart';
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

  testWidgets('滑到最早后右拖触发续拉，同一次加载只触发一次', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      wrap(PannableKlineChart(bars: bars(120), onLoadEarlier: () => calls++)),
    );
    await tester.pumpAndSettle();

    // 每次拖动约平移 30 根，拖到最早需要 3 次。
    for (var i = 0; i < 3; i++) {
      await tester.drag(find.byType(PannableKlineChart), const Offset(400, 0));
      await tester.pumpAndSettle();
    }
    expect(calls, 1);

    // 起点已在最早，再拖也不重复请求。
    await tester.drag(find.byType(PannableKlineChart), const Offset(120, 0));
    await tester.pumpAndSettle();
    expect(calls, 1);
  });

  testWidgets('头部补入更早数据后视窗不跳、可继续右拖', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      wrap(PannableKlineChart(bars: bars(120), onLoadEarlier: () => calls++)),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.drag(find.byType(PannableKlineChart), const Offset(400, 0));
      await tester.pumpAndSettle();
    }
    expect(calls, 1);

    // 模拟父级把更早的 60 根拼到头部（长度 120 → 180）。
    final older = bars(60);
    final shifted = [
      for (final bar in older)
        Quote(
          thscode: bar.thscode,
          timestamp: bar.timestamp! - 60 * 86400000,
          openPrice: bar.openPrice,
          highPrice: bar.highPrice,
          lowPrice: bar.lowPrice,
          lastPrice: bar.lastPrice,
          volume: bar.volume,
        ),
      ...bars(120),
    ];
    await tester.pumpWidget(
      wrap(PannableKlineChart(bars: shifted, onLoadEarlier: () => calls++)),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(CandlestickChart), findsOneWidget);
    // 数据增长后允许再次续拉（再拖一屏到更早）。
    for (var i = 0; i < 3; i++) {
      await tester.drag(find.byType(PannableKlineChart), const Offset(400, 0));
      await tester.pumpAndSettle();
    }
    expect(calls, 2);
  });

  testWidgets('父级用同内容新列表重建时保持当前视窗（修复拖拽抖动）', (tester) async {
    var start = -1;
    var end = -1;
    final base = bars(120);
    Widget host(List<Quote> data) => wrap(
      PannableKlineChart(
        bars: data,
        onWindowChanged: (s, e) {
          start = s;
          end = e;
        },
      ),
    );

    await tester.pumpWidget(host(base));
    await tester.pumpAndSettle();
    expect(start, 60, reason: '默认 60 根窗口应定位在最新端');
    expect(end, 119);

    await tester.drag(find.byType(PannableKlineChart), const Offset(300, 0));
    await tester.pumpAndSettle();
    final draggedStart = start;
    expect(draggedStart, lessThan(60), reason: '向右拖应看到更早数据');

    // 详情页每次 build 都会拼新 List（同长度、同时间戳），视窗不能被重置回最新端。
    await tester.pumpWidget(host(List<Quote>.of(base)));
    await tester.pumpAndSettle();
    expect(start, draggedStart, reason: '同内容重建不应把视窗打回最新端');
    expect(tester.takeException(), isNull);
  });
}
