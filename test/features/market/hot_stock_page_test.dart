import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/models/special_market.dart';
import 'package:fin_pulse/features/market/application/special_data_providers.dart';
import 'package:fin_pulse/features/market/presentation/special_data_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('热股榜：渲染排名、名称、热度与排名趋势', (tester) async {
    final items = [
      const HotStock(
        thscode: '600519.SH',
        name: '贵州茅台',
        rank: 1,
        heat: 482731,
        rankChange: 2,
        rankTrend: 'up',
      ),
      const HotStock(
        thscode: '300750.SZ',
        name: '宁德时代',
        rank: 2,
        heat: 210000,
        rankChange: 1,
        rankTrend: 'down',
      ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hotStockListProvider.overrideWith((ref, period) async => items),
          skyrocketListProvider.overrideWith(
            (ref, period) async => const <HotStock>[],
          ),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const HotStockPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('热股榜'));
    await tester.pumpAndSettle();

    expect(find.text('同花顺热榜'), findsOneWidget);
    expect(find.text('热股榜'), findsOneWidget);
    expect(find.text('贵州茅台'), findsOneWidget);
    expect(find.text('宁德时代'), findsOneWidget);
    expect(find.text('↑2'), findsOneWidget);
    expect(find.text('↓1'), findsOneWidget);
    // 热度按万/亿格式化展示。
    expect(find.textContaining('热度'), findsNWidgets(2));
  });

  testWidgets('同花顺热榜：历史排行默认最近可查日并渲染排名', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          skyrocketListProvider.overrideWith(
            (ref, period) async => const <HotStock>[],
          ),
          hotStockListProvider.overrideWith(
            (ref, period) async => const <HotStock>[],
          ),
          hotStockHistoryProvider.overrideWith(
            (ref, date) async => const HotStockHistory(
              date: '2026-12-05',
              items: [HotStock(thscode: '600519.SH', name: '贵州茅台', rank: 1)],
            ),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const HotStockPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('历史排行'));
    await tester.pumpAndSettle();

    expect(find.text('贵州茅台'), findsOneWidget);
    expect(find.text('选择日期'), findsOneWidget);
  });
}
