import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/config/market_clock.dart';
import 'package:fenmark/core/config/market_indices.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/features/market/application/market_controller.dart';
import 'package:fenmark/features/market/data/market_index_prefs.dart';
import 'package:fenmark/features/market/presentation/market_page.dart';
import 'package:fenmark/l10n/l10n.dart';
import 'package:fenmark/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/text_scale.dart';

/// 市场页卡片是固定宽高比的网格，最容易出现「BOTTOM OVERFLOWED」。
/// 这里用窄屏（360dp）把最坏情况钉住：卡片内容多点、字号不变时也不能溢出。
class _FakeMarketController extends MarketViewController {
  @override
  Future<MarketView> build() async => _view();
}

class _FixedColumns extends MarketIndexColumns {
  _FixedColumns(this.columns);

  final int columns;

  @override
  Future<int> build() async => columns;
}

MarketView _view() => MarketView(
  asOf: DateTime(2026, 12, 3, 15, 0),
  indices: [
    for (final (i, item) in kMarketIndices.indexed)
      MarketIndex(
        thscode: item.code,
        name: item.name,
        quote: Quote(
          thscode: item.code,
          // 用最长的数字形态（三位数 + 两位小数 + 千分位）。
          lastPrice: 3999.99 + i.toDouble(),
          priceChange: 123.45,
          priceChangeRatioPct: 3.21,
        ),
      ),
  ],
);

