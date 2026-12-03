import 'package:dio/dio.dart';
import 'package:fin_pulse/core/data/quote_repository.dart';
import 'package:fin_pulse/core/models/kline.dart';
import 'package:fin_pulse/core/models/quote.dart';
import 'package:fin_pulse/core/network/hithink_client.dart';
import 'package:fin_pulse/core/storage/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// 记录调用、按周期造数据的假客户端：验证「日 K 走单标的、周/月走批量」的路由。
class _FakeClient extends HithinkFinanceClient {
  _FakeClient() : super(dio: Dio());

  int singleCalls = 0;
  int batchCalls = 0;
  int indexCalls = 0;
  KlineInterval? lastBatchInterval;
  KlineInterval? lastSingleInterval;
  bool? lastSingleIsIndex;

  @override
  Future<List<Quote>> fetchIndexQuotes(List<String> thscodes) async {
    indexCalls += 1;
    return const <Quote>[];
  }

  @override
  Future<List<Kline>> fetchHistory(
    String thscode, {
    required DateTime start,
    required DateTime end,
    AdjustType adjust = AdjustType.forward,
    KlineInterval interval = KlineInterval.day,
    bool isIndex = false,
  }) async {
    singleCalls += 1;
    lastSingleInterval = interval;
    lastSingleIsIndex = isIndex;
    return _bars(thscode, interval, adjust, start, end);
  }

  @override
  Future<Map<String, List<Kline>>> fetchHistoryBatch(
    List<String> thscodes, {
    required DateTime start,
    required DateTime end,
    KlineInterval interval = KlineInterval.day,
    AdjustType adjust = AdjustType.forward,
  }) async {
    batchCalls += 1;
    lastBatchInterval = interval;
    return {
      for (final code in thscodes)
        code: _bars(code, interval, adjust, start, end),
    };
  }

  List<Kline> _bars(
    String thscode,
    KlineInterval interval,
    AdjustType adjust,
    DateTime start,
    DateTime end,
  ) {
    // 覆盖到「结束日前一天」，_coversRange 才认为缓存完整（日 K 允许差 3 天）。
    const count = 10;
    final step =
        end
            .subtract(const Duration(days: 1))
            .difference(start)
            .inMilliseconds ~/
        (count - 1);
    final now = DateTime.now();
    return [
      for (var i = 0; i < count; i++)
        Kline(
          thscode: thscode,
          interval: interval,
          adjust: adjust,
          dateMs: start.millisecondsSinceEpoch + step * i,
          openPrice: 10.0 + i,
          highPrice: 11.0 + i,
          lowPrice: 9.0 + i,
          closePrice: 10.5 + i,
          volume: 1000.0,
          turnover: 10500.0,
          cachedAt: now.millisecondsSinceEpoch,
        ),
    ];
  }
}

