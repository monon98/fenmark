import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/shared/widgets/top_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('顶部轻提示：显示后自动消失，不阻塞页面', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showTopToast(context, '已加入自选'),
              child: const Text('加入'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('加入'));
    await tester.pump();
    expect(find.text('已加入自选'), findsOneWidget);

    // 提示在 1.6s 后自动淡出并移除。
    await tester.pump(const Duration(milliseconds: 1800));
    expect(find.text('已加入自选'), findsNothing);
  });
}
