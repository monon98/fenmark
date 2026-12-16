import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/features/stock_detail/presentation/widgets/kline_weekly_overview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Quote _bar(DateTime day, {double base = 10}) => Quote(
  thscode: '600519.SH',
  timestamp: day.millisecondsSinceEpoch,
  lastPrice: base,
  openPrice: base,
  highPrice: base + 0.5,
  lowPrice: base - 0.5,
);

/// 从周一 2026-12-07 起生成 n 个交易日（跳过周末）。
List<Quote> _tradingDays(int n) {
  final bars = <Quote>[];
  var day = DateTime(2026, 12, 7);
  while (bars.length < n) {
    if (day.weekday <= DateTime.friday) {
      bars.add(_bar(day, base: 10 + bars.length.toDouble()));
    }
    day = day.add(const Duration(days: 1));
  }
  return bars;
}

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.dark(),
  home: Scaffold(body: SizedBox(width: 360, child: child)),
);

void main() {
  test('weeksOf 按自然周聚合日线（周一为起点）', () {
    final weeks = KlineWeeklyOverview.weeksOf(_tradingDays(10));
    expect(weeks, hasLength(2));
    expect(weeks.first, (start: 0, end: 4));
    expect(weeks.last, (start: 5, end: 9));
  });

  testWidgets('点选周线概览回调该周区间', (tester) async {
    final bars = _tradingDays(15);
    (int, int)? selected;
    await tester.pumpWidget(
      _wrap(
        KlineWeeklyOverview(
          dailyBars: bars,
          onSelect: (start, end) => selected = (start, end),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final rect = tester.getRect(find.byType(KlineWeeklyOverview));
    // 第三周的中间位置 → 第三周（下标 10..14）。
    await tester.tapAt(Offset(rect.left + rect.width * 0.85, rect.center.dy));
    await tester.pump();
    expect(selected, (10, 14));
  });

  testWidgets('不足两周时不展示', (tester) async {
    await tester.pumpWidget(
      _wrap(KlineWeeklyOverview(dailyBars: _tradingDays(5))),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(KlineWeeklyOverview)).height, 0);
  });

  testWidgets('选中周高亮不抛异常', (tester) async {
    final bars = _tradingDays(10);
    await tester.pumpWidget(
      _wrap(KlineWeeklyOverview(dailyBars: bars, selectedWeekStart: 5)),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('周线概览暴露可读语义摘要', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _wrap(KlineWeeklyOverview(dailyBars: _tradingDays(10))),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('周线概览，共 2 周')), findsOneWidget);
    handle.dispose();
  });
}
