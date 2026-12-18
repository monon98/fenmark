import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/calendar/trading_calendar.dart';
import 'package:fenmark/core/calendar/trading_calendar_provider.dart';
import 'package:fenmark/core/config/market_indices.dart';
import 'package:fenmark/core/data/watchlist_repository.dart';
import 'package:fenmark/core/di/providers.dart';
import 'package:fenmark/core/models/fund.dart';
import 'package:fenmark/core/models/fund_extra.dart';
import 'package:fenmark/core/models/index_ref.dart';
import 'package:fenmark/core/models/instrument.dart';
import 'package:fenmark/core/models/kline.dart';
import 'package:fenmark/core/models/news_article.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/core/models/special_market.dart';
import 'package:fenmark/core/network/hithink_client.dart';
import 'package:fenmark/core/storage/app_database.dart';
import 'package:fenmark/features/fund/application/fund_extra_providers.dart';
import 'package:fenmark/features/fund/application/fund_providers.dart';
import 'package:fenmark/features/fund/presentation/fund_detail_page.dart';
import 'package:fenmark/features/market/application/dragon_tiger_detail_providers.dart';
import 'package:fenmark/features/market/application/market_controller.dart';
import 'package:fenmark/features/market/application/special_data_providers.dart';
import 'package:fenmark/features/market/data/market_index_prefs.dart';
import 'package:fenmark/features/market/presentation/market_page.dart';
import 'package:fenmark/features/news/application/news_providers.dart';
import 'package:fenmark/features/news/data/news_marks_store.dart';
import 'package:fenmark/features/news/presentation/news_page.dart';
import 'package:fenmark/features/search/application/search_providers.dart';
import 'package:fenmark/features/search/presentation/search_page.dart';
import 'package:fenmark/features/settings/application/app_language_controller.dart';
import 'package:fenmark/features/settings/application/cache_stats_provider.dart';
import 'package:fenmark/features/settings/application/color_prefs.dart';
import 'package:fenmark/features/settings/application/instrument_index_controller.dart';
import 'package:fenmark/features/settings/application/refresh_prefs.dart';
import 'package:fenmark/features/settings/application/theme_accent_controller.dart';
import 'package:fenmark/features/settings/application/theme_mode_controller.dart';
import 'package:fenmark/features/settings/application/throttle_prefs.dart';
import 'package:fenmark/features/settings/data/settings_store.dart';
import 'package:fenmark/features/settings/presentation/settings_page.dart';
import 'package:fenmark/features/stock_detail/application/kline_compare_prefs.dart';
import 'package:fenmark/features/stock_detail/application/kline_indicator_prefs.dart';
import 'package:fenmark/features/stock_detail/application/stock_detail_provider.dart';
import 'package:fenmark/features/stock_detail/presentation/stock_detail_page.dart';
import 'package:fenmark/features/watchlist/application/watchlist_providers.dart';
import 'package:fenmark/features/watchlist/presentation/watchlist_page.dart';
import 'package:fenmark/l10n/app_language.dart';
import 'package:fenmark/l10n/l10n.dart';
import 'package:fenmark/shared/tokens/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'screenshot_data.dart';

/// Widget 截图生成器（不参与默认 `flutter test`）。
///
/// 两阶段流程：
/// 1. 抓取：`flutter test tool/screenshots/capture_screenshot_data_test.dart`
///    真实调用同花顺接口并写 `tmp/screenshots/snapshot.json`（已忽略，不含密钥）；
/// 2. 生成：`flutter test tool/screenshots/app_screenshot_test.dart`
///    只回放本地快照，不联网、不需要 API Key。
///
/// 输出：`build/screenshots/<page>-zh-{dark,light}.png`
/// 生成后执行 `tool/screenshots/export_to_docs.ps1` 同步到 `docs/screenshots/`。

const String _stockCode = kScreenshotStockCode;
const String _fundCode = kScreenshotFundCode;

late ScreenshotData _data;

DateTime get _asOf => _data.asOf;

Quote _fundQuote() => _data.fundQuote;

List<Quote> _stockBars() => _data.stockBars;

List<Kline> _fundKlines() => _data.fundPriceKlines;

List<FundNavPoint> _fundNavPoints() => _data.fundNav.points;