void main() {
  Future<void> pumpMarket(
    WidgetTester tester, {
    required Size size,
    int columns = 2,
    Locale locale = const Locale('zh'),
  }) async {
    L10n.use(locale);
    addTearDown(() => L10n.use(const Locale('zh')));
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          marketViewControllerProvider.overrideWith(_FakeMarketController.new),
          marketIndexColumnsProvider.overrideWith(() => _FixedColumns(columns)),
        ],
        child: MaterialApp(theme: AppTheme.dark(), home: const MarketPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('窄屏（360dp）指数卡片不溢出', (tester) async {
    await pumpMarket(tester, size: const Size(1080, 2340));
    expect(tester.takeException(), isNull);
  });

  testWidgets('窄屏（360dp）数据时间仍在编辑图标旁', (tester) async {
    await pumpMarket(tester, size: const Size(1080, 2340));
    final dateY = tester
        .getCenter(find.textContaining(MarketClock.status().label))
        .dy;
    final iconY = tester.getCenter(find.byIcon(Icons.tune)).dy;
    expect(dateY, closeTo(iconY, 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('常规屏（412dp）指数卡片不溢出', (tester) async {
    await pumpMarket(tester, size: const Size(1236, 2748));
    expect(tester.takeException(), isNull);
  });

  testWidgets('价格使用等宽数字（tabular figures）', (tester) async {
    await pumpMarket(tester, size: const Size(1236, 2748));
    final price = tester.widget<Text>(find.text('3,999.99'));
    final features = price.style?.fontFeatures;
    expect(features, isNotNull, reason: '价格文本必须声明 fontFeatures');
    expect(
      features!.any((f) => f.feature == 'tnum'),
      isTrue,
      reason: '价格需要 tabular figures 才能纵向对齐',
    );
  });

  testWidgets('展示设置弹窗正文与标题左对齐、无额外缩进', (tester) async {
    await pumpMarket(tester, size: const Size(1080, 2340));
    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('展示设置'), findsOneWidget);
    final titleLeft = tester.getTopLeft(find.text('展示设置')).dx;
    final perRowLeft = tester.getTopLeft(find.text('每行展示')).dx;
    final tile = find.byType(CheckboxListTile).first;
    expect(perRowLeft, closeTo(titleLeft, 0.5));
    expect(tester.getTopLeft(tile).dx, closeTo(titleLeft, 0.5));
  });

  testWidgets('三列：前三张卡片排在同一行且不溢出', (tester) async {
    await pumpMarket(tester, size: const Size(1236, 2748), columns: 3);
    expect(tester.takeException(), isNull);
    final first = tester.getTopLeft(find.text('上证指数')).dy;
    final second = tester.getTopLeft(find.text('深证成指')).dy;
    final third = tester.getTopLeft(find.text('创业板指')).dy;
    expect(second, closeTo(first, 1));
    expect(third, closeTo(first, 1));
  });

  testWidgets('标题、数据时间与编辑图标垂直居中对齐', (tester) async {
    await pumpMarket(tester, size: const Size(1236, 2748));
    final titleY = tester.getCenter(find.text('大盘指数')).dy;
    final dateFinder = find.textContaining(MarketClock.status().label);
    final dateY = tester.getCenter(dateFinder).dy;
    final iconY = tester.getCenter(find.byIcon(Icons.tune)).dy;
    expect(dateY, closeTo(titleY, 2));
    expect(iconY, closeTo(titleY, 2));
    // 数据时间保持整行单行文本，不被挤压成省略号。
    final dateText = tester.widget<Text>(dateFinder);
    expect(dateText.overflow, isNull);
    expect(dateText.maxLines, isNull);
    // 区块标题字号 18，避免和正文混在一起。
    final titleText = tester.widget<Text>(find.text('大盘指数'));
    expect(titleText.style?.fontSize, greaterThanOrEqualTo(18));
  });

  /// 市场页是长列表，下面几块默认在首屏之外，先滚动到目标再断言。
  Future<void> scrollTo(WidgetTester tester, Finder target) async {
    await tester.scrollUntilVisible(
      target,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('热门入口以 2×2 宫格展示，每行两项', (tester) async {
    await pumpMarket(tester, size: const Size(1236, 2748));
    await scrollTo(tester, find.text('涨跌停专题'));
    expect(tester.takeException(), isNull);
    for (final title in ['涨跌停专题', '同花顺热榜', '龙虎榜', '集合竞价']) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
    final firstY = tester.getTopLeft(find.text('涨跌停专题')).dy;
    final secondY = tester.getTopLeft(find.text('同花顺热榜')).dy;
    final thirdY = tester.getTopLeft(find.text('龙虎榜')).dy;
    expect(secondY, closeTo(firstY, 1));
    expect(thirdY, greaterThan(firstY + 20));
  });

  testWidgets('更多入口默认收起，点击后展开三组', (tester) async {
    await pumpMarket(tester, size: const Size(1236, 2748));
    await scrollTo(tester, find.text('更多市场数据'));
    expect(find.textContaining('· 6'), findsOneWidget);
    expect(find.text('异动'), findsNothing);
    await tester.tap(find.text('更多市场数据'));
    await tester.pumpAndSettle();
    for (final title in ['异动', '期货仓单', '新股与募资', 'QDII 额度', '基金回测', '批量对比']) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
    expect(tester.takeException(), isNull);
    final qdiiY = tester.getTopLeft(find.text('QDII 额度')).dy;
    final compareY = tester.getTopLeft(find.text('批量对比')).dy;
    final backtestY = tester.getTopLeft(find.text('基金回测')).dy;
    expect(backtestY, greaterThan(compareY), reason: '基金回测归入工具组，排在批量对比之后');
    expect(backtestY, lessThan(compareY + 90), reason: '基金回测与批量对比同组相邻');
    expect(qdiiY, lessThan(backtestY), reason: '基金回测不应留在发行与基金组');
  });

  testWidgets('指数总览与全部大盘指数入口都在', (tester) async {
    await pumpMarket(tester, size: const Size(1236, 2748));
    await scrollTo(tester, find.text('全部大盘指数'));
    expect(find.text('全部大盘指数'), findsOneWidget);
    expect(find.text('指数总览'), findsOneWidget);
    // 「全部大盘指数」在前、「指数总览」在后，两者都比正文大一号。
    final broadX = tester.getTopLeft(find.text('全部大盘指数')).dx;
    final overviewX = tester.getTopLeft(find.text('指数总览')).dx;
    expect(broadX, lessThan(overviewX));
    final link = tester.widget<Text>(find.text('指数总览'));
    expect(link.style?.fontSize, greaterThanOrEqualTo(16));
    expect(tester.takeException(), isNull);
  });

  testWidgets('市场数据区不使用卡片包裹', (tester) async {
    await pumpMarket(tester, size: const Size(1236, 2748));
    await scrollTo(tester, find.text('市场数据'));
    expect(find.text('市场数据'), findsOneWidget);
    expect(
      find.ancestor(of: find.text('市场数据'), matching: find.byType(SectionCard)),
      findsNothing,
    );
    final header = tester.widget<Text>(find.text('市场数据'));
    expect(header.style?.fontSize, greaterThanOrEqualTo(18));
  });

  testWidgets('关于数据默认收起，点开后显示缓存说明', (tester) async {
    await pumpMarket(tester, size: const Size(1236, 2748));
    await scrollTo(tester, find.text('关于数据'));
    expect(find.text('数据来源与缓存说明'), findsOneWidget);
    expect(find.textContaining('盘中缓存'), findsNothing);
    await tester.tap(find.text('关于数据'));
    await tester.pumpAndSettle();
    expect(find.textContaining('盘中缓存 30 秒'), findsOneWidget);
  });
  testWidgets('大字体（1.3×）窄屏（360dp）指数卡片不溢出', (tester) async {
    useTextScale13(tester);
    await pumpMarket(tester, size: const Size(1080, 2340));
    expect(tester.takeException(), isNull);
  });

  testWidgets('英文大字体（1.3×）窄屏（320dp）市场页不溢出', (tester) async {
    useTextScale13(tester);
    await pumpMarket(
      tester,
      size: const Size(960, 2080),
      locale: const Locale('en'),
    );
    expect(find.text('Major Indices'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('英文大字体（1.3×）窄屏（320dp）市场入口卡片换行不溢出', (tester) async {
    useTextScale13(tester);
    await pumpMarket(
      tester,
      size: const Size(960, 2600),
      locale: const Locale('en'),
    );
    await scrollTo(tester, find.text('Limit-Up & Limit-Down'));
    expect(tester.takeException(), isNull);
    expect(find.text('Limit-Up & Limit-Down'), findsOneWidget);
    expect(find.text('Call Auction'), findsOneWidget);
  });
}
