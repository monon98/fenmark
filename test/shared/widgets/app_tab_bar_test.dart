import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/shared/widgets/app_tab_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester,
  List<String> labels, {
  double width = 390,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: DefaultTabController(
        length: labels.length,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('标题'),
            bottom: AppTabBar(labels: labels),
          ),
          body: const SizedBox.shrink(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('≤4 项：等分铺满，无溢出', (tester) async {
    await _pump(tester, const ['行情', '资讯', '基本面'], width: 320);
    expect(tester.takeException(), isNull);
    final bar = tester.widget<TabBar>(find.byType(TabBar));
    expect(bar.isScrollable, isFalse);
    expect(bar.tabAlignment, TabAlignment.fill);
    final tabs = find.byType(Tab);
    expect(tabs, findsNWidgets(3));
    // Tab 自身是 shrink-wrap，等分由 TabBar 的 Expanded 单元控制：用中心点验证。
    final centers = [
      for (final label in ['行情', '资讯', '基本面'])
        tester.getCenter(find.text(label)).dx,
    ];
    expect(centers[1] - centers[0], closeTo(320 / 3, 0.5));
    expect(centers[2] - centers[1], closeTo(320 / 3, 0.5));
  });

  testWidgets('5–6 项：紧凑铺满，320 宽不溢出', (tester) async {
    await _pump(tester, const ['统计', '连板天梯', '涨停池', '跌停池', '炸板池'], width: 320);
    expect(tester.takeException(), isNull);
    final bar = tester.widget<TabBar>(find.byType(TabBar));
    expect(bar.isScrollable, isFalse);
    expect(bar.labelPadding, const EdgeInsets.symmetric(horizontal: 4));
    expect(find.text('连板天梯'), findsOneWidget);
  });

  testWidgets('>6 项：左对齐可横向滚动', (tester) async {
    await _pump(tester, const ['一', '二', '三', '四', '五', '六', '七'], width: 320);
    final bar = tester.widget<TabBar>(find.byType(TabBar));
    expect(bar.isScrollable, isTrue);
    expect(bar.tabAlignment, TabAlignment.start);
  });

  testWidgets('长标签缩放不溢出、不截断成省略号', (tester) async {
    await _pump(tester, const ['短线风向标竞价基准', '竞价机会', 'A股集合竞价快照'], width: 320);
    expect(tester.takeException(), isNull);
    expect(find.text('短线风向标竞价基准'), findsOneWidget);
    for (final text in tester.widgetList<Text>(find.byType(Text))) {
      expect(text.overflow, isNot(TextOverflow.ellipsis));
    }
  });

  testWidgets('英文 5 项 320 宽：超出可读缩放范围后改为横向滚动', (tester) async {
    await _pump(tester, const [
      'Statistics',
      'Limit-Up Ladder',
      'Limit-Up Pool',
      'Limit-Down Pool',
      'Failed Seals',
    ], width: 320);
    expect(tester.takeException(), isNull);
    final bar = tester.widget<TabBar>(find.byType(TabBar));
    expect(bar.isScrollable, isTrue);
    expect(find.text('Limit-Up Ladder'), findsOneWidget);
  });
}
