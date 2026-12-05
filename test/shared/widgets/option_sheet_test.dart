import 'package:fin_pulse/shared/widgets/option_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
