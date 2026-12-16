import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/models/special_market.dart';
import 'package:fenmark/shared/tokens/tokens.dart';
import 'package:fenmark/features/market/application/limit_pool_providers.dart';
import 'package:fenmark/features/market/application/special_data_providers.dart';
import 'package:fenmark/features/market/presentation/special_data_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/text_scale.dart';

void main() {
  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          limitUpPoolProvider.overrideWith((ref, page) async {
            if (page == 2) {
              return const MarketPoolPage<LimitUpPoolItem>(
                items: [
                  LimitUpPoolItem(
                    thscode: '300750.SZ',
                    ticker: '300750',
                    name: '宁德时代',
                    lastPrice: 218.3,
                    changePct: 10.0,
                    continueDayText: '首板',
                  ),
                ],
                total: 61,
                pages: 2,
                page: 2,
                size: 50,
              );
            }
            return MarketPoolPage<LimitUpPoolItem>(
              items: [
                const LimitUpPoolItem(
                  thscode: '603986.SH',
                  ticker: '603986',
                  name: '兆易创新',
                  lastPrice: 118.23,
                  changePct: 10.0008,
                  limitUpTime: '09:34',
                  limitUpReason: '存储芯片',
                  continueDayText: '2连板',
                  sealMoney: 123456789,
                ),
                for (var i = 1; i < 12; i++)
                  LimitUpPoolItem(
                    thscode: '60000$i.SH',
                    ticker: '60000$i',
                    name: '样本股$i',
                    lastPrice: 10.0 + i,
                    changePct: 10.0,
                  ),
              ],
              total: 61,
              pages: 2,
              page: 1,
              size: 50,
            );
          }),
          limitDownPoolProvider.overrideWith(
            (ref, page) async => MarketPoolPage<LimitDownPoolItem>(
              items: const [
                LimitDownPoolItem(
                  thscode: '600000.SH',
                  ticker: '600000',
                  name: '浦发银行',
                  lastPrice: 9.99,
                  changePct: -10,
                  firstLimitTime: '09:31',
                  lastLimitTime: '14:57',
                ),
              ],
              total: 1,
              pages: 1,
              page: 1,
              size: 50,
            ),
          ),
          limitUpStatisticsProvider.overrideWith(
            (ref) async => const LimitUpStatistics(),
          ),
          limitUpLadderProvider.overrideWith(
            (ref) async => const LimitUpLadder(),
          ),
          limitBreakPoolProvider.overrideWith(
            (ref, page) async => const MarketPoolPage<LimitBreakPoolItem>(
              items: [],
              total: 0,
              pages: 0,
              page: 1,
              size: 50,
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
  }

  testWidgets('涨停池展示连板/原因/封单，并可翻页', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.text('涨停池'));
    await tester.pumpAndSettle();
    expect(find.text('兆易创新'), findsOneWidget);
    expect(find.textContaining('2连板'), findsOneWidget);
    expect(find.textContaining('存储芯片'), findsOneWidget);
    expect(find.textContaining('封单'), findsWidgets);
    expect(find.text('共 61 只'), findsOneWidget);
    // 分页改为无限滚动：底部不再出现页码与翻页按钮。
    expect(find.textContaining('1 / '), findsNothing);
    expect(find.text('上一页'), findsNothing);
  });

  testWidgets('滚动到底部自动加载下一页', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.text('涨停池'));
    await tester.pumpAndSettle();

    expect(find.text('宁德时代'), findsNothing);
    await tester.drag(find.byType(ListView).last, const Offset(0, -1200));
    await tester.pumpAndSettle();

    expect(find.text('宁德时代'), findsOneWidget);
    expect(find.text('没有更多了'), findsOneWidget);
  });

  testWidgets('点击涨停池行弹出完整字段，点名称才进个股详情', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.text('涨停池'));
    await tester.pumpAndSettle();

    // 行内非名称区域：弹出底部详情，不跳转。
    await tester.tap(find.textContaining('存储芯片'));
    await tester.pumpAndSettle();
    expect(find.text('峰值封单'), findsOneWidget);
    expect(find.text('涨停原因'), findsOneWidget);
    expect(find.text('进入个股详情'), findsOneWidget);
  });

  testWidgets('切换跌停/炸板 Tab', (tester) async {
    await pumpPage(tester);
    await tester.tap(find.text('跌停池'));
    await tester.pumpAndSettle();
    expect(find.text('浦发银行'), findsOneWidget);
    expect(find.textContaining('首次 09:31'), findsOneWidget);

    await tester.tap(find.text('炸板池'));
    await tester.pumpAndSettle();
    expect(find.text('所选交易日暂无数据'), findsOneWidget);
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
    expect(
      tester.widget<Text>(find.text('宁德时代')).style?.color,
      palette.infoText,
    );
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
  testWidgets('大字体（1.3×）涨跌停专题窄屏不溢出', (tester) async {
    useTextScale13(tester);
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpPage(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('涨停池'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
