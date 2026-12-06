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
        overrides: [hotStockListProvider.overrideWith((ref) async => items)],
        child: MaterialApp(theme: AppTheme.light(), home: const HotStockPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('热股榜'), findsOneWidget);
    expect(find.text('贵州茅台'), findsOneWidget);
    expect(find.text('宁德时代'), findsOneWidget);
    expect(find.text('↑2'), findsOneWidget);
    expect(find.text('↓1'), findsOneWidget);
    // 热度按万/亿格式化展示。
    expect(find.textContaining('热度'), findsNWidgets(2));
  });

  testWidgets('新股日历：空列表展示空态', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ipoCalendarProvider.overrideWith((ref, query) async => const []),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const IpoCalendarPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('新股日历'), findsOneWidget);
    expect(find.text('该阶段暂无新股'), findsOneWidget);
  });

  testWidgets('涨跌停专题：统计含封板率与精确连板分布', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          limitUpStatisticsProvider.overrideWith(
            (ref) async => const LimitUpStatistics(
              tradeDate: '2026-12-05',
              sealRate: 0.6479,
              limitUpStockCount: 62,
              touchedLimitUpStockCount: 84,
              openStockCount: 22,
              pageBoards: [BoardLevelStat(boardLevel: 'one', stockCount: 40)],
              exactBoards: [ExactBoardStat(boardNum: 2, stockCount: 5)],
            ),
          ),
          limitUpLadderProvider.overrideWith(
            (ref) async => const LimitUpLadder(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const LimitUpTopicPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('涨跌停专题'), findsOneWidget);
    // 比例不带正号，避免出现「+64.79%」。
    expect(find.text('64.79%'), findsOneWidget);
    expect(find.text('+64.79%'), findsNothing);
    expect(find.text('2连板 · 5只'), findsOneWidget);
  });

  testWidgets('涨跌停专题：天梯按日期倒序整段滚动，不再用按钮切换', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          limitUpStatisticsProvider.overrideWith(
            (ref) async => const LimitUpStatistics(),
          ),
          limitUpLadderProvider.overrideWith(
            (ref) async => const LimitUpLadder(
              dates: ['20261205', '20261204'],
              days: [
                LadderDay(
                  date: '20261205',
                  boards: {
                    'two_board': [
                      LadderStock(thscode: '600519.SH', name: '贵州茅台'),
                    ],
                  },
                ),
                LadderDay(
                  date: '20261204',
                  boards: {
                    'three_board': [
                      LadderStock(thscode: '300750.SZ', name: '宁德时代'),
                    ],
                  },
                ),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const LimitUpTopicPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('天梯'));
    await tester.pumpAndSettle();

    // 两个交易日直接按倒序一起渲染，不需要点日期按钮。
    expect(find.text('12-05'), findsOneWidget);
    expect(find.text('12-04'), findsOneWidget);
    expect(find.text('共 1 只'), findsNWidgets(2));
    expect(find.text('贵州茅台'), findsOneWidget);
  });
}