void main() {
  setUpAll(sqfliteFfiInit);

  late AppDatabase database;
  late _FakeClient client;
  late QuoteRepository repository;
  late DateTime start;
  late DateTime end;

  setUp(() {
    database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    client = _FakeClient();
    repository = QuoteRepository(client: client, database: database);
    end = DateTime.now();
    start = end.subtract(const Duration(days: 10));
  });

  tearDown(() async {
    await database.close();
  });

  test('日 K 走单标的接口，并把结果写入缓存', () async {
    final result = await repository.loadHistory(
      '600519.SH',
      start: start,
      end: end,
      ttl: const Duration(hours: 1),
    );

    // K 线转 Quote 时必须保留开盘价：此前它被误写进 prevPrice，
    // 导致蜡烛实体恒为「一字线」。
    expect(result.quotes, isNotEmpty);
    expect(result.quotes.first.openPrice, isNotNull);
    expect(result.quotes.first.openPrice, 10.0);

    expect(client.singleCalls, 1);
    expect(client.batchCalls, 0);
    expect(result.quotes, hasLength(10));
    expect(result.quotes.first.timestamp, start.millisecondsSinceEpoch);
    expect(result.quotes.first.lastPrice, 10.5);
    expect(result.fromCache, isFalse);

    // 第二次：命中缓存，不再发请求。
    final cached = await repository.loadHistory(
      '600519.SH',
      start: start,
      end: end,
      ttl: const Duration(hours: 1),
    );
    expect(client.singleCalls, 1);
    expect(cached.fromCache, isTrue);
    expect(cached.quotes, hasLength(10));
  });

  test('周 K 走批量接口兜底（单标的接口不支持 1w）', () async {
    final result = await repository.loadHistory(
      '600519.SH',
      start: start,
      end: end,
      ttl: const Duration(hours: 1),
      interval: KlineInterval.week,
    );

    expect(client.batchCalls, 1);
    expect(client.singleCalls, 0);
    expect(client.lastBatchInterval, KlineInterval.week);
    expect(result.quotes, hasLength(10));

    // 缓存按 (interval, adjust) 隔离：周 K 不会污染日 K。
    final daily = await repository.loadHistory(
      '600519.SH',
      start: start,
      end: end,
      ttl: const Duration(hours: 1),
    );
    expect(daily.fromCache, isFalse);
    expect(client.singleCalls, 1);
  });

  test('批量接口返回空组时给空列表，不抛异常', () async {
    final emptyClient = _EmptyClient();
    final repo = QuoteRepository(client: emptyClient, database: database);
    final result = await repo.loadHistory(
      '000001.SZ',
      start: start,
      end: end,
      ttl: const Duration(hours: 1),
      interval: KlineInterval.month,
    );
    expect(result.quotes, isEmpty);
  });

  test('缓存统计与分表清理', () async {
    await repository.loadHistory(
      '600519.SH',
      start: start,
      end: end,
      ttl: const Duration(hours: 1),
    );

    final stats = await repository.cacheStats();
    expect(stats.barCount, 10);
    expect(stats.quoteCount, 0);
    expect(stats.updatedAt, isNotNull);

    await repository.clearBars();
    final cleared = await repository.cacheStats();
    expect(cleared.barCount, 0);
    expect(cleared.updatedAt, isNull);
  });

  test('超过保留期的缓存被清理，新写入的保留', () async {
    await repository.loadHistory(
      '600519.SH',
      start: start,
      end: end,
      ttl: const Duration(hours: 1),
    );
    final db = await database.database;
    final old = DateTime.now()
        .subtract(const Duration(days: 31))
        .millisecondsSinceEpoch;
    await db.insert(DbTables.klines, <String, Object?>{
      'thscode': '000001.SZ',
      'interval': '1d',
      'adjust': 'forward',
      'date_ms': old,
      'open_price': 1.0,
      'high_price': 1.0,
      'low_price': 1.0,
      'close_price': 1.0,
      'volume': 1.0,
      'turnover': 1.0,
      'cached_at': old,
    });
    await db.insert(DbTables.quoteSnapshots, <String, Object?>{
      'thscode': '000001.SZ',
      'cached_at': old,
      'stale': 0,
    });

    final result = await repository.pruneExpired();
    expect(result.deletedBars, 1);
    expect(result.deletedQuotes, 1);
    expect((await repository.cacheStats()).barCount, 10);
  });

  test('强制刷新跳过缓存', () async {
    await repository.loadHistory(
      '600519.SH',
      start: start,
      end: end,
      ttl: const Duration(hours: 1),
    );
    await repository.loadHistory(
      '600519.SH',
      start: start,
      end: end,
      ttl: const Duration(hours: 1),
      forceRefresh: true,
    );
    expect(client.singleCalls, 2);
  });

  test('指数 K 线走指数端点，周/月周期也原样透传', () async {
    final result = await repository.loadHistory(
      '000001.SH',
      start: start,
      end: end,
      ttl: const Duration(hours: 1),
      interval: KlineInterval.week,
      isIndex: true,
    );

    expect(result.quotes, isNotEmpty);
    expect(client.lastSingleIsIndex, isTrue);
    expect(client.lastSingleInterval, KlineInterval.week);
    expect(client.batchCalls, 0);
  });

  test('指数行情走指数快照接口', () async {
    await repository.loadQuotes(
      const ['000001.SH'],
      ttl: const Duration(seconds: 30),
      isIndex: true,
    );

    expect(client.indexCalls, 1);
  });
}

class _EmptyClient extends HithinkFinanceClient {
  _EmptyClient() : super(dio: Dio());

  @override
  Future<List<Kline>> fetchHistory(
    String thscode, {
    required DateTime start,
    required DateTime end,
    AdjustType adjust = AdjustType.forward,
    KlineInterval interval = KlineInterval.day,
    bool isIndex = false,
  }) async => const [];

  @override
  Future<Map<String, List<Kline>>> fetchHistoryBatch(
    List<String> thscodes, {
    required DateTime start,
    required DateTime end,
    KlineInterval interval = KlineInterval.day,
    AdjustType adjust = AdjustType.forward,
  }) async => {thscodes.first: const []};
}
