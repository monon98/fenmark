import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fenmark/core/config/market_indices.dart';
import 'package:fenmark/core/models/fund.dart';
import 'package:fenmark/core/models/fund_extra.dart';
import 'package:fenmark/core/models/instrument.dart';
import 'package:fenmark/core/models/kline.dart';
import 'package:fenmark/core/models/news_article.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/core/network/hithink_client.dart';

/// 本地快照路径（`tmp/` 已忽略，不进仓库，也不含 API Key）。
const String kScreenshotSnapshotPath = 'tmp/screenshots/snapshot.json';

const String kScreenshotStockCode = '600036.SH';
const String kScreenshotFundCode = '510300.SH';
const String kScreenshotSearchKeyword = '银行';
const int kScreenshotFlashTagId = 21103;

/// 首页展示的指数（与截图工具原有布局一致，取真实行情）。
const List<String> kScreenshotIndexCodes = <String>[
  '000001.SH',
  '399001.SZ',
  '399006.SZ',
  '000300.SH',
  '000905.SH',
  '000688.SH',
];

/// 自选「核心持仓」的真实行情代码。
const List<String> kScreenshotWatchlistStockCodes = <String>[
  '000001.SZ',
  '300750.SZ',
  '000858.SZ',
  '601318.SH',
  '600036.SH',
];

/// 自选「指数观察」。
const List<String> kScreenshotWatchlistIndexCodes = <String>[
  '000001.SH',
  '399001.SZ',
  '399006.SZ',
];

/// 阶段 1 抓取、阶段 2 回放共用的真实截图数据包。
///
/// 数据全部来自同花顺接口（行情、K 线、基金档案、资讯）；仅页面结构与
/// 少量演示标签（自选分组名、异动解读文案）属于 UI 演示骨架。
class ScreenshotData {
  const ScreenshotData({
    required this.asOf,
    required this.indexQuotes,
    required this.watchlistStockQuotes,
    required this.watchlistStockInstruments,
    required this.stockKlines,
    required this.fundProfile,
    required this.fundReturns,
    required this.fundDrawdowns,
    required this.fundHoldings,
    required this.fundAllocation,
    required this.fundIndustry,
    required this.fundDiagnostics,
    required this.fundPriceKlines,
    required this.fundNav,
    required this.fundDividends,
    required this.fundQuote,
    required this.searchResults,
    required this.hotNews,
    required this.flashItems,
  });

  final DateTime asOf;
  final List<Quote> indexQuotes;
  final Map<String, Quote> watchlistStockQuotes;
  final Map<String, Instrument> watchlistStockInstruments;
  final List<Kline> stockKlines;
  final FundProfile fundProfile;
  final FundReturns fundReturns;
  final FundDrawdowns fundDrawdowns;
  final FundHoldings fundHoldings;
  final FundAssetAllocation fundAllocation;
  final FundIndustryAllocation fundIndustry;
  final FundDiagnostics fundDiagnostics;
  final List<Kline> fundPriceKlines;
  final FundNavSeries fundNav;
  final FundDividends fundDividends;
  final Quote fundQuote;
  final List<Instrument> searchResults;
  final NewsFeedPage hotNews;
  final List<FlashItem> flashItems;

  Quote indexQuote(String code) => indexQuotes.firstWhere(
    (quote) => quote.thscode.toUpperCase() == code.toUpperCase(),
    orElse: () => throw StateError('截图快照缺少指数行情：$code'),
  );

  Quote stockQuote(String code) =>
      watchlistStockQuotes[code] ?? (throw StateError('截图快照缺少股票行情：$code'));

  Instrument stockInstrument(String code) =>
      watchlistStockInstruments[code] ?? (throw StateError('截图快照缺少标的名称：$code'));

  String indexName(String code) => kMarketIndices
      .firstWhere(
        (item) => item.code == code,
        orElse: () => (code: code, name: code),
      )
      .name;