List<WatchlistEntry> _watchlistEntries() => [
  for (var i = 0; i < kScreenshotWatchlistStockCodes.length; i++)
    WatchlistEntry(
      thscode: kScreenshotWatchlistStockCodes[i],
      name: _data.stockInstrument(kScreenshotWatchlistStockCodes[i]).name,
      quote: _data.stockQuote(kScreenshotWatchlistStockCodes[i]),
      sortOrder: i,
      pinned: i == 0,
    ),
];

List<WatchlistEntry> _indexEntries() => [
  for (var i = 0; i < kScreenshotWatchlistIndexCodes.length; i++)
    WatchlistEntry(
      thscode: kScreenshotWatchlistIndexCodes[i],
      name: _data.indexName(kScreenshotWatchlistIndexCodes[i]),
      quote: _data.indexQuote(kScreenshotWatchlistIndexCodes[i]),
      sortOrder: i,
      category: AssetType.marketIndex,
    ),
];

List<WatchlistEntry> _fundEntries() => [
  WatchlistEntry(
    thscode: _fundCode,
    name: _data.fundProfile.name ?? _fundCode,
    quote: _fundQuote(),
    sortOrder: 0,
    category: AssetType.fund,
  ),
];

List<WatchlistGroup> _watchlistGroups() => [
  WatchlistGroup(
    id: 1,
    name: '核心持仓',
    category: AssetType.stock,
    entries: _watchlistEntries(),
  ),
  WatchlistGroup(
    id: 2,
    name: '指数观察',
    category: AssetType.marketIndex,
    entries: _indexEntries(),
  ),
  WatchlistGroup(
    id: 3,
    name: 'ETF 观察',
    category: AssetType.fund,
    entries: _fundEntries(),
  ),
];

List<WatchlistSummary> _watchlistSummaries() => const [
  WatchlistSummary(id: 1, name: '核心持仓', count: 5),
  WatchlistSummary(
    id: 2,
    name: '指数观察',
    count: 3,
    category: AssetType.marketIndex,
  ),
  WatchlistSummary(id: 3, name: 'ETF 观察', count: 1, category: AssetType.fund),
];

/// 异动解读为上游难以稳定取到的演示文案；股票名与代码仍走快照标的。
List<AnomalyItem> _anomalies() => [
  AnomalyItem(
    stockName: _data.stockInstrument(kScreenshotStockCode).name,
    thscode: kScreenshotStockCode,
    tagName: '业绩预增',
    keywordList: const <String>[kScreenshotSearchKeyword, '业绩预增'],
    analysisContent: '公司发布年度业绩预告，预计净利润同比增长，机构关注度提升。',
  ),
  AnomalyItem(
    stockName: _data.stockInstrument('300750.SZ').name,
    thscode: '300750.SZ',
    tagName: '机构调研',
    keywordList: const ['储能', '机构调研'],
    analysisContent: '多家机构近期密集调研公司储能业务进展。',
  ),
];

const List<String> _selectedIndexCodes = [
  '000001.SH',
  '399001.SZ',
  '399006.SZ',
  '000300.SH',
  '000905.SH',
  '000688.SH',
];

MarketView _marketView() => MarketView(
  asOf: _asOf,
  indices: [
    for (final code in _selectedIndexCodes)
      MarketIndex(
        thscode: code,
        name: kMarketIndices.firstWhere((item) => item.code == code).name,
        quote: _data.indexQuote(code),
      ),
  ],
);

List<FlashItem> _flashItems() => _data.flashItems;

List<NewsArticle> _hotArticles() => _data.hotNews.articles;

List<Instrument> _searchResults() => _data.searchResults;

FundProfile _fundProfile() => _data.fundProfile;

FundReturns _fundReturns() => _data.fundReturns;

FundDrawdowns _fundDrawdowns() => _data.fundDrawdowns;

FundHoldings _fundHoldings() => _data.fundHoldings;

FundAssetAllocation _fundAllocation() => _data.fundAllocation;
// ---------------------------------------------------------------------------
// 固定 Provider
// ---------------------------------------------------------------------------

class _DemoMarketController extends MarketViewController {
  @override
  Future<MarketView> build() async => _marketView();
}

class _FixedColumns extends MarketIndexColumns {
  _FixedColumns(this.columns);

  final int columns;

  @override
  Future<int> build() async => columns;
}

class _DemoSelection extends MarketIndexSelection {
  @override
  Future<List<String>> build() async => _selectedIndexCodes;
}

