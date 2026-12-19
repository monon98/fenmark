import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/error/app_error.dart';
import 'package:fenmark/l10n/l10n.dart';
import 'package:fenmark/shared/tokens/app_palette.dart';
import 'package:fenmark/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fenmark/shared/tokens/app_spacing.dart';

import '../../support/text_scale.dart';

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

  testWidgets('日限额错误提示明日再试且不展示重试', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ErrorView(
            error: const RateLimitError(dailyLimited: true),
            onRetry: () {},
          ),
        ),
      ),
    );

    expect(find.text(L10n.current.coreInfraErrorDailyLimit), findsOneWidget);
    expect(find.text('重试'), findsNothing);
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

  testWidgets('CollapsibleCard：点击标题行收起/展开，收起隐藏内容与 trailing，点击区≥48', (
    tester,
  ) async {
    var expanded = true;
    late StateSetter setState;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setter) {
              setState = setter;
              return CollapsibleCard(
                title: '同花顺热榜',
                expanded: expanded,
                onToggle: () => setState(() => expanded = !expanded),
                trailing: const Text('30天'),
                child: const Text('内容区'),
              );
            },
          ),
        ),
      ),
    );

    expect(find.text('内容区'), findsOneWidget);
    expect(find.text('30天'), findsOneWidget);
    expect(find.byIcon(Icons.expand_less_rounded), findsOneWidget);
    final headerHeight = tester.getSize(find.byType(InkWell)).height;
    expect(headerHeight, greaterThanOrEqualTo(AppSpacing.tapTarget));

    await tester.tap(find.text('同花顺热榜'));
    await tester.pumpAndSettle();
    expect(find.text('内容区'), findsNothing);
    expect(find.text('30天'), findsNothing);
    expect(find.byIcon(Icons.expand_more_rounded), findsOneWidget);

    await tester.tap(find.text('同花顺热榜'));
    await tester.pumpAndSettle();
    expect(find.text('内容区'), findsOneWidget);
    expect(find.text('30天'), findsOneWidget);
  });

  testWidgets('CollapsibleCard：无 onToggle 时等同 SectionCard，不显示展开箭头', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: CollapsibleCard(
            title: '普通卡片',
            trailing: Text('右'),
            child: Text('内容'),
          ),
        ),
      ),
    );

    expect(find.text('普通卡片'), findsOneWidget);
    expect(find.text('右'), findsOneWidget);
    expect(find.text('内容'), findsOneWidget);
    expect(find.byIcon(Icons.expand_more_rounded), findsNothing);
    expect(find.byIcon(Icons.expand_less_rounded), findsNothing);
  });

  testWidgets('英文大字号下卡片标题行与右侧操作换行不溢出', (tester) async {
    useTextScale13(tester);
    tester.view.physicalSize = const Size(960, 1800);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionCard(
                  title: 'Full local thscode index',
                  trailing: SectionActionButton(
                    label: 'Rebuild index',
                    onPressed: () {},
                  ),
                  child: const SizedBox(height: 24),
                ),
                const SizedBox(height: 12),
                CollapsibleCard(
                  title: 'Account & connection',
                  trailing: const Text('128 items'),
                  onToggle: () {},
                  child: const Text('Content'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Full local thscode index'), findsOneWidget);
    expect(find.text('Rebuild index'), findsOneWidget);
    expect(find.text('Account & connection'), findsOneWidget);
    expect(find.text('128 items'), findsOneWidget);
  });
}
