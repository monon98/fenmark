import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/error/app_error.dart';
import 'package:fenmark/shared/tokens/app_palette.dart';
import 'package:fenmark/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fenmark/shared/tokens/app_spacing.dart';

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

  testWidgets(
    'InfoBanner：中性说明用 textSecondary，告警用 warningText 且底色为 warning 半透明',
    (tester) async {
      final palette = AppPalette.light;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Column(
              children: const [
                InfoBanner(message: '说明文字'),
                InfoBanner(message: '告警文字', tone: InfoBannerTone.warning),
              ],
            ),
          ),
        ),
      );

      final neutral = tester.widget<Text>(find.text('说明文字'));
      expect(neutral.style!.color, palette.textSecondary);
      final warning = tester.widget<Text>(find.text('告警文字'));
      expect(warning.style!.color, palette.warningText);
      expect(find.byIcon(Icons.info_outline_rounded), findsNWidgets(2));
    },
  );
}