class _DemoTradingCalendar extends TradingCalendarController {
  @override
  Future<TradingCalendar> build() async => const TradingCalendar.empty();
}

class _DemoWatchlistGroups extends WatchlistGroupsController {
  @override
  Future<List<WatchlistGroup>> build() async => _watchlistGroups();

  @override
  Future<void> refresh() async {}

  @override
  Future<void> refreshQuotes() async {}
}

class _DemoWatchlistLists extends WatchlistListsController {
  @override
  Future<WatchlistListsState> build() async =>
      (lists: _watchlistSummaries(), activeId: 1);
}

class _DemoCollapsedLists extends WatchlistCollapsedController {
  @override
  Future<Set<int>> build() async => const <int>{};

  @override
  Future<void> toggle(int listId) async {}
}

class _DemoWatchlistController extends WatchlistController {
  @override
  Future<List<WatchlistEntry>> build() async => _watchlistEntries();
}

class _DemoNewsClient extends HithinkFinanceClient {
  _DemoNewsClient() : super(dio: Dio());

  @override
  Future<NewsFeedPage> fetchHotTopics({
    String? cursor,
    int limit = 10,
    bool importantOnly = false,
  }) async => NewsFeedPage(articles: _hotArticles(), hasMore: false);

  @override
  Future<List<FlashItem>> fetchFlashList({
    int tagId = 21103,
    String seq = '0',
  }) async => _flashItems();

  @override
  Future<List<FlashItem>> refreshFlash({
    required String seq,
    required int createTimeMs,
    int tagId = 21103,
  }) async => const <FlashItem>[];
}

class _DemoNewsChannel extends NewsChannelController {
  _DemoNewsChannel(this.initial);

  final int initial;

  @override
  Future<int> build() async => initial;

  @override
  Future<void> select(int channel) async {
    state = AsyncData(channel);
  }
}

class _DemoNewsMarks extends NewsMarksController {
  _DemoNewsMarks(this.channel);

  final int channel;

  @override
  Future<NewsMarks> build() async => NewsMarks(
    readIds: {
      if (channel == 0 && _flashItems().length > 1) _flashItems()[1].id,
      if (channel == 0 && _flashItems().length > 4) _flashItems()[4].id,
      if (channel == 1 && _hotArticles().length > 2) _hotArticles()[2].id,
      if (channel == 1 && _hotArticles().length > 5) _hotArticles()[5].id,
    },
    favoriteIds: {
      if (channel == 0 && _flashItems().length > 6) _flashItems()[6].id,
      if (channel == 1 && _hotArticles().length > 1) _hotArticles()[1].id,
    },
  );

  @override
  Future<void> markRead(String id) async {
    final current = state.valueOrNull ?? const NewsMarks();
    if (id.isEmpty || current.isRead(id)) return;
    state = AsyncData(
      current.copyWith(readIds: <String>{...current.readIds, id}),
    );
  }

  @override
  Future<void> toggleFavorite(String id) async {
    final current = state.valueOrNull ?? const NewsMarks();
    final favorites = <String>{...current.favoriteIds};
    if (!favorites.remove(id)) favorites.add(id);
    state = AsyncData(current.copyWith(favoriteIds: favorites));
  }
}

class _DemoRecentSearches extends RecentSearchesController {
  @override
  Future<List<String>> build() async => const <String>[
    '贵州茅台',
    '沪深300ETF',
    '宁德时代',
  ];

  @override
  Future<void> record(String keyword) async {}

  @override
  Future<void> clear() async {}
}

class _DemoIndexController extends InstrumentIndexController {
  @override
  Future<InstrumentIndexState> build() async => const InstrumentIndexState(
    enabled: true,
    builtAtMs: 1766044800000,
    count: 79072,
  );

  @override
  Future<void> setEnabled(bool value) async {}

  @override
  Future<void> buildIndex() async {}
}

class _DemoApiToken extends ApiTokenController {
  @override
  Future<String?> build() async => 'sk_live_demo_9f3c7a1b2c4d5e6f';

  @override
  Future<void> save(String token) async {}

  @override
  Future<void> clear() async {}
}

class _DemoThemeMode extends ThemeModeController {
  @override
  Future<ThemeMode> build() async => ThemeMode.system;

  @override
  Future<void> setMode(ThemeMode mode) async {}
}

class _DemoThemeAccent extends ThemeAccentController {
  @override
  Future<AppAccent> build() async => AppAccent.blue;

