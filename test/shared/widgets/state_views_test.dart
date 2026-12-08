import 'package:fin_pulse/core/error/app_error.dart';
import 'package:fin_pulse/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fin_pulse/shared/tokens/app_spacing.dart';

void main() {
  testWidgets('401 展示「检查 API Key」入口，点击触发回调', (tester) async {
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ErrorView(
            error: const AuthError(code: 401),
            onOpenSettings: () => opened = true,
          ),
        ),
      ),
    );

    expect(find.text('检查 API Key'), findsOneWidget);
    expect(find.text('重试'), findsNothing);

    await tester.tap(find.text('检查 API Key'));
    expect(opened, isTrue);
  });

  testWidgets('普通网络错误只展示重试', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ErrorView(
            error: const NetworkError(),
            onRetry: () => retried = true,
            onOpenSettings: () {},
          ),
        ),
      ),
    );

    expect(find.text('检查 API Key'), findsNothing);

    await tester.tap(find.text('重试'));
    expect(retried, isTrue);
  });

  testWidgets('区块标题的查看全部按钮压到 32 高，标题与按钮同行居中', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SectionCard(
            title: '近期数据',
            trailing: SectionActionButton(label: '查看全部', onPressed: () {}),
            child: const SizedBox(height: 64),
          ),
        ),
      ),
    );

    final button = tester.getSize(find.byType(TextButton));
    expect(button.height, lessThanOrEqualTo(AppSpacing.xxl + 0.01));
    final title = tester.getRect(find.text('近期数据'));
    final label = tester.getRect(find.text('查看全部'));
    expect((title.center.dy - label.center.dy).abs(), lessThan(4));
  });
}
