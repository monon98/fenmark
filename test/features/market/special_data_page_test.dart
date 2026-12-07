import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/models/special_market.dart';
import 'package:fin_pulse/shared/tokens/tokens.dart';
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

  testWidgets('新股发行与申购：空列表展示空态', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ipoCalendarProvider.overrideWith((ref, query) async => const []),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(body: IpoCalendarView()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('该阶段暂无新股'), findsOneWidget);
  });

  testWidgets('港股新股：认购中/待上市/递表记录三个 Tab', (tester) async {
    const calendarItems = [
      HkIpoCalendarItem(
        issueCode: 'HK6157',
        name: '瘦西湖文旅',
        entryFee: 5121.14,
        subscriptionEndDate: '2026-10-20',
        issuePriceText: '3.92-5.07',
        currency: 'HKD',
      ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hkIpoCalendarProvider.overrideWith(
            (ref, status) async => calendarItems,
          ),
          hkIpoApplicationProvider.overrideWith(
            (ref, page) async => HkIpoApplicationPage(
              items: const [
                HkIpoApplicationItem(
                  companyName: 'Pinnacle Marine Holdings Ltd',
                  applicationDate: '2026-10-08',
                ),
              ],
              page: page,
              hasNext: false,
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(body: HkIpoView()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('认购中'), findsOneWidget);
    expect(find.text('瘦西湖文旅'), findsOneWidget);
    expect(find.textContaining('3.92-5.07'), findsOneWidget);
    expect(find.textContaining('入场费'), findsOneWidget);

    await tester.tap(find.text('递表记录'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Pinnacle'), findsOneWidget);
    expect(find.text('第 1 页'), findsOneWidget);
    expect(find.text('上一页'), findsOneWidget);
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

  testWidgets('涨跌停专题：窄屏下封板率不换行', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          limitUpStatisticsProvider.overrideWith(
            (ref) async => const LimitUpStatistics(
              tradeDate: '2026-12-05',
              sealRate: 0.1234,
              limitUpStockCount: 62,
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

    final text = tester.widget<Text>(find.text('12.34%'));
    expect(text.maxLines, 1);
    expect(tester.takeException(), isNull);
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

    await tester.tap(find.text('连板天梯'));
    await tester.pumpAndSettle();

    // 两个交易日直接按倒序一起渲染，不需要点日期按钮。
    expect(find.text('12-05'), findsOneWidget);
    expect(find.text('12-04'), findsOneWidget);
    expect(find.text('共 1 只'), findsNWidgets(2));
    expect(find.text('贵州茅台'), findsOneWidget);

    // 连板高度不同，股票名颜色不同：二板灰、三板蓝。
    final palette = AppTheme.light().extension<AppPalette>()!;
    expect(tester.widget<Text>(find.text('贵州茅台')).style?.color, palette.muted);
    expect(tester.widget<Text>(find.text('宁德时代')).style?.color, palette.info);
  });

  testWidgets('涨跌停专题：窄屏 320 下 5 个 Tab 均分且不横向滚动', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          limitUpStatisticsProvider.overrideWith(
            (ref) async => const LimitUpStatistics(),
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

    expect(tester.widget<TabBar>(find.byType(TabBar)).isScrollable, isFalse);
    for (final label in ['连板天梯', '涨停池', '跌停池', '炸板池', '统计']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('龙虎榜：游资榜按游资聚合并展示关联个股', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dragonTigerListProvider.overrideWith((ref, boardType) async {
            if (boardType == 'hot_money') {
              return const DragonTigerList(
                tradeDate: '2026-12-05',
                boardType: 'hot_money',
                hotMoneyItems: [
                  HotMoneyItem(
                    name: '章盟主',
                    buying: 12300000,
                    rows: [
                      DragonTigerStock(
                        thscode: '600519.SH',
                        name: '贵州茅台',
                        netValue: 8000000,
                        change: 0.1,
                      ),
                    ],
                  ),
                ],
              );
            }
            return const DragonTigerList(tradeDate: '2026-12-05');
          }),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DragonTigerPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('游资榜'));
    await tester.pumpAndSettle();

    expect(find.text('章盟主'), findsOneWidget);
    expect(find.text('1 只关联个股'), findsOneWidget);
  });

  testWidgets('龙虎榜：游资榜个股弹层含机构与游资明细', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dragonTigerListProvider.overrideWith((ref, boardType) async {
            if (boardType == 'hot_money') {
              return const DragonTigerList(
                tradeDate: '2026-12-05',
                boardType: 'hot_money',
                hotMoneyItems: [
                  HotMoneyItem(
                    name: '章盟主',
                    buying: 12300000,
                    rows: [
                      DragonTigerStock(
                        thscode: '600519.SH',
                        name: '贵州茅台',
                        change: 0.1,
                        netValue: 8000000,
                        orgNetValue: 5000000,
                        orgNetRate: 0.02,
                        orgBuyNum: 2,
                        orgSellNum: 1,
                        hotMoneyItemNetValue: 3000000,
                        hotMoneyItemNetRate: 0.0375,
                      ),
                    ],
                  ),
                ],
              );
            }
            return const DragonTigerList(tradeDate: '2026-12-05');
          }),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DragonTigerPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('游资榜'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('章盟主'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+10.00%'));
    await tester.pumpAndSettle();

    expect(find.text('该游资净买'), findsOneWidget);
    expect(find.text('该游资净买占比'), findsOneWidget);
    expect(find.text('+3.75%'), findsOneWidget);
    expect(find.text('机构净买'), findsOneWidget);
    expect(find.text('进入个股详情'), findsOneWidget);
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

  testWidgets('龙虎榜：点击行打开详情弹层并可进入个股详情', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dragonTigerListProvider.overrideWith(
            (ref, boardType) async => const DragonTigerList(
              tradeDate: '2026-12-05',
              stockCount: 1,
              stocks: [
                DragonTigerStock(
                  thscode: '300308.SZ',
                  name: '中际旭创',
                  change: 0.1,
                  netValue: 120000000,
                  netRate: 0.085,
                  limitReason: '日涨幅达到 15% 的前 5 只证券',
                  rangeDays: 3,
                  hotRank: 12,
                  buyValue: 300000000,
                  sellValue: 180000000,
                  amount: 4200000000,
                  hotMoneyNetValue: 60000000,
                  orgNetValue: 48000000,
                  orgNetRate: 0.033,
                  orgBuyNum: 3,
                  orgSellNum: 2,
                  concepts: ['光模块', 'CPO'],
                ),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DragonTigerPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('机构榜'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+10.00%'));
    await tester.pumpAndSettle();

    expect(find.text('上榜原因'), findsOneWidget);
    expect(find.text('统计区间'), findsOneWidget);
    expect(find.text('机构净买占比'), findsOneWidget);
    expect(find.text('+3.30%'), findsOneWidget);
    expect(find.text('光模块、CPO'), findsOneWidget);
    expect(find.text('进入个股详情'), findsOneWidget);
  });

  testWidgets('龙虎榜机构榜：窄屏长数值不溢出', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dragonTigerListProvider.overrideWith(
            (ref, boardType) async => const DragonTigerList(
              tradeDate: '2026-12-05',
              boardType: 'org',
              stockCount: 1,
              stocks: [
                DragonTigerStock(
                  thscode: '600519.SH',
                  name: '贵州茅台',
                  change: 0.1,
                  netValue: 12345678901,
                  buyValue: 9876543210,
                  sellValue: 2469135789,
                  orgNetValue: -1234567890,
                  orgBuyNum: 3,
                ),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DragonTigerPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('机构榜'));
    await tester.pumpAndSettle();

    // 多个长数值在窄屏下应换行而不是右侧溢出。
    expect(tester.takeException(), isNull);
    expect(find.textContaining('机构净买 -'), findsOneWidget);
  });
}
