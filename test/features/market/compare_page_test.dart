import 'package:fenmark/core/data/watchlist_repository.dart';
import 'package:fenmark/core/models/instrument.dart';
import 'package:fenmark/core/models/kline.dart';
import 'package:fenmark/features/search/application/search_providers.dart';
import 'package:fenmark/features/watchlist/application/watchlist_providers.dart';
import 'package:fenmark/features/market/application/compare_providers.dart';
import 'package:fenmark/features/market/presentation/compare_page.dart';
import 'package:fenmark/shared/widgets/app_tab_bar.dart';
import 'package:fenmark/shared/widgets/max_content_width.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/text_scale.dart';

Kline _bar(String code, int day, double close) => Kline(
  thscode: code,
  dateMs: DateTime(2026, 1, day).millisecondsSinceEpoch,
  closePrice: close,
);

Widget _app(
  List<Override> overrides, {
  Map<CompareMarket, List<ComparePick>> picks = const {},
}) => ProviderScope(
  overrides: overrides,
  child: MaterialApp(home: ComparePage(initialPicks: picks)),
);

const _aSharePicks = {
  CompareMarket.stock: [
    ComparePick(code: '600519.SH', name: '贵州茅台'),
    ComparePick(code: '000001.SZ', name: '平安银行'),
  ],
};

