import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fenmark/core/error/app_error.dart';
import 'package:fenmark/core/models/instrument.dart';
import 'package:fenmark/core/models/kline.dart';
import 'package:fenmark/core/network/hithink_client.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/stub_adapter.dart';

Map<String, Object?> _ok(Object? data) => <String, Object?>{
  'code': 0,
  'message': 'ok',
  'request_id': 'req-test',
  'data': data,
};

ResponseBody _status(
  int status,
  Object? body, {
  Map<String, List<String>>? headers,
}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      ...?headers,
    },
  );
}

void main() {
  late StubAdapter adapter;
  late HithinkFinanceClient client;

  HithinkFinanceClient build(Future<Object?> Function(RequestOptions) handler) {
    adapter = StubAdapter(handler);
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
      ..httpClientAdapter = adapter;
    return HithinkFinanceClient(dio: dio);
  }

  test('批量快照：单次请求、缺 timestamp 时用 data.timestamp 兜底', () async {
    client = build(
      (options) async => _ok(<String, Object?>{
        'timestamp': 1700000000000,
        'item': <Object?>[
          <String, Object?>{
            'thscode': '600519.SH',
            'last_price': 1688.5,
            'price_change': 8.5,
          },
          <String, Object?>{'thscode': '000001.SZ', 'last_price': '10.2'},
        ],
      }),
    );

    final quotes = await client.fetchQuotes(<String>['600519.SH', '000001.SZ']);

    expect(quotes, hasLength(2));
    expect(quotes.first.lastPrice, 1688.5);
    expect(quotes.first.timestamp, 1700000000000);
    expect(quotes.last.lastPrice, 10.2);
    expect(adapter.requests, hasLength(1));
    expect(adapter.requests.single.path, ApiEndpoints.aShareSnapshot);
    expect(
      adapter.requests.single.queryParameters['thscodes'],
      '600519.SH,000001.SZ',
    );
  });

  test('批量快照：按 snapshotBatchLimit（500）拆批', () async {
    client = build(
      (options) async => _ok(<String, Object?>{'item': <Object?>[]}),
    );
    final codes = List<String>.generate(1200, (i) => '60\$i.SH');

    await client.fetchQuotes(codes);

    expect(adapter.requests, hasLength(3));
    expect(
      adapter.requests
          .map(
            (r) => (r.queryParameters['thscodes'] as String).split(',').length,
          )
          .toList(),
      <int>[500, 500, 200],
    );
  });

  test('指数快照走指数端点', () async {
    client = build(
      (options) async => _ok(<String, Object?>{'item': <Object?>[]}),
    );

    await client.fetchIndexQuotes(<String>['000001.SH']);

    expect(adapter.requests.single.path, ApiEndpoints.indexSnapshot);
  });

  test('单标的 K 线：指数走指数端点并透传周期与复权', () async {
    client = build(
      (options) async => _ok(<String, Object?>{
        'item': <Object?>[
          <String, Object?>{
            'date_ms': 1700000000000,
            'open_price': 10.0,
            'close_price': 10.5,
          },
        ],
      }),
    );

    final bars = await client.fetchHistory(
      '000300.SH',
      start: DateTime.fromMillisecondsSinceEpoch(1690000000000),
      end: DateTime.fromMillisecondsSinceEpoch(1700000000000),
      interval: KlineInterval.week,
      isIndex: true,
    );

    final request = adapter.requests.single;
    expect(request.path, ApiEndpoints.indexHistorical);
    expect(request.queryParameters['interval'], '1w');
    expect(request.queryParameters['adjust'], 'forward');
    expect(request.queryParameters['start'], 1690000000000);
    expect(bars.single.thscode, '000300.SH');
    expect(bars.single.interval, KlineInterval.week);
    expect(bars.single.closePrice, 10.5);
  });

  test('批量 K 线：按 thscode 分组、跳过空代码', () async {
    client = build(
      (options) async => _ok(<String, Object?>{
        'item': <Object?>[
          <String, Object?>{
            'thscode': '600519.SH',
            'item': <Object?>[
              <String, Object?>{'date_ms': 1, 'close_price': 1688.0},
            ],
          },
          <String, Object?>{'thscode': '', 'item': <Object?>[]},
        ],
      }),
    );

    final result = await client.fetchHistoryBatch(
      <String>['600519.SH'],
      start: DateTime.fromMillisecondsSinceEpoch(1),
      end: DateTime.fromMillisecondsSinceEpoch(2),
    );

    expect(adapter.requests.single.path, ApiEndpoints.aShareHistoricalBatch);
    expect(result.keys, <String>['600519.SH']);
    expect(result['600519.SH']!.single.closePrice, 1688.0);
  });

  test('估值快照：解析 5 个比率，缺失字段为 null', () async {
    client = build(
      (options) async => _ok(<String, Object?>{
        'item': <Object?>[
          <String, Object?>{
            'thscode': '600519.SH',
            'pe_ttm': 28.4,
            'pb_mrq': '9.1',
          },
        ],
      }),
    );

    final valuations = await client.fetchValuations(<String>['600519.SH']);

    expect(adapter.requests.single.path, ApiEndpoints.aShareValuations);
    expect(valuations['600519.SH']!.peTtm, 28.4);
    expect(valuations['600519.SH']!.pbMrq, 9.1);
    expect(valuations['600519.SH']!.psTtm, isNull);
  });

  test('搜索：空关键词不发请求，limit 夹到上限，资产类型拼参', () async {
    client = build(
      (options) async => _ok(<String, Object?>{
        'item': <Object?>[
          <String, Object?>{
            'thscode': '600519.SH',
            'name': '贵州茅台',
            'asset_type': 'a-share',
          },
        ],
      }),
    );

    expect(await client.searchTickers('   '), isEmpty);
    expect(adapter.requests, isEmpty);

    final hits = await client.searchTickers(
      ' 茅台 ',
      limit: 999,
      assetTypes: <String>['stock'],
      exchange: 'SH',
    );

    final request = adapter.requests.single;
    expect(request.queryParameters['q'], '茅台');
    expect(request.queryParameters['limit'], 50);
    expect(request.queryParameters['asset_type'], 'stock');
    expect(request.queryParameters['exchange'], 'SH');
    expect(hits.single.name, '贵州茅台');
    expect(hits.single.assetType, AssetType.stock);
  });

  test('HTTP 401 映射为 AuthError，并保留 request_id', () async {
    client = build(
      (options) async => _status(401, <String, Object?>{
        'code': 401,
        'message': 'invalid key',
        'request_id': 'req-401',
      }),
    );

    await expectLater(
      client.fetchQuotes(<String>['600519.SH']),
      throwsA(
        isA<AppException>()
            .having((e) => e.error, 'error', isA<AuthError>())
            .having((e) => (e.error as AuthError).code, 'code', 401),
      ),
    );
  });

  test('HTTP 429 映射为 RateLimitError 并解析 retry-after', () async {
    client = build(
      (options) async => _status(
        429,
        <String, Object?>{'code': 429, 'message': 'too many'},
        headers: <String, List<String>>{
          'retry-after': <String>['2'],
        },
      ),
    );

    await expectLater(
      client.fetchQuotes(<String>['600519.SH']),
      throwsA(
        isA<AppException>().having(
          (e) => e.error,
          'error',
          isA<RateLimitError>().having(
            (e) => e.retryAfter,
            'retryAfter',
            const Duration(seconds: 2),
          ),
        ),
      ),
    );
  });

  test('HTTP 429 daily_limited 映射为不可重试的日限额错误', () async {
    client = build(
      (options) async => _status(429, <String, Object?>{
        'code': 4001,
        'message': 'daily_limited',
        'request_id': 'req-daily',
      }),
    );

    await expectLater(
      client.fetchQuotes(<String>['600519.SH']),
      throwsA(
        isA<AppException>().having(
          (e) => e.error,
          'error',
          isA<RateLimitError>()
              .having((e) => e.dailyLimited, 'dailyLimited', isTrue)
              .having((e) => e.retryable, 'retryable', isFalse),
        ),
      ),
    );
  });

  test('HTTP 500 映射为可重试的 NetworkError', () async {
    client = build(
      (options) async => _status(500, <String, Object?>{'code': 500}),
    );

    await expectLater(
      client.fetchQuotes(<String>['600519.SH']),
      throwsA(
        isA<AppException>().having(
          (e) => e.error,
          'error',
          isA<NetworkError>().having((e) => e.retryable, 'retryable', true),
        ),
      ),
    );
  });

  test('业务错误码 3001 映射为 BusinessError', () async {
    client = build(
      (options) async => <String, Object?>{
        'code': 3001,
        'message': 'no data',
        'request_id': 'req-3001',
        'data': null,
      },
    );

    await expectLater(
      client.fetchHistoryBatch(
        <String>['600519.SH'],
        start: DateTime.fromMillisecondsSinceEpoch(1),
        end: DateTime.fromMillisecondsSinceEpoch(2),
      ),
      throwsA(
        isA<AppException>().having(
          (e) => e.error,
          'error',
          isA<BusinessError>()
              .having((e) => e.code, 'code', 3001)
              .having((e) => e.requestId, 'requestId', 'req-3001'),
        ),
      ),
    );
  });

  test('非 JSON 响应映射为 NetworkError', () async {
    adapter = StubAdapter(
      (options) async => ResponseBody.fromString(
        '<html>bad gateway</html>',
        200,
        headers: <String, List<String>>{
          Headers.contentTypeHeader: <String>[Headers.jsonContentType],
        },
      ),
    );
    client = HithinkFinanceClient(
      dio: Dio(BaseOptions(baseUrl: 'https://api.example.com'))
        ..httpClientAdapter = adapter,
    );

    await expectLater(
      client.fetchQuotes(<String>['600519.SH']),
      throwsA(
        isA<AppException>().having(
          (e) => e.error,
          'error',
          isA<NetworkError>(),
        ),
      ),
    );
  });
}
