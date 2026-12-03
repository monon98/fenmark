import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/config/market_indices.dart';
import 'package:fin_pulse/core/models/quote.dart';
import 'package:fin_pulse/features/market/application/market_controller.dart';
import 'package:fin_pulse/features/market/presentation/market_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 市场页卡片是固定宽高比的网格，最容易出现「BOTTOM OVERFLOWED」。
/// 这里用窄屏（360dp）把最坏情况钉住：卡片内容多点、字号不变时也不能溢出。
class _FakeMarketController extends MarketViewController {
  @override
  Future<MarketView> build() async => _view();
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
  Future<void> pumpMarket(WidgetTester tester, {required Size size}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          marketViewControllerProvider.overrideWith(_FakeMarketController.new),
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
}