void main() {
  testWidgets('宽屏 1200：批量对比正文限宽 720 居中，AppBar 满宽', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const []));
    await tester.pump();

    expect(tester.getSize(find.byType(AppBar)).width, 1200);
    final content = tester.getRect(
      find.descendant(
        of: find.byType(MaxContentWidth),
        matching: find.byType(AppTabBar),
      ),
    );
    expect(content.width, 720);
    expect(content.left, 240);
    expect(content.right, 960);
  });

  testWidgets('三个 Tab 与对应空态', (tester) async {
    await tester.pumpWidget(_app(const []));
    expect(find.text('A 股'), findsOneWidget);
    expect(find.text('指数'), findsOneWidget);
    expect(find.text('场内基金'), findsOneWidget);
    expect(find.text('尚未选择A 股 thscode'), findsWidgets);
    expect(find.text('添加A 股 thscode'), findsOneWidget);

    await tester.tap(find.text('指数'));
    await tester.pumpAndSettle();
    expect(find.text('尚未选择指数 thscode'), findsWidgets);
    expect(find.text('添加指数 thscode'), findsOneWidget);
  });

  testWidgets('预置 A 股两只：归一化涨跌幅与区间切换', (tester) async {
    final queries = <CompareQuery>[];
    await tester.pumpWidget(
      _app([
        compareSeriesProvider.overrideWith((ref, query) async {
          queries.add(query);
          return <String, List<Kline>>{
            '600519.SH': <Kline>[
              _bar('600519.SH', 1, 10.0),
              _bar('600519.SH', 2, 12.0),
            ],
            '000001.SZ': <Kline>[
              _bar('000001.SZ', 1, 10.0),
              _bar('000001.SZ', 2, 11.0),
            ],
          };
        }),
      ], picks: _aSharePicks),
    );
    await tester.pumpAndSettle();
    expect(queries.single.market, CompareMarket.stock);
    expect(
      queries.single.end.difference(queries.single.start).inDays,
      inInclusiveRange(88, 90),
    );
    expect(queries.single.interval, KlineInterval.day);
    expect(find.text('贵州茅台'), findsWidgets);
    expect(find.text('平安银行'), findsWidgets);
    expect(find.text('+20.00%'), findsWidgets);
    expect(find.text('+10.00%'), findsWidgets);

    await tester.tap(find.text('1 月'));
    await tester.pumpAndSettle();
    expect(
      queries.last.end.difference(queries.last.start).inDays,
      inInclusiveRange(28, 30),
    );

    await tester.tap(find.text('周线'));
    await tester.pumpAndSettle();
    expect(queries.last.interval, KlineInterval.week);
  });

  testWidgets('指数/场内基金只提供日线周期', (tester) async {
    await tester.pumpWidget(_app(const []));
    await tester.tap(find.text('指数'));
    await tester.pumpAndSettle();
    expect(find.text('周线'), findsNothing);
    await tester.tap(find.text('场内基金'));
    await tester.pumpAndSettle();
    expect(find.text('周线'), findsNothing);
  });

  testWidgets('只选一只时提示至少两只', (tester) async {
    await tester.pumpWidget(
      _app(
        const [],
        picks: const {
          CompareMarket.fund: [
            ComparePick(code: '510300.SH', name: '沪深300ETF'),
          ],
        },
      ),
    );
    await tester.tap(find.text('场内基金'));
    await tester.pumpAndSettle();
    expect(find.text('至少选择 2 个 thscode'), findsOneWidget);
    expect(find.text('添加 thscode'), findsOneWidget);
  });

  testWidgets('场内基金添加弹层：只展示 ETF 并提示接口上限', (tester) async {
    await tester.pumpWidget(
      _app([
        searchResultsProvider.overrideWith(
          (ref, q) async => const [
            Instrument(
              thscode: '510300.SH',
              name: '沪深300ETF',
              assetType: AssetType.fund,
              sourceAssetType: 'fund-etf',
            ),
            Instrument(
              thscode: '161725.SZ',
              name: '招商中证白酒',
              assetType: AssetType.fund,
              sourceAssetType: 'fund-lof',
            ),
          ],
        ),
        watchlistAllEntriesProvider.overrideWith(
          (ref) async => const <WatchlistEntry>[],
        ),
      ]),
    );
    await tester.tap(find.text('场内基金'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('添加场内基金 thscode'));
    await tester.pumpAndSettle();
    expect(find.textContaining('仅支持 ETF'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '基金');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('沪深300ETF'), findsOneWidget);
    expect(find.text('招商中证白酒'), findsNothing);
  });

  testWidgets('图例超过 6 条折叠为前 6 条，可展开与收起', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final picks = <ComparePick>[
      for (var i = 1; i <= 8; i++)
        ComparePick(code: '60000$i.SH', name: '标的$i'),
    ];
    final series = <String, List<Kline>>{
      for (final pick in picks)
        pick.code: <Kline>[_bar(pick.code, 1, 10.0), _bar(pick.code, 2, 11.0)],
    };

    await tester.pumpWidget(
      _app(
        [compareSeriesProvider.overrideWith((ref, query) async => series)],
        picks: {CompareMarket.stock: picks},
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // 折叠：标的胶囊与图例都只显示前 6 条，并各有一个展开入口。
    expect(find.byKey(const ValueKey('compareLegendToggle')), findsOneWidget);
    expect(find.text('展开全部（8）'), findsOneWidget);
    expect(find.text('+2 条'), findsOneWidget);
    expect(find.text('标的6'), findsNWidgets(2));
    expect(find.text('标的7'), findsNothing);
    expect(find.text('标的8'), findsNothing);

    // 展开胶囊：胶囊显示全部并收起，图表内图例仍保持折叠。
    await tester.tap(find.byKey(const ValueKey('compareLegendToggle')));
    await tester.pumpAndSettle();
    expect(find.text('收起'), findsOneWidget);
    expect(find.text('展开全部（8）'), findsNothing);
    expect(find.text('+2 条'), findsOneWidget);
    expect(find.text('标的7'), findsOneWidget);
    expect(find.text('标的8'), findsOneWidget);

    // 图表内图例单独展开：两处都显示全部条目。
    await tester.tap(find.byKey(const ValueKey('klineCompareLegendToggle')));
    await tester.pumpAndSettle();
    expect(find.text('+2 条'), findsNothing);
    expect(find.text('收起'), findsNWidgets(2));
    expect(find.text('标的7'), findsNWidgets(2));
    expect(find.text('标的8'), findsNWidgets(2));

    // 分别收起两张列表，均恢复折叠入口。
    await tester.tap(find.byKey(const ValueKey('compareLegendToggle')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('klineCompareLegendToggle')));
    await tester.pumpAndSettle();
    expect(find.text('展开全部（8）'), findsOneWidget);
    expect(find.text('+2 条'), findsOneWidget);
    expect(find.text('标的7'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('大字体（1.3×）对比页窄屏不溢出', (tester) async {
    useTextScale13(tester);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const []));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
