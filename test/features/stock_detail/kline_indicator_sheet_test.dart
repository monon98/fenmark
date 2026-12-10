import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/features/stock_detail/application/kline_indicator_prefs.dart';
import 'package:fin_pulse/features/stock_detail/presentation/widgets/kline_indicator_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget host({
    KlineIndicatorSettings? initial,
    required void Function(KlineIndicatorSettings) onSave,
  }) => MaterialApp(
    theme: AppTheme.dark(),
    home: Scaffold(
      body: KlineIndicatorSheet(
        initial: initial ?? KlineIndicatorSettings.defaults,
        onSave: (settings) async => onSave(settings),
      ),
    ),
  );

  testWidgets('默认值填充，修改 MA 与 MACD 后保存', (tester) async {
    KlineIndicatorSettings? saved;
    await tester.pumpWidget(host(onSave: (value) => saved = value));

    final ma0 = tester.widget<TextField>(
      find.byKey(const ValueKey('kline-ma-0')),
    );
    expect(ma0.controller!.text, '5');

    await tester.enterText(find.byKey(const ValueKey('kline-ma-0')), '8');
    await tester.enterText(find.byKey(const ValueKey('kline-ma-3')), '');
    await tester.enterText(find.byKey(const ValueKey('kline-macd-fast')), '10');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.maPeriods, [8, 10, 20]);
    expect(saved!.macdFast, 10);
    expect(saved!.macdSlow, 26);
  });

  testWidgets('非法输入提示错误且不保存', (tester) async {
    var saved = 0;
    await tester.pumpWidget(host(onSave: (_) => saved++));

    await tester.enterText(find.byKey(const ValueKey('kline-macd-slow')), '5');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(saved, 0);
    expect(find.textContaining('范围：MA 2–250'), findsOneWidget);
  });

  testWidgets('恢复默认回填初始值', (tester) async {
    await tester.pumpWidget(
      host(
        initial: const KlineIndicatorSettings(
          maPeriods: [3, 7],
          macdFast: 8,
          macdSlow: 17,
          macdSignal: 9,
        ),
        onSave: (_) {},
      ),
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('kline-ma-0')))
          .controller!
          .text,
      '3',
    );
    await tester.tap(find.text('恢复默认'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('kline-ma-0')))
          .controller!
          .text,
      '5',
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('kline-ma-2')))
          .controller!
          .text,
      '20',
    );
  });
}
