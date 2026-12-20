import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/models/special_market.dart';
import 'package:fenmark/features/market/application/dragon_tiger_detail_providers.dart';
import 'package:fenmark/features/market/application/special_data_providers.dart';
import 'package:fenmark/features/stock_detail/presentation/stock_special_sections.dart';
import 'package:fenmark/l10n/l10n.dart';
import 'package:fenmark/shared/widgets/app_filter_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_auction_controllers.dart';
import '../../support/text_scale.dart';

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
  testWidgets('英文大字体（1.3×）窄屏（320dp）热榜卡片筛选不溢出', (tester) async {
    useTextScale13(tester);
    tester.view.physicalSize = const Size(960, 1800);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    addTearDown(() => L10n.use(const Locale('zh')));
    L10n.use(const Locale('en'));
    const trend = HotStockRankTrend(
      points: [HotStockRankPoint(date: '2026-12-05', rank: 60)],
    );
    await tester.pumpWidget(
      _wrap(const StockHotRankTrendSection(thscode: '600519.SH'), [
        hotStockRankTrendProvider.overrideWith((ref, query) async => trend),
      ]),
    );
    await tester.pumpAndSettle();
    expect(find.text('THS Hot List'), findsOneWidget);
    expect(find.text('30D'), findsOneWidget);
    expect(find.text('1Y'), findsOneWidget);
    final thirtyDaysTop = tester
        .getTopLeft(find.widgetWithText(AppFilterChip, '30D'))
        .dy;
    final oneYearTop = tester
        .getTopLeft(find.widgetWithText(AppFilterChip, '1Y'))
        .dy;
    expect(oneYearTop, closeTo(thirtyDaysTop, 0.01), reason: '30D 与 1Y 必须同一行');
    expect(tester.takeException(), isNull);
  });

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
        hotStockRankTrendProvider.overrideWith((ref, query) async => trend),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('同花顺热榜'), findsOneWidget);
    expect(find.text('30 天'), findsOneWidget);
    expect(find.text('1 年'), findsOneWidget);
    expect(find.text('最新排名'), findsOneWidget);
    expect(find.text('第 60 名'), findsOneWidget);
    expect(find.text('区间第 45–120 名'), findsOneWidget);
    expect(find.text('2026-11-26'), findsOneWidget);
    expect(find.text('2026-12-05'), findsOneWidget);
    expect(find.text('近 30 天日线排名走势，未入榜自然日不绘制。'), findsOneWidget);
  });

  testWidgets('详情页热榜排名走势：点按图表弹出单日排名 tooltip', (tester) async {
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
        hotStockRankTrendProvider.overrideWith((ref, query) async => trend),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining(' · 第 '), findsNothing);
    await tester.tap(find.byKey(const Key('stock-hot-rank-sparkline')));
    await tester.pumpAndSettle();

    expect(find.text('2026-12-03 · 第 45 名'), findsOneWidget);
  });

  testWidgets('详情页热榜排名走势：未入榜展示空态', (tester) async {
    await tester.pumpWidget(
      _wrap(const StockHotRankTrendSection(thscode: '600519.SH'), [
        hotStockRankTrendProvider.overrideWith(
          (ref, query) async => const HotStockRankTrend(),
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('近 30 天内未进入热榜'), findsOneWidget);

    await tester.tap(find.text('1 年'));
    await tester.pumpAndSettle();
    expect(find.text('近 1 年内未进入热榜'), findsOneWidget);
  });

  testWidgets('详情页热榜排名走势：切换 1 年后按一年窗口重新请求', (tester) async {
    final windows = <HotRankWindow>[];
    const trend = HotStockRankTrend(
      points: [HotStockRankPoint(date: '2026-12-05', rank: 60)],
    );
    await tester.pumpWidget(
      _wrap(const StockHotRankTrendSection(thscode: '600519.SH'), [
        hotStockRankTrendProvider.overrideWith((ref, query) async {
          windows.add(query.window);
          return trend;
        }),
      ]),
    );
    await tester.pumpAndSettle();
    expect(windows, [HotRankWindow.month]);

    await tester.tap(find.text('1 年'));
    await tester.pumpAndSettle();
    expect(windows, [HotRankWindow.month, HotRankWindow.year]);
    expect(find.text('近 1 年日线排名走势，未入榜自然日不绘制。'), findsOneWidget);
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
          hotStockRankTrendProvider.overrideWith((ref, query) async => trend),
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

  testWidgets('详情页集合竞价：竞价价、涨幅与量比', (tester) async {
    const quote = AuctionQuote(
      thscode: '600519.SH',
      name: '贵州茅台',
      auctionPrice: 1421,
      auctionPct: 0.35,
      auctionAmount: 17904600,
      auctionVolumeRatio: 1.12,
      auctionUnmatched: 800,
      auctionTurnoverPct: 0.01,
      auctionYesterdayRatioPct: 82.4,
    );
    await tester.pumpWidget(
      _wrap(const StockAuctionSection(thscode: '600519.SH'), [
        auctionSnapshotProvider.overrideWith(
          () => StaticAuctionSnapshotController(
            const AuctionSnapshot(items: [quote]),
          ),
        ),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('集合竞价'), findsOneWidget);
    expect(find.text('1,421.00'), findsOneWidget);
    expect(find.text('+0.35%'), findsOneWidget);
    expect(find.text('1.12'), findsOneWidget);
    expect(find.text('+800'), findsOneWidget);
    expect(find.text('82.40%'), findsOneWidget);
  });

  testWidgets('详情页集合竞价：接口无该股数据时整块隐藏', (tester) async {
    await tester.pumpWidget(
      _wrap(const StockAuctionSection(thscode: '600519.SH'), [
        auctionSnapshotProvider.overrideWith(
          () => StaticAuctionSnapshotController(const AuctionSnapshot()),
        ),
      ]),
    );
    await tester.pumpAndSettle();
    expect(find.text('集合竞价'), findsNothing);
  });

  testWidgets('详情页异动解读：标签、关键词与原因', (tester) async {
    const items = [
      AnomalyItem(
        stockName: '贵州茅台',
        analysisContent: '白酒板块走强带动股价异动。',
        keywordList: ['白酒', '消费'],
        thscode: '600519.SH',
        tagName: '大涨',
      ),
    ];
    await tester.pumpWidget(
      _wrap(const StockAnomalySection(thscode: '600519.SH'), [
        anomalyAnalysisStockProvider.overrideWith((ref, codes) async => items),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('异动解读'), findsOneWidget);
    expect(find.text('大涨'), findsOneWidget);
    expect(find.text('白酒 · 消费'), findsOneWidget);
    expect(find.text('白酒板块走强带动股价异动。'), findsOneWidget);
  });

  testWidgets('详情页异动解读：多标签时可按标签过滤', (tester) async {
    const items = [
      AnomalyItem(
        stockName: '贵州茅台',
        analysisContent: '白酒板块走强带动股价异动。',
        keywordList: ['白酒'],
        thscode: '600519.SH',
        tagName: '大涨',
      ),
      AnomalyItem(
        stockName: '贵州茅台',
        analysisContent: '午后快速回落。',
        keywordList: ['白酒'],
        thscode: '600519.SH',
        tagName: '快速下挫',
      ),
    ];
    await tester.pumpWidget(
      _wrap(const StockAnomalySection(thscode: '600519.SH'), [
        anomalyAnalysisStockProvider.overrideWith((ref, codes) async => items),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 条'), findsOneWidget);
    await tester.tap(find.text('快速下挫').first);
    await tester.pumpAndSettle();
    expect(find.text('1 条'), findsOneWidget);
    expect(find.text('午后快速回落。'), findsOneWidget);
    expect(find.text('白酒板块走强带动股价异动。'), findsNothing);
  });

  testWidgets('详情页异动解读：当日无异动时整块隐藏', (tester) async {
    await tester.pumpWidget(
      _wrap(const StockAnomalySection(thscode: '600519.SH'), [
        anomalyAnalysisStockProvider.overrideWith(
          (ref, codes) async => const [],
        ),
      ]),
    );
    await tester.pumpAndSettle();
    expect(find.text('异动解读'), findsNothing);
  });

  testWidgets('详情页次要区块：可折叠时默认收起，点标题展开并可再收起', (tester) async {
    const detail = DragonTigerInstitution(
      thscode: '600519.SH',
      tradeDate: '2026-12-05',
      ranges: [
        DragonTigerInstitutionRange(rangeDays: 1, orgNetValue: 130000000),
      ],
    );
    const trend = HotStockRankTrend(
      points: [HotStockRankPoint(date: '2026-12-05', rank: 88)],
    );
    const items = [
      AnomalyItem(
        stockName: '贵州茅台',
        analysisContent: '异动内容',
        keywordList: ['白酒'],
        thscode: '600519.SH',
        tagName: '大涨',
      ),
    ];
    await tester.pumpWidget(
      _wrap(
        const Column(
          children: [
            StockHotRankTrendSection(thscode: '600519.SH', collapsible: true),
            StockInstitutionSection(thscode: '600519.SH', collapsible: true),
            StockAnomalySection(thscode: '600519.SH', collapsible: true),
          ],
        ),
        [
          dragonTigerInstitutionProvider.overrideWith(
            (ref, query) async => detail,
          ),
          hotStockRankTrendProvider.overrideWith((ref, query) async => trend),
          anomalyAnalysisStockProvider.overrideWith(
            (ref, codes) async => items,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    // 默认收起：只保留标题行，内容与 trailing 不渲染。
    expect(find.text('同花顺热榜'), findsOneWidget);
    expect(find.text('龙虎榜机构'), findsOneWidget);
    expect(find.text('异动解读'), findsOneWidget);
    expect(find.byIcon(Icons.expand_more_rounded), findsNWidgets(3));
    expect(find.text('最新排名'), findsNothing);
    expect(find.text('完整机构详情'), findsNothing);
    expect(find.text('异动内容'), findsNothing);
    expect(find.text('1 条'), findsNothing);

    await tester.tap(find.text('龙虎榜机构'));
    await tester.pumpAndSettle();
    expect(find.text('完整机构详情'), findsOneWidget);
    expect(find.text('最新排名'), findsNothing);

    await tester.tap(find.text('同花顺热榜'));
    await tester.pumpAndSettle();
    expect(find.text('最新排名'), findsOneWidget);
    expect(find.text('异动内容'), findsNothing);

    await tester.tap(find.text('异动解读'));
    await tester.pumpAndSettle();
    expect(find.text('异动内容'), findsOneWidget);
    expect(find.text('1 条'), findsOneWidget);

    await tester.tap(find.text('龙虎榜机构'));
    await tester.pumpAndSettle();
    expect(find.text('完整机构详情'), findsNothing);
  });

  testWidgets('详情页热榜排名走势：暴露可读语义摘要', (tester) async {
    const trend = HotStockRankTrend(
      points: [
        HotStockRankPoint(date: '2026-11-26', rank: 120),
        HotStockRankPoint(date: '2026-12-01', rank: 80),
        HotStockRankPoint(date: '2026-12-03', rank: 45),
        HotStockRankPoint(date: '2026-12-05', rank: 60),
      ],
    );
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _wrap(const StockHotRankTrendSection(thscode: '600519.SH'), [
        hotStockRankTrendProvider.overrideWith((ref, query) async => trend),
      ]),
    );
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp('排名走势，近 4 日，最新第 60 名')),
      findsOneWidget,
    );
    handle.dispose();
  });
}
