import 'package:fenmark/features/stock_detail/presentation/widgets/kline_options_layout.dart';
import 'package:fenmark/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/text_scale.dart';

void main() {
  tearDown(() => L10n.use(const Locale('zh')));

  Future<void> pumpLayout(WidgetTester tester, {double width = 320}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: KlineOptionsLayout(
                fields: const [
                  SizedBox(key: Key('field-0'), height: 40),
                  SizedBox(key: Key('field-1'), height: 40),
                  SizedBox(key: Key('field-2'), height: 40),
                  SizedBox(key: Key('field-3'), height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('英文：K 线图选项每行一个并铺满可用宽度', (tester) async {
    L10n.use(const Locale('en'));
    await pumpLayout(tester);

    final rects = [
      for (var i = 0; i < 4; i++) tester.getRect(find.byKey(Key('field-$i'))),
    ];
    for (final rect in rects) {
      expect(rect.width, closeTo(320, 0.01));
    }
    for (var i = 1; i < rects.length; i++) {
      expect(rects[i].top, greaterThan(rects[i - 1].bottom));
    }
  });

  testWidgets('中文：K 线图选项保持一行两个', (tester) async {
    L10n.use(const Locale('zh'));
    await pumpLayout(tester);

    final first = tester.getRect(find.byKey(const Key('field-0')));
    final second = tester.getRect(find.byKey(const Key('field-1')));
    final third = tester.getRect(find.byKey(const Key('field-2')));
    expect(first.width, closeTo((320 - 8) / 2, 0.01));
    expect(first.top, second.top);
    expect(third.top, greaterThan(first.bottom));
  });

  testWidgets('中文窄屏（256）或大字体（1.3×）改为一列，避免选项文字换行', (tester) async {
    L10n.use(const Locale('zh'));
    await pumpLayout(tester, width: 256);

    final first = tester.getRect(find.byKey(const Key('field-0')));
    final second = tester.getRect(find.byKey(const Key('field-1')));
    expect(first.width, closeTo(256, 0.01));
    expect(second.top, greaterThan(first.bottom));

    useTextScale13(tester);
    await pumpLayout(tester, width: 320);
    final wideFirst = tester.getRect(find.byKey(const Key('field-0')));
    final wideSecond = tester.getRect(find.byKey(const Key('field-1')));
    expect(wideFirst.width, closeTo(320, 0.01));
    expect(wideSecond.top, greaterThan(wideFirst.bottom));
  });
}