  @override
  Future<void> setAccent(AppAccent accent) async {
    state = AsyncData(accent);
  }
}

class _DemoRiseFall extends RiseFallInvertedController {
  @override
  Future<bool> build() async => false;

  @override
  Future<void> setInverted(bool value) async {}
}

class _DemoWifiOnly extends WifiOnlyRefreshController {
  @override
  Future<bool> build() async => true;

  @override
  Future<void> setEnabled(bool value) async {}
}

class _DemoThrottle extends ThrottleModeController {
  @override
  Future<bool> build() async => false;

  @override
  Future<void> setEnabled(bool value) async {}
}

class _DemoAppLanguage extends AppLanguageController {
  @override
  Future<AppLanguage> build() async => AppLanguage.zh;

  @override
  Future<void> setLanguage(AppLanguage language) async {}
}

class _DemoStockDetail extends StockDetailController {
  @override
  Future<StockDetail> build(String thscode) async => StockDetail(
    thscode: thscode,
    instrument: _data.stockInstrument(thscode),
    quote: _data.stockQuote(thscode),
    asOf: _asOf,
  );
}

class _DemoAuctionSnapshot extends AuctionSnapshotController {
  @override
  Future<AuctionSnapshot> build(AuctionSnapshotQuery query) async =>
      const AuctionSnapshot();
}

class _DemoKlineSettings extends KlineIndicatorPrefs {
  @override
  Future<KlineIndicatorSettings> build() async =>
      KlineIndicatorSettings.defaults;
}

class _DemoComparePrefs extends KlineComparePrefs {
  @override
  Future<List<String>> build() async => const <String>[];
}

class _DemoFundSnapshot extends FundSnapshotController {
  @override
  Future<Quote?> build(String thscode) async => _fundQuote();
}

class _DemoFundNews extends FundNewsController {
  @override
  Future<List<FundNewsItem>> build(String thscode) async =>
      const <FundNewsItem>[];
}

// ---------------------------------------------------------------------------
// 字体与截图
// ---------------------------------------------------------------------------

String? _firstExisting(Iterable<String> paths) {
  for (final path in paths) {
    if (File(path).existsSync()) {
      return path;
    }
  }
  return null;
}

String? _findCjkFont() {
  final fromEnv = Platform.environment['FENMARK_SCREENSHOT_FONT'];
  final candidates = <String>[
    if (fromEnv != null && fromEnv.trim().isNotEmpty) fromEnv.trim(),
    'C:/Windows/Fonts/SourceHanSansCN-Regular.otf',
    'C:/Windows/Fonts/Deng.ttf',
    'C:/Windows/Fonts/msyh.ttc',
    '/System/Library/Fonts/PingFang.ttc',
    '/Library/Fonts/Arial Unicode.ttf',
    '/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc',
    '/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc',
  ];
  return _firstExisting(candidates);
}

