import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/shared/widgets/quote_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/text_scale.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: AppTheme.dark(),
    home: Scaffold(body: Center(child: child)),
  );

  testWidgets('InfoRow：英文窄屏大字号时标签与值上下排列', (tester) async {
    useTextScale13(tester);
    await tester.pumpWidget(
      wrap(
        const SizedBox(
          width: 320,
          child: InfoRow(label: 'Turnover rate', value: '12.34%'),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    final label = find.text('Turnover rate');
    final value = find.text('12.34%');
    expect(
      tester.getTopLeft(value).dy,
      greaterThan(tester.getTopLeft(label).dy),
    );
    expect(tester.widget<Text>(value).textAlign, TextAlign.start);
  });

  testWidgets('InfoRow：常规宽度保持左右对齐', (tester) async {
    await tester.pumpWidget(
      wrap(
        const SizedBox(
          width: 360,
          child: InfoRow(label: 'Turnover rate', value: '12.34%'),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    final label = find.text('Turnover rate');
    final value = find.text('12.34%');
    expect(
      (tester.getTopLeft(value).dy - tester.getTopLeft(label).dy).abs(),
      lessThan(1),
    );
    expect(tester.widget<Text>(value).textAlign, TextAlign.end);
  });
}
