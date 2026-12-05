import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/models/quote.dart';
import 'package:fin_pulse/features/stock_detail/presentation/widgets/kline_compare_chart.dart';
import 'package:fin_pulse/shared/tokens/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<Quote> bars(List<double> closes, {String thscode = '600519.SH'}) => [
    for (var i = 0; i < closes.length; i++)
      Quote(
        thscode: thscode,
        timestamp: DateTime(2026, 9, 1 + i).millisecondsSinceEpoch,
        lastPrice: closes[i],
      ),
  ];

  Widget wrap(Widget child) => MaterialApp(
    theme: AppTheme.dark(),
    home: Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: SizedBox(width: 360, child: child),
      ),
    ),
  );

  List<CompareLine> lines(AppPalette palette) => [
    CompareLine(
      label: '本股',
      bars: bars([for (var i = 0.0; i < 10; i++) 10 + i]),
      color: palette.brand,
    ),
    CompareLine(
      label: '沪深300',
      bars: bars([
        for (var i = 0.0; i < 10; i++) 100 + i,
      ], thscode: '000300.SH'),
      color: palette.warning,
    ),
  ];

  testWidgets('对比图渲染图例与区间涨跌幅', (tester) async {
    final palette = AppPalette.dark;
    await tester.pumpWidget(wrap(KlineCompareChart(lines: lines(palette))));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('本股'), findsOneWidget);
    expect(find.text('沪深300'), findsOneWidget);
    // 10 → 19 = +90%，100 → 109 = +9%。
    expect(find.text('+90.00%'), findsOneWidget);
    expect(find.text('+9.00%'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('切换算法口径不抛异常', (tester) async {
    final palette = AppPalette.dark;
    for (final metric in CompareMetric.values) {
      await tester.pumpWidget(
        wrap(KlineCompareChart(lines: lines(palette), metric: metric)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('个股不足两根时安全返回', (tester) async {
    final palette = AppPalette.dark;
    await tester.pumpWidget(
      wrap(
        KlineCompareChart(
          lines: [
            CompareLine(label: '本股', bars: bars([10]), color: palette.brand),
            CompareLine(
              label: '沪深300',
              bars: bars([100], thscode: '000300.SH'),
              color: palette.warning,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