/// 从当前 Dart / Flutter 进程向上查找 Flutter SDK 的 MaterialIcons 字体。
String? _findIconFont() {
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 8; i++) {
    for (final name in [
      'material_fonts/materialicons-regular.otf',
      'material_fonts/MaterialIcons-Regular.otf',
    ]) {
      final candidate =
          '${dir.path}${Platform.pathSeparator}bin'
          '${Platform.pathSeparator}cache'
          '${Platform.pathSeparator}artifacts'
          '${Platform.pathSeparator}$name';
      if (File(candidate).existsSync()) {
        return candidate;
      }
    }
    dir = dir.parent;
  }
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot == null || flutterRoot.isEmpty) {
    // flutter test 进程不一定带 FLUTTER_ROOT；从 package_config 里的
    // flutter SDK 包路径反推 SDK 根目录。
    try {
      final config = jsonDecode(
        File('.dart_tool/package_config.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      for (final package in config['packages'] as List<dynamic>? ?? const []) {
        if (package is Map && package['name'] == 'flutter') {
          final rootUri = package['rootUri'] as String?;
          if (rootUri != null && rootUri.startsWith('file://')) {
            // rootUri = <flutter>/packages/flutter
            final flutterDir = Directory(Uri.parse(rootUri).toFilePath());
            final sdkRoot = flutterDir.parent.parent.path;
            return _firstExisting([
              '$sdkRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
              '$sdkRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
            ]);
          }
        }
      }
    } on Object {
      // 下面统一返回 null 并给出明确错误。
    }
    return null;
  }
  return _firstExisting([
    '$flutterRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ]);
}

Future<void> _loadFonts() async {
  final cjkPath = _findCjkFont();
  if (cjkPath == null) {
    throw StateError('未找到中文字体：请设置 FENMARK_SCREENSHOT_FONT 指向 .otf/.ttf 字体文件。');
  }
  final cjkBytes = await File(cjkPath).readAsBytes();
  // 测试环境默认文字走 Roboto；把中文字体注册为 Roboto 可让所有
  // 未显式指定 fontFamily 的页面文字（含按钮、AppBar）正常显示中文。
  final roboto = FontLoader('Roboto')
    ..addFont(Future.value(ByteData.sublistView(cjkBytes)));
  await roboto.load();

  final iconPath = _findIconFont();
  if (iconPath == null) {
    throw StateError('未找到 Flutter 的 MaterialIcons 字体，无法渲染图标。');
  }
  final iconBytes = await File(iconPath).readAsBytes();
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(iconBytes)));
  await icons.load();
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String name,
) async {
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final outputPath = 'build/screenshots/$name.png';
  final written = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3.0);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (data == null) {
      throw StateError('截图编码失败：$name');
    }
    final output = File(outputPath);
    await output.parent.create(recursive: true);
    await output.writeAsBytes(data.buffer.asUint8List(), flush: true);
    return data.lengthInBytes;
  });
  if (written == null) {
    throw StateError('截图写入失败：$name');
  }
  // ignore: avoid_print
  print('screenshot: $outputPath ($written bytes)');
}

Future<void> _pumpPage(
  WidgetTester tester, {
  required ThemeData theme,
  required GlobalKey boundaryKey,
  required List<Override> overrides,
  required Widget home,
  bool settle = false,
}) async {
  tester.view.physicalSize = const Size(1170, 2532); // 390×844 @3x
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  L10n.use(const Locale('zh'));
  addTearDown(() => L10n.use(const Locale('zh')));

  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: theme.copyWith(
          // 按钮主题里的 textStyle 不继承 AppBar 的字体修正，测试环境下
          // w500 的中文会落到缺失的 Roboto Medium；显式指定已加载的字体族。
          filledButtonTheme: FilledButtonThemeData(
            style: theme.filledButtonTheme.style?.copyWith(
              textStyle: _buttonTextStyle(theme.filledButtonTheme.style),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: theme.outlinedButtonTheme.style?.copyWith(
              textStyle: _buttonTextStyle(theme.outlinedButtonTheme.style),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: theme.textButtonTheme.style?.copyWith(
              textStyle: _buttonTextStyle(theme.textButtonTheme.style),
            ),
          ),
          appBarTheme: theme.appBarTheme.copyWith(
            // AppBar 的 titleTextStyle 在测试里不会自动继承 Roboto 字体。
            titleTextStyle: theme.appBarTheme.titleTextStyle?.copyWith(
              fontFamily: 'Roboto',
            ),
          ),
        ),
        home: RepaintBoundary(key: boundaryKey, child: home),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 600));
  }
  expect(tester.takeException(), isNull);
}

WidgetStateProperty<TextStyle?>? _buttonTextStyle(ButtonStyle? style) {
  final resolved = style?.textStyle?.resolve(<WidgetState>{});
  if (resolved == null) return null;
  return WidgetStatePropertyAll<TextStyle?>(
    resolved.copyWith(fontFamily: 'Roboto'),
  );
}

// ---------------------------------------------------------------------------
// 各页面测试
// ---------------------------------------------------------------------------

Future<void> _pumpMarket(
  WidgetTester tester,
  GlobalKey boundaryKey,
  ThemeData theme,
) async {
  await _pumpPage(
    tester,
    theme: theme,
    boundaryKey: boundaryKey,
    overrides: [
      marketViewControllerProvider.overrideWith(_DemoMarketController.new),
      marketIndexColumnsProvider.overrideWith(() => _FixedColumns(2)),
      marketIndexSelectionProvider.overrideWith(_DemoSelection.new),
      tradingCalendarProvider.overrideWith(_DemoTradingCalendar.new),
    ],
    home: const MarketPage(),
  );
}

