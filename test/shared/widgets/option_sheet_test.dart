import 'package:fenmark/shared/widgets/option_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/text_scale.dart';

void main() {
  testWidgets('OptionField：点按弹出选项，选中后回调', (tester) async {
    ThemeMode? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: OptionField<ThemeMode>(
              label: '主题模式',
              valueLabel: '跟随系统',
              selected: ThemeMode.system,
              items: const [
                OptionItem(value: ThemeMode.system, label: '跟随系统'),
                OptionItem(value: ThemeMode.dark, label: '深色'),
              ],
              onChanged: (value) => picked = value,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('跟随系统'));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNWidgets(2));

    await tester.tap(find.text('深色'));
    await tester.pumpAndSettle();
    expect(picked, ThemeMode.dark);
  });

  testWidgets('OptionField：英文长文案在窄容器内不溢出', (tester) async {
    useTextScale13(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 254,
              child: OptionField<ThemeMode>(
                label: 'Display language',
                valueLabel: 'Follow system language',
                selected: ThemeMode.system,
                items: const [
                  OptionItem(
                    value: ThemeMode.system,
                    label: 'Follow system language',
                  ),
                  OptionItem(value: ThemeMode.dark, label: 'Dark'),
                ],
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Display language'), findsOneWidget);
    expect(find.text('Follow system language'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('Follow system language')).maxLines,
      isNull,
    );
  });

  testWidgets('OptionField：英文长选项在窄弹窗内换行不溢出', (tester) async {
    useTextScale13(tester);
    tester.view.physicalSize = const Size(960, 1600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 254,
              child: OptionField<ThemeMode>(
                label: 'Display language',
                valueLabel: 'English (United States)',
                selected: ThemeMode.system,
                items: const [
                  OptionItem(
                    value: ThemeMode.system,
                    label: 'English (United States)',
                    hint: 'Use English for all interface text',
                  ),
                  OptionItem(value: ThemeMode.dark, label: 'Dark'),
                ],
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('English (United States)'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Use English for all interface text'), findsOneWidget);
  });
}
