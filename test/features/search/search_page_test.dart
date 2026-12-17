import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/models/instrument.dart';
import 'package:fenmark/features/search/application/search_providers.dart';
import 'package:fenmark/features/settings/application/instrument_index_controller.dart';
import 'package:fenmark/features/search/presentation/search_page.dart';
import 'package:fenmark/l10n/l10n.dart';
import 'package:fenmark/shared/widgets/app_search_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/text_scale.dart';

class _FakeRecentSearches extends RecentSearchesController {
  _FakeRecentSearches(this.initial);

  final List<String> initial;
  final List<String> recorded = <String>[];
  bool cleared = false;

  @override
  Future<List<String>> build() async => initial;

  @override
  Future<void> record(String keyword) async {
    recorded.add(keyword);
    state = AsyncValue.data(<String>[keyword, ...initial]);
  }

  @override
  Future<void> clear() async {
    cleared = true;
    state = const AsyncValue.data(<String>[]);
  }
}

void main() {
  const maotai = Instrument(
    thscode: '600519.SH',
    name: '贵州茅台',
    ticker: '600519',
    exchange: 'SH',
  );

  testWidgets('搜索页：结果展示代码+交易所，并可按交易所/类型过滤', (tester) async {
    final queries = <SearchQuery>[];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          searchQueryProvider.overrideWith((ref) => '茅台'),
          instrumentIndexReadyProvider.overrideWithValue(false),
          searchResultsProvider.overrideWith((ref, query) async {
            queries.add(query);
            return const <Instrument>[maotai];
          }),
        ],
        child: MaterialApp(theme: AppTheme.dark(), home: const SearchPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('600519.SH · 上交所'), findsOneWidget);
    expect(queries.single.exchange, isNull);

    await tester.tap(find.text('深交所'));
    await tester.pumpAndSettle();
    expect(queries.last.exchange, 'SZ');

    await tester.tap(find.text('ETF'));
    await tester.pumpAndSettle();
    expect(queries.last.assetType, 'fund-etf');

    // 类型过滤覆盖服务端 10 个 leaf 值：有「商品指数」、无非法「债券」。
    expect(find.text('商品指数'), findsOneWidget);
    expect(find.text('债券'), findsNothing);

    // 再次点击已选中项可取消过滤。
    await tester.tap(find.text('深交所'));
    await tester.pumpAndSettle();
    expect(queries.last.exchange, isNull);

    await tester.tap(find.text('商品指数'));
    await tester.pumpAndSettle();
    expect(queries.last.assetType, 'futures-commodity-index');
  });

  testWidgets('搜索页：结果类型全部展示，仅详情页支持的类型可点击', (tester) async {
    tester.view.physicalSize = const Size(500, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Instrument make(
      String thscode,
      String name,
      AssetType type,
      String source, {
      String? exchange = 'SH',
    }) => Instrument(
      thscode: thscode,
      name: name,
      ticker: thscode.split('.').first,
      exchange: exchange,
      assetType: type,
      sourceAssetType: source,
    );

    final results = <Instrument>[
      make('600519.SH', '贵州茅台', AssetType.stock, 'a-share'),
      make('000300.SH', '沪深300', AssetType.marketIndex, 'a-share-index'),
      make('510300.SH', '沪深300ETF', AssetType.fund, 'fund-etf'),
      make('161725.SZ', '招商中证白酒', AssetType.fund, 'fund-lof', exchange: 'SZ'),
      make('110011.OF', '易方达优质精选', AssetType.fund, 'fund-otc', exchange: null),
      make('508000.SH', '张江REIT', AssetType.fund, 'fund-reits'),
      make('IF2412.CFE', '沪深300股指期货', AssetType.futures, 'futures'),
      make('850002.TI', '沪铜商品指数', AssetType.futures, 'futures-commodity-index'),
      make('10005001.SH', '50ETF购12月', AssetType.option, 'options'),
      make('USDCNH.OTC', '离岸人民币', AssetType.forex, 'forex'),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          searchQueryProvider.overrideWith((ref) => '任一'),
          instrumentIndexReadyProvider.overrideWithValue(false),
          searchResultsProvider.overrideWith((ref, query) async => results),
        ],
        child: MaterialApp(theme: AppTheme.dark(), home: const SearchPage()),
      ),
    );
    await tester.pumpAndSettle();

    // 结果行的细分类型标签覆盖服务端 10 个 leaf 值，全部展示。
    for (final label in const [
      'A股',
      '指数',
      'ETF',
      'LOF',
      '场外基金',
      'REITs',
      '期货',
      '商品指数',
      '期权',
      '外汇',
    ]) {
      expect(
        find.descendant(of: find.byType(ListTile), matching: find.text(label)),
        findsOneWidget,
        reason: '缺少类型标签 $label',
      );
    }

    // 详情页已支持的 A 股 / 指数 / 基金可点击；其余置灰且不可点击、不记录最近搜索。
    for (final name in const [
      '贵州茅台',
      '沪深300',
      '沪深300ETF',
      '易方达优质精选',
      '张江REIT',
    ]) {
      final tile = tester.widget<ListTile>(find.widgetWithText(ListTile, name));
      expect(tile.onTap, isNotNull, reason: '$name 应可点击');
    }
    for (final name in const ['沪深300股指期货', '沪铜商品指数', '50ETF购12月', '离岸人民币']) {
      final tile = tester.widget<ListTile>(find.widgetWithText(ListTile, name));
      expect(tile.onTap, isNull, reason: '$name 不应可点击');
    }
    expect(find.textContaining('暂无详情页'), findsNWidgets(4));

    // 点击无详情页的行不触发导航（无 GoRouter 时若误跳转会抛错）。
    await tester.tap(find.text('沪深300股指期货'));
    await tester.pumpAndSettle();
    expect(find.text('沪深300股指期货'), findsOneWidget);
  });

  testWidgets('搜索页：空查询展示热门 thscode，点击热门直接检索并记录', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final queries = <SearchQuery>[];
    final recent = _FakeRecentSearches(const <String>[]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          searchQueryProvider.overrideWith((ref) => ''),
          instrumentIndexReadyProvider.overrideWithValue(false),
          recentSearchesProvider.overrideWith(() => recent),
          searchResultsProvider.overrideWith((ref, query) async {
            queries.add(query);
            return query.keyword == '600519.SH'
                ? const <Instrument>[maotai]
                : const <Instrument>[];
          }),
        ],
        child: MaterialApp(theme: AppTheme.dark(), home: const SearchPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('输入代码或名称开始搜索'), findsOneWidget);
    expect(find.text('热门 thscode'), findsOneWidget);
    expect(find.text('贵州茅台'), findsOneWidget);
    expect(find.text('沪深300ETF'), findsOneWidget);
    expect(queries.where((query) => query.keyword.isNotEmpty), isEmpty);

    await tester.tap(find.text('贵州茅台'));
    await tester.pumpAndSettle();

    final field = tester.widget<AppSearchField>(find.byType(AppSearchField));
    expect(field.controller!.text, '600519.SH');
    expect(queries.last.keyword, '600519.SH');
    expect(recent.recorded, contains('600519.SH'));
    expect(find.text('600519.SH · 上交所'), findsOneWidget);
    expect(find.text('热门 thscode'), findsNothing);
  });

  testWidgets('搜索页：最近搜索与热门 thscode 并存，无结果可清空筛选', (tester) async {
    final queries = <SearchQuery>[];
    final recent = _FakeRecentSearches(const <String>['招商银行']);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          searchQueryProvider.overrideWith((ref) => ''),
          instrumentIndexReadyProvider.overrideWithValue(false),
          recentSearchesProvider.overrideWith(() => recent),
          searchResultsProvider.overrideWith((ref, query) async {
            queries.add(query);
            return query.keyword == '600519.SH'
                ? const <Instrument>[maotai]
                : const <Instrument>[];
          }),
        ],
        child: MaterialApp(theme: AppTheme.dark(), home: const SearchPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('最近搜索'), findsOneWidget);
    expect(find.text('招商银行'), findsOneWidget);
    expect(find.text('热门 thscode'), findsOneWidget);
    expect(find.text('贵州茅台'), findsOneWidget);

    await tester.tap(find.text('招商银行'));
    await tester.pumpAndSettle();
    expect(queries.last.keyword, '招商银行');
    expect(find.text('没有匹配「招商银行」的 thscode'), findsOneWidget);
    expect(find.text('试试这些热门 thscode'), findsOneWidget);
    expect(find.text('贵州茅台'), findsOneWidget);
    expect(recent.recorded, contains('招商银行'));

    await tester.tap(find.text('深交所'));
    await tester.pumpAndSettle();
    expect(queries.last.exchange, 'SZ');
    expect(find.textContaining('当前交易所 / 类型筛选下无结果'), findsOneWidget);
    expect(find.text('清空筛选'), findsOneWidget);

    await tester.tap(find.text('清空筛选'));
    await tester.pumpAndSettle();
    expect(queries.last.exchange, isNull);
    expect(queries.last.assetType, isNull);
    expect(find.text('清空筛选'), findsNothing);
    expect(find.textContaining('换个关键词试试'), findsOneWidget);

    await tester.tap(find.text('贵州茅台'));
    await tester.pumpAndSettle();
    expect(queries.last.keyword, '600519.SH');
    expect(find.text('600519.SH · 上交所'), findsOneWidget);
  });
  testWidgets('大字体（1.3×）搜索页窄屏不溢出', (tester) async {
    useTextScale13(tester);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          searchQueryProvider.overrideWith((ref) => '茅台'),
          instrumentIndexReadyProvider.overrideWithValue(false),
          searchResultsProvider.overrideWith(
            (ref, query) async => const <Instrument>[maotai],
          ),
        ],
        child: MaterialApp(theme: AppTheme.dark(), home: const SearchPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      MediaQuery.textScalerOf(tester.element(find.byType(SearchPage)))
          .scale(10),
      closeTo(13, 0.01),
      reason: '1.3× 文字缩放应生效',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('英文大字体（1.3×）搜索页窄屏筛选行不溢出', (tester) async {
    useTextScale13(tester);
    L10n.use(const Locale('en'));
    addTearDown(() => L10n.use(const Locale('zh')));
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          searchQueryProvider.overrideWith((ref) => '600519'),
          instrumentIndexReadyProvider.overrideWithValue(false),
          searchResultsProvider.overrideWith(
            (ref, query) async => const <Instrument>[maotai],
          ),
        ],
        child: MaterialApp(theme: AppTheme.dark(), home: const SearchPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('SSE'), findsOneWidget);
    expect(find.text('A-shares'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