Future<void> _pumpWatchlist(
  WidgetTester tester,
  GlobalKey boundaryKey,
  ThemeData theme,
) async {
  await _pumpPage(
    tester,
    theme: theme,
    boundaryKey: boundaryKey,
    overrides: [
      watchlistGroupsProvider.overrideWith(_DemoWatchlistGroups.new),
      watchlistListsProvider.overrideWith(_DemoWatchlistLists.new),
      watchlistCollapsedProvider.overrideWith(_DemoCollapsedLists.new),
      anomalyAnalysisStockProvider.overrideWith(
        (ref, codes) async => _anomalies(),
      ),
      tradingCalendarProvider.overrideWith(_DemoTradingCalendar.new),
    ],
    home: WatchlistPage(now: () => _asOf),
    settle: true,
  );
}

Future<void> _pumpNews(
  WidgetTester tester,
  GlobalKey boundaryKey,
  ThemeData theme, {
  required int channel,
}) async {
  final client = _DemoNewsClient();
  await _pumpPage(
    tester,
    theme: theme,
    boundaryKey: boundaryKey,
    overrides: [
      hithinkClientProvider.overrideWithValue(client),
      newsChannelProvider.overrideWith(() => _DemoNewsChannel(channel)),
      newsMarksProvider.overrideWith(() => _DemoNewsMarks(channel)),
    ],
    home: const NewsPage(),
    settle: true,
  );
}

Future<void> _pumpSearch(
  WidgetTester tester,
  GlobalKey boundaryKey,
  ThemeData theme,
) async {
  await _pumpPage(
    tester,
    theme: theme,
    boundaryKey: boundaryKey,
    overrides: [
      searchQueryProvider.overrideWith((ref) => kScreenshotSearchKeyword),
      instrumentIndexReadyProvider.overrideWithValue(false),
      recentSearchesProvider.overrideWith(_DemoRecentSearches.new),
      searchResultsProvider.overrideWith(
        (ref, query) async => _searchResults(),
      ),
    ],
    home: const SearchPage(),
  );
}

Future<void> _pumpStock(
  WidgetTester tester,
  GlobalKey boundaryKey,
  ThemeData theme,
) async {
  await _pumpPage(
    tester,
    theme: theme,
    boundaryKey: boundaryKey,
    overrides: [
      stockDetailProvider.overrideWith(() => _DemoStockDetail()),
      stockValuationProvider.overrideWith((ref, thscode) async => null),
      stockKlineBarsProvider.overrideWith((ref, query) async => _stockBars()),
      stockRecentKlinesProvider.overrideWith((ref, thscode) async {
        final bars = _stockBars();
        return <RecentKline>[
          for (var i = bars.length - 20; i < bars.length; i++)
            (bar: bars[i], prevClose: i == 0 ? null : bars[i - 1].lastPrice),
        ];
      }),
      stockIndexRefsProvider.overrideWith(
        (ref, thscode) async => const <IndexRef>[],
      ),
      adjustmentEventsProvider.overrideWith((ref, thscode) async => []),
      klineIndicatorSettingsProvider.overrideWith(_DemoKlineSettings.new),
      klineComparePrefsProvider.overrideWith(_DemoComparePrefs.new),
      auctionSnapshotProvider.overrideWith(_DemoAuctionSnapshot.new),
      dragonTigerInstitutionProvider.overrideWith(
        (ref, query) async => const DragonTigerInstitution(),
      ),
      hotStockRankTrendProvider.overrideWith(
        (ref, query) async => const HotStockRankTrend(),
      ),
      anomalyAnalysisStockProvider.overrideWith(
        (ref, codes) async => _anomalies(),
      ),
      watchlistListsProvider.overrideWith(_DemoWatchlistLists.new),
      watchlistContainsProvider.overrideWith(
        (ref, thscode) async => thscode == _stockCode,
      ),
    ],
    home: StockDetailPage(thscode: _stockCode, clock: () => _asOf),
    settle: true,
  );
}

