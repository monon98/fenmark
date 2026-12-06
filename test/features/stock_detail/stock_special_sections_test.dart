import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/models/special_market.dart';
import 'package:fin_pulse/features/market/application/dragon_tiger_detail_providers.dart';
import 'package:fin_pulse/features/market/application/special_data_providers.dart';
import 'package:fin_pulse/features/stock_detail/presentation/stock_special_sections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, List<Override> overrides) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('详情页龙虎榜机构：一日/三日净买与完整详情入口', (tester) async {
    const detail = DragonTigerInstitution(
      thscode: '600519.SH',
      tradeDate: '2026-12-05',
      ranges: [
        DragonTigerInstitutionRange(
          rangeDays: 1,
          orgBuyValue: 210000000,
          orgSellValue: 80000000,
          orgNetValue: 130000000,
          orgBuyNum: 2,
          orgSellNum: 1,
        ),
        DragonTigerInstitutionRange(
          rangeDays: 3,
          orgBuyValue: 320000000,
          orgSellValue: 410000000,
          orgNetValue: -90000000,
          orgBuyNum: 3,
          orgSellNum: 2,
        ),
      ],
    );
    await tester.pumpWidget(
      _wrap(const StockInstitutionSection(thscode: '600519.SH'), [
        dragonTigerInstitutionProvider.overrideWith(
          (ref, query) async => detail,
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('龙虎榜机构'), findsOneWidget);
    expect(find.text('2026-12-05'), findsOneWidget);
    expect(find.text('1 日'), findsOneWidget);
    expect(find.text('3 日'), findsOneWidget);
    expect(find.textContaining('机构净买'), findsNWidgets(2));
    // 一日净买为正、三日净买为负，金额都要展示。
    expect(find.text('1.30亿'), findsOneWidget);
    expect(find.text('-9000.00万'), findsOneWidget);
    expect(find.text('完整机构详情'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('详情页龙虎榜机构：无记录时展示空态', (tester) async {
    await tester.pumpWidget(
      _wrap(const StockInstitutionSection(thscode: '600519.SH'), [
        dragonTigerInstitutionProvider.overrideWith(
          (ref, query) async => const DragonTigerInstitution(),
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('近 60 个交易日无机构上榜记录'), findsOneWidget);
  });

  testWidgets('详情页热榜排名走势：最新排名与区间折线', (tester) async {
    const trend = HotStockRankTrend(
      points: [
        HotStockRankPoint(date: '2026-11-26', rank: 120),
        HotStockRankPoint(date: '2026-12-01', rank: 80),
        HotStockRankPoint(date: '2026-12-03', rank: 45),
        HotStockRankPoint(date: '2026-12-05', rank: 60),
      ],
    );
    await tester.pumpWidget(
      _wrap(const StockHotRankTrendSection(thscode: '600519.SH'), [
        hotStockRankTrendProvider.overrideWith((ref, thscode) async => trend),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('同花顺热榜'), findsOneWidget);
    expect(find.text('近 30 日'), findsOneWidget);
    expect(find.text('最新排名'), findsOneWidget);
    expect(find.text('第 60 名'), findsOneWidget);
    expect(find.text('区间第 45–120 名'), findsOneWidget);
    expect(find.text('2026-11-26'), findsOneWidget);
    expect(find.text('2026-12-05'), findsOneWidget);
  });

  testWidgets('详情页热榜排名走势：未入榜展示空态', (tester) async {
    await tester.pumpWidget(
      _wrap(const StockHotRankTrendSection(thscode: '600519.SH'), [
        hotStockRankTrendProvider.overrideWith(
          (ref, thscode) async => const HotStockRankTrend(),
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('近 30 日未进入热榜'), findsOneWidget);
  });

  testWidgets('详情页两块区块：320 窄屏不溢出', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const detail = DragonTigerInstitution(
      thscode: '600519.SH',
      tradeDate: '2026-12-05',
      ranges: [
        DragonTigerInstitutionRange(
          rangeDays: 3,
          orgBuyValue: 1234567890,
          orgSellValue: 9876543210,
          orgNetValue: -8641975320,
          orgBuyNum: 12,
          orgSellNum: 34,
        ),
      ],
    );
    const trend = HotStockRankTrend(
      points: [
        HotStockRankPoint(date: '2026-11-26', rank: 1740),
        HotStockRankPoint(date: '2026-12-05', rank: 88),
      ],
    );
    await tester.pumpWidget(
      _wrap(
        const Column(
          children: [
            StockInstitutionSection(thscode: '600519.SH'),
            StockHotRankTrendSection(thscode: '600519.SH'),
          ],
        ),
        [
          dragonTigerInstitutionProvider.overrideWith(
            (ref, query) async => detail,
          ),
          hotStockRankTrendProvider.overrideWith((ref, thscode) async => trend),
        ],
      ),
    );
    await tester.pumpAndSettle();

    final error = tester.takeException();
    if (error != null) {
      debugPrint(error.toString());
    }
    expect(error, isNull);
    expect(find.text('龙虎榜机构'), findsOneWidget);
    expect(find.text('同花顺热榜'), findsOneWidget);
  });
}
