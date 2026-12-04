import 'package:fin_pulse/shared/widgets/name_input_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('名称输入对话框：输入后确认不抛「controller used after dispose」', (tester) async {
    String? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showNameInputDialog(
                  context,
                  title: '新建分组',
                  hint: '分组名称',
                );
              },
              child: const Text('新建'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('新建'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.enterText(find.byType(TextField), '基金');
    await tester.pump();

    // 确认后对话框退场，动画期间仍会重建 TextField —— 曾经的崩溃点。
    await tester.tap(find.text('确定'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(tester.takeException(), isNull);
    expect(result, '基金');
  });
}