Future<void> _pumpFund(
  WidgetTester tester,
  GlobalKey boundaryKey,
  ThemeData theme,
) async {
  await _pumpPage(
    tester,
    theme: theme,
    boundaryKey: boundaryKey,
    overrides: [
      fundSnapshotProvider.overrideWith(_DemoFundSnapshot.new),
      fundProfileProvider.overrideWith((ref, thscode) async => _fundProfile()),
      fundReturnsProvider.overrideWith((ref, thscode) async => _fundReturns()),
      fundDrawdownsProvider.overrideWith(
        (ref, thscode) async => _fundDrawdowns(),
      ),
      fundHoldingsProvider.overrideWith(
        (ref, thscode) async => _fundHoldings(),
      ),
      fundAssetAllocationProvider.overrideWith(
        (ref, thscode) async => _fundAllocation(),
      ),
      fundIndustryAllocationProvider.overrideWith(
        (ref, thscode) async => _data.fundIndustry,
      ),
      fundDiagnosticsProvider.overrideWith(
        (ref, thscode) async => _data.fundDiagnostics,
      ),
      fundPriceHistoryProvider.overrideWith(
        (ref, thscode) async => _fundKlines(),
      ),
      fundNavProvider.overrideWith(
        (ref, query) async => FundNavSeries(points: _fundNavPoints()),
      ),
      fundDividendsProvider.overrideWith(
        (ref, thscode) async => _data.fundDividends,
      ),
      fundNewsProvider.overrideWith(_DemoFundNews.new),
      fundCompanyProvider.overrideWith((ref, companyId) async => null),
    ],
    home: FundDetailPage(thscode: _fundCode, clock: () => _asOf),
    settle: true,
  );
}

Future<void> _pumpSettings(
  WidgetTester tester,
  GlobalKey boundaryKey,
  ThemeData theme,
) async {
  final db = AppDatabase(
    factory: databaseFactoryFfi,
    path: inMemoryDatabasePath,
  );
  addTearDown(db.close);
  await tester.runAsync(() async {
    await db.database;
    await SettingsStore(db).writeLastTokenCheckAt(_asOf);
  });
  await _pumpPage(
    tester,
    theme: theme,
    boundaryKey: boundaryKey,
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      apiTokenControllerProvider.overrideWith(_DemoApiToken.new),
      themeModeProvider.overrideWith(_DemoThemeMode.new),
      appLanguageProvider.overrideWith(_DemoAppLanguage.new),
      themeAccentProvider.overrideWith(_DemoThemeAccent.new),
      riseFallInvertedProvider.overrideWith(_DemoRiseFall.new),
      wifiOnlyRefreshProvider.overrideWith(_DemoWifiOnly.new),
      throttleModeProvider.overrideWith(_DemoThrottle.new),
      watchlistControllerProvider.overrideWith(_DemoWatchlistController.new),
      cacheStatsProvider.overrideWith(
        (ref) => (
          quoteCount: 12,
          barCount: 86,
          updatedAt: _asOf,
          dbBytes: 8 * 1024 * 1024,
        ),
      ),
      instrumentIndexProvider.overrideWith(_DemoIndexController.new),
    ],
    home: const SettingsPage(),
    settle: true,
  );
  // 最后校验时间从数据库异步读取；让真实 DB future 完成后再补一帧。
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 80)),
  );
  await tester.pump();
}

void _registerScreens(
  String label,
  String fileName,
  Future<void> Function(WidgetTester tester, GlobalKey key, ThemeData theme)
  pump,
) {
  for (final mode in const ['dark', 'light']) {
    testWidgets('生成$label截图（中文·$mode）', (tester) async {
      final boundaryKey = GlobalKey();
      final theme = mode == 'dark' ? AppTheme.dark() : AppTheme.light();
      await pump(tester, boundaryKey, theme);
      await _capture(tester, boundaryKey, '$fileName-zh-$mode');
    });
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  setUpAll(() async {
    final snapshot = ScreenshotSnapshot.load(File(kScreenshotSnapshotPath));
    _data = await fetchScreenshotData(
      HithinkFinanceClient(dio: screenshotReplayDio(snapshot)),
      asOf: snapshot.capturedAt,
    );
    await _loadFonts();
  });

  _registerScreens('市场页', 'market', _pumpMarket);
  _registerScreens('自选页', 'watchlist', _pumpWatchlist);
  _registerScreens('快讯页', 'news-flash', (tester, key, theme) {
    return _pumpNews(tester, key, theme, channel: 0);
  });
  _registerScreens('热榜页', 'news-hot', (tester, key, theme) {
    return _pumpNews(tester, key, theme, channel: 1);
  });
  _registerScreens('搜索页', 'search', _pumpSearch);
  _registerScreens('个股详情', 'stock-detail', _pumpStock);
  _registerScreens('基金详情', 'fund-detail', _pumpFund);
  _registerScreens('设置页', 'settings', _pumpSettings);
}
