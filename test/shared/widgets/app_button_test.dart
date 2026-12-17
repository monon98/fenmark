import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/shared/widgets/app_button.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/text_scale.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    home: Scaffold(body: Center(child: child)),
  );

  testWidgets('三级按钮使用不同组件', (tester) async {
    await tester.pumpWidget(
      wrap(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppButton('保存', onPressed: () {}),
            AppButton(
              '导出',
              variant: AppButtonVariant.secondary,
              onPressed: () {},
            ),
            AppButton('更换', variant: AppButtonVariant.text, onPressed: () {}),
          ],
        ),
      ),
    );
    expect(find.widgetWithText(FilledButton, '保存'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, '导出'), findsOneWidget);
    expect(find.widgetWithText(TextButton, '更换'), findsOneWidget);
  });

  testWidgets('loading 显示进度且不可点击', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      wrap(AppButton('提交', loading: true, onPressed: () => tapped = true)),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(FilledButton));
    expect(tapped, isFalse);
  });

  testWidgets('expanded 撑满可用宽度', (tester) async {
    await tester.pumpWidget(
      wrap(
        Padding(
          padding: const EdgeInsets.all(24),
          child: AppButton('运行', expanded: true, onPressed: () {}),
        ),
      ),
    );
    final buttonSize = tester.getSize(find.byType(FilledButton));
    expect(buttonSize.width, greaterThan(300));
  });

  testWidgets('空 onPressed 时禁用', (tester) async {
    await tester.pumpWidget(wrap(AppButton('禁用', onPressed: null)));
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('桌面平台三档按钮点击区仍 ≥48', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppButton('保存', onPressed: () {}),
                AppButton(
                  '导出',
                  variant: AppButtonVariant.secondary,
                  onPressed: () {},
                ),
                AppButton(
                  '更换',
                  variant: AppButtonVariant.text,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );

    for (final type in [FilledButton, OutlinedButton, TextButton]) {
      final size = tester.getSize(find.byType(type));
      expect(size.height, greaterThanOrEqualTo(48), reason: '$type 高度');
      expect(size.width, greaterThanOrEqualTo(48), reason: '$type 宽度');
    }
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('英文长文案在窄按钮内换行不溢出', (tester) async {
    useTextScale13(tester);
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 200,
          child: AppButton(
            'Rebuild the local thscode index',
            expanded: true,
            onPressed: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Rebuild the local thscode index'), findsOneWidget);
  });

  testWidgets('按钮在 Row 无界位置不抛 unbounded flex 异常', (tester) async {
    await tester.pumpWidget(
      wrap(
        Row(
          children: [
            const Expanded(child: Text('Title')),
            AppButton('Download database backup', onPressed: () {}),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Download database backup'), findsOneWidget);
  });

  testWidgets('AppButtonWrap：窄容器内多个英文按钮换行不溢出', (tester) async {
    useTextScale13(tester);
    await tester.pumpWidget(
      wrap(
        SizedBox(
          width: 220,
          child: AppButtonWrap(
            children: [
              AppButton(
                'Download local database',
                variant: AppButtonVariant.secondary,
                onPressed: () {},
              ),
              AppButton(
                'Restore local database',
                variant: AppButtonVariant.secondary,
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Download local database'), findsOneWidget);
    expect(find.text('Restore local database'), findsOneWidget);
  });
}
