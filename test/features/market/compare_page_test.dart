import 'package:fin_pulse/core/data/watchlist_repository.dart';
import 'package:fin_pulse/core/models/instrument.dart';
import 'package:fin_pulse/core/models/kline.dart';
import 'package:fin_pulse/features/search/application/search_providers.dart';
import 'package:fin_pulse/features/watchlist/application/watchlist_providers.dart';
import 'package:fin_pulse/features/market/application/compare_providers.dart';
import 'package:fin_pulse/features/market/presentation/compare_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
