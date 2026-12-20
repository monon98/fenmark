import 'package:fenmark/shared/widgets/app_dialog.dart';
import 'package:fenmark/shared/widgets/app_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/text_scale.dart';

/// 统一对话框 / 弹层的骨架：确认弹窗的两种结果、弹层标题与返回值。
void main() {
  Widget host(Widget child) => MaterialApp(home: Scaffold(body: child));

  testWidgets('showAppConfirmDialog：确认返回 true，取消返回 false', (tester) async {
    late bool result;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showAppConfirmDialog(
                context: context,
                title: '删除自选',
                message: '确定删除吗？',
                confirmLabel: '删除',
              );
            },
            child: const Text('打开'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(find.text('删除自选'), findsOneWidget);
    expect(find.text('确定删除吗？'), findsOneWidget);

    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();
    expect(result, isTrue);

    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('showAppSheet：返回业务值，标题可带副标题', (tester) async {
    String? picked;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              picked = await showAppSheet<String>(
                context: context,
                builder: (sheetContext) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppSheetTitle(title: '排序分组', subtitle: '拖动调整顺序'),
                    TextButton(
                      onPressed: () => Navigator.of(sheetContext).pop('ok'),
                      child: const Text('确定'),
                    ),
                  ],
                ),
              );
            },
            child: const Text('打开'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(find.text('排序分组'), findsOneWidget);
    expect(find.text('拖动调整顺序'), findsOneWidget);
    final titleStyle = tester.widget<Text>(find.text('排序分组')).style;
    expect(titleStyle?.fontSize, 18);
    expect(titleStyle?.fontWeight, FontWeight.w600);
    expect(tester.widget<Text>(find.text('拖动调整顺序')).style?.fontSize, 12);

    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(picked, 'ok');
  });

  testWidgets('英文大字号下确认弹窗按钮换行不溢出', (tester) async {
    useTextScale13(tester);
    tester.view.physicalSize = const Size(960, 1800);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    late bool result;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showAppConfirmDialog(
                context: context,
                title: 'Restore local database',
                message: 'This replaces all local data.',
                confirmLabel: 'Restore database backup',
                cancelLabel: 'Keep current data',
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Restore database backup'), findsOneWidget);
    await tester.tap(find.text('Restore database backup'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('showAppSheet：键盘弹起时内容区保持在键盘上方且仍可滚动', (tester) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppSheet<void>(
              context: context,
              builder: (_) => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AppSheetTitle(title: '编辑指标'),
                  Flexible(
                    child: SingleChildScrollView(
                      key: const ValueKey('test-sheet-scroll'),
                      child: Column(
                        children: [
                          for (var i = 0; i < 20; i++)
                            SizedBox(height: 48, child: Text('输入项-$i')),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            child: const Text('打开'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    final scroll = find.byKey(const ValueKey('test-sheet-scroll'));
    expect(tester.getRect(scroll).height, greaterThan(100));

    // 模拟横屏数字键盘弹起 200 像素。
    tester.view.viewInsets = const FakeViewPadding(bottom: 200);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final visibleRect = tester.getRect(scroll);
    expect(visibleRect.top, greaterThanOrEqualTo(0));
    expect(visibleRect.bottom, lessThanOrEqualTo(160));
    expect(visibleRect.height, greaterThan(30));

    await tester.ensureVisible(find.text('输入项-19'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final lastRect = tester.getRect(find.text('输入项-19'));
    expect(lastRect.bottom, lessThanOrEqualTo(160));
  });
}