  /// 与 `QuoteRepository._klineToQuote` 一致：日 K → 图表/最近 K 线轻量行情。
  List<Quote> get stockBars => [
    for (final bar in stockKlines)
      Quote(
        thscode: bar.thscode,
        timestamp: bar.dateMs,
        lastPrice: bar.closePrice,
        openPrice: bar.openPrice,
        highPrice: bar.highPrice,
        lowPrice: bar.lowPrice,
        volume: bar.volume,
        turnover: bar.turnover,
        cachedAt: bar.cachedAt,
      ),
  ];
}

/// 抓取一整套真实截图数据；阶段 1 与回放阶段调用同一函数，保证请求键一致。
Future<ScreenshotData> fetchScreenshotData(
  HithinkFinanceClient client, {
  required DateTime asOf,
}) async {
  final indexQuotes = await client.fetchIndexQuotes(kScreenshotIndexCodes);
  final stockQuotes = await client.fetchQuotes(kScreenshotWatchlistStockCodes);
  final stockInstruments = <String, Instrument>{};
  for (final code in kScreenshotWatchlistStockCodes) {
    final items = await client.searchTickers(code.split('.').first, limit: 5);
    final match = items
        .where((item) => item.thscode.toUpperCase() == code)
        .firstOrNull;
    if (match == null) {
      throw StateError('搜索接口未返回截图所需标的：$code');
    }
    stockInstruments[code] = match;
  }

  final stockKlines = await client.fetchHistory(
    kScreenshotStockCode,
    start: asOf.subtract(const Duration(days: 190)),
    end: asOf,
    adjust: AdjustType.forward,
    interval: KlineInterval.day,
    isIndex: false,
  );

  final fundProfile = await client.fetchFundProfile(kScreenshotFundCode);
  if (fundProfile == null) {
    throw StateError('基金档案接口未返回：$kScreenshotFundCode');
  }
  final fundReturns = await client.fetchFundReturns(kScreenshotFundCode);
  final fundDrawdowns = await client.fetchFundDrawdowns(kScreenshotFundCode);
  final fundHoldings = await client.fetchFundHoldings(kScreenshotFundCode);
  final fundAllocation = await client.fetchFundAssetAllocation(
    kScreenshotFundCode,
  );
  final fundIndustry = await client.fetchFundIndustryAllocation(
    kScreenshotFundCode,
  );
  final fundDiagnostics = await client.fetchFundDiagnostics(
    kScreenshotFundCode,
  );
  final fundPriceKlines = await client.fetchFundPriceHistory(
    kScreenshotFundCode,
    start: asOf.subtract(const Duration(days: 365)),
    end: asOf,
  );
  final fundNav = await client.fetchFundNav(
    kScreenshotFundCode,
    range: 'year',
    navType: 'unit',
  );
  final fundDividends = await client.fetchFundDividends(kScreenshotFundCode);
  final fundSnapshot =
      await client.fetchFundSnapshot(kScreenshotFundCode) ??
      (throw StateError('基金行情快照为空：$kScreenshotFundCode'));
  // 基金快照接口的 item 不带 timestamp，展示时用抓取时刻兜底，避免「数据时间 --」。
  final fundQuote = fundSnapshot.timestamp == null
      ? fundSnapshot.copyWith(timestamp: asOf.millisecondsSinceEpoch)
      : fundSnapshot;

  final searchResults = await client.searchTickers(
    kScreenshotSearchKeyword,
    limit: 6,
  );
  final hotNews = await client.fetchHotTopics();
  final flashItems = await client.fetchFlashList(tagId: kScreenshotFlashTagId);

  final quotesByCode = {for (final quote in stockQuotes) quote.thscode: quote};
  for (final code in kScreenshotWatchlistStockCodes) {
    if (!quotesByCode.containsKey(code)) {
      throw StateError('行情接口未返回截图所需标的：$code');
    }
  }
  final indexByCode = {for (final quote in indexQuotes) quote.thscode: quote};
  for (final code in kScreenshotIndexCodes) {
    if (!indexByCode.containsKey(code)) {
      throw StateError('指数行情接口未返回截图所需指数：$code');
    }
  }

  return ScreenshotData(
    asOf: asOf,
    indexQuotes: indexQuotes,
    watchlistStockQuotes: quotesByCode,
    watchlistStockInstruments: stockInstruments,
    stockKlines: stockKlines,
    fundProfile: fundProfile,
    fundReturns: fundReturns,
    fundDrawdowns: fundDrawdowns,
    fundHoldings: fundHoldings,
    fundAllocation: fundAllocation,
    fundIndustry: fundIndustry,
    fundDiagnostics: fundDiagnostics,
    fundPriceKlines: fundPriceKlines,
    fundNav: fundNav,
    fundDividends: fundDividends,
    fundQuote: fundQuote,
    searchResults: searchResults,
    hotNews: hotNews,
    flashItems: flashItems,
  );
}

