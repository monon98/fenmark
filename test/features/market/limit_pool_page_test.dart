import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/models/special_market.dart';
import 'package:fin_pulse/features/market/application/limit_pool_providers.dart';
import 'package:fin_pulse/features/market/application/special_data_providers.dart';
import 'package:fin_pulse/features/market/presentation/special_data_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          limitUpPoolProvider.overrideWith(
            (ref, page) async => MarketPoolPage<LimitUpPoolItem>(
              items: const [
                LimitUpPoolItem(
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
              ],
              total: 126,
              pages: 3,
              page: 1,
              size: 50,
            ),
          ),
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
    expect(find.textContaining('封单'), findsOneWidget);
    expect(find.text('共 126 只'), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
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
}
