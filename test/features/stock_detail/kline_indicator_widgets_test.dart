import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/features/stock_detail/application/kline_indicator_prefs.dart';
import 'package:fenmark/features/stock_detail/application/kline_indicators.dart';
import 'package:fenmark/features/stock_detail/presentation/widgets/kline_chart.dart';
import 'package:fenmark/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Quote _bar(int index) {
  final close = 10.0 + index;
  return Quote(
    thscode: 'TEST',
    lastPrice: close,
    openPrice: close,
    highPrice: close + 0.5,
    lowPrice: close - 0.5,
    volume: 100,
  );
}

Future<void> _pumpChart(
  WidgetTester tester,
  List<Quote> bars, {
  required IndicatorId overlay,
  required KlineIndicatorSettings settings,
}) async {
  final bundle = IndicatorBundle(
    totalBars: bars.length,
    overlay: computeKlineIndicator(bars, overlay, settings.paramsOf(overlay)),
    panes: <IndicatorResult>[
      for (final id in settings.panes)
        computeKlineIndicator(bars, id, settings.paramsOf(id)),
    ],
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark(),
      home: Scaffold(
        body: SizedBox(
          width: 800,
          height: 600,
          child: KlineChart(
            bars: bars,
            height: 600,
            interactive: false,
            indicatorBundle: bundle,
            indicatorSettings: settings,
            indicatorBars: bars,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('历史不足时主图叠加不绘制、图例与副图显示占位', (tester) async {
    final shortBars = <Quote>[for (var i = 0; i < 10; i++) _bar(i)];
    final settings = KlineIndicatorSettings(
      selectedOverlay: IndicatorId.boll,
      panes: const <IndicatorId>[IndicatorId.rsi],
    );

    await _pumpChart(
      tester,
      shortBars,
      overlay: IndicatorId.boll,
      settings: settings,
    );
    expect(find.byKey(const ValueKey('kline-managed-overlay')), findsNothing);
    expect(
      find.text(L10n.current.stockIndicatorInsufficientBars(24)),
      findsOneWidget,
    );
    // BOLL 三条线与 RSI 三条线都不足历史，图例数值统一为 `--`。
    expect(find.text('--'), findsNWidgets(6));

    final longBars = <Quote>[for (var i = 0; i < 30; i++) _bar(i)];
    await _pumpChart(
      tester,
      longBars,
      overlay: IndicatorId.boll,
      settings: settings,
    );
    expect(find.byKey(const ValueKey('kline-managed-overlay')), findsOneWidget);
    expect(
      find.text(L10n.current.stockIndicatorInsufficientBars(24)),
      findsNothing,
    );
    expect(find.text('--'), findsNothing);
  });
}