/// 阶段 1 落盘的请求响应集合。
class ScreenshotSnapshot {
  const ScreenshotSnapshot({required this.capturedAt, required this.responses});

  static const int version = 1;

  final DateTime capturedAt;
  final Map<String, dynamic> responses;

  factory ScreenshotSnapshot.load(File file) {
    if (!file.existsSync()) {
      throw StateError(
        '找不到截图快照 ${file.path}；先运行抓取阶段：'
        'flutter test tool/screenshots/capture_screenshot_data_test.dart',
      );
    }
    final raw = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    if (raw['version'] != version) {
      throw StateError('截图快照版本不匹配（期望 $version，实际 ${raw['version']}）');
    }
    final capturedAtMs = raw['captured_at_ms'] as int?;
    final responses = raw['responses'];
    if (capturedAtMs == null || responses is! Map) {
      throw StateError('截图快照格式不完整：${file.path}');
    }
    return ScreenshotSnapshot(
      capturedAt: DateTime.fromMillisecondsSinceEpoch(capturedAtMs),
      responses: responses.map(
        (key, value) => MapEntry(key.toString(), value as dynamic),
      ),
    );
  }

  void save(File file) {
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(
      jsonEncode(<String, dynamic>{
        'version': version,
        'captured_at_ms': capturedAt.millisecondsSinceEpoch,
        'responses': responses,
      }),
      flush: true,
    );
  }
}

/// 请求键：仅方法 + 路径 + 排序后的查询参数，不落请求头（密钥不入快照）。
String screenshotRequestKey(RequestOptions options) {
  final params = Map<String, String>.from(options.uri.queryParameters);
  final keys = params.keys.toList()..sort();
  final query = keys
      .map((key) => '$key=${Uri.encodeQueryComponent(params[key]!)}')
      .join('&');
  return '${options.method.toUpperCase()} ${options.uri.path}'
      '${query.isEmpty ? '' : '?$query'}';
}

/// 阶段 1 记录真实接口响应（只记录成功解码的业务响应）。
class ScreenshotRecorder extends Interceptor {
  final Map<String, dynamic> responses = <String, dynamic>{};

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final data = response.data;
    final normalized = data is String ? jsonDecode(data) : data;
    if (normalized is Map && normalized['code'] == 0) {
      responses[screenshotRequestKey(response.requestOptions)] = normalized;
    }
    handler.next(response);
  }
}

/// 阶段 2 回放 Dio：只读本地快照，任何未记录请求都直接报错。
class ScreenshotReplayAdapter implements HttpClientAdapter {
  ScreenshotReplayAdapter(this.responses);

  final Map<String, dynamic> responses;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final key = screenshotRequestKey(options);
    final data = responses[key];
    if (data == null) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.unknown,
        error: '截图快照缺少请求：$key',
        message: '截图快照缺少请求：$key',
      );
    }
    return ResponseBody.fromString(
      jsonEncode(data),
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// 从快照构建只读回放 Dio（不发起任何网络请求）。
Dio screenshotReplayDio(ScreenshotSnapshot snapshot) {
  return Dio(BaseOptions(baseUrl: 'https://snapshot.invalid'))
    ..interceptors.clear()
    ..httpClientAdapter = ScreenshotReplayAdapter(snapshot.responses);
}
