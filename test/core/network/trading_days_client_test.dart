import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fin_pulse/core/network/hithink_client.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/stub_adapter.dart';

Map<String, Object?> _ok(Object? data) => <String, Object?>{
  'code': 0,
  'message': 'ok',
  'request_id': 'req-test',
  'data': data,
};

HithinkFinanceClient _client(StubAdapter adapter) => HithinkFinanceClient(
  dio: Dio(BaseOptions(baseUrl: 'https://api.example.com'))
    ..httpClientAdapter = adapter,
);

void main() {
  test('交易日历：成对传入 start_date/end_date（yyyyMMdd）并解析日期', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/calendar/trading-days');
      expect(options.queryParameters, {
        'start_date': '20251201',
        'end_date': '20261231',
      });
      return ResponseBody.fromString(
        jsonEncode(
          _ok({
            'item': [
              {'date_ms': 1764518400000, 'date': '20251201'},
              {'date': '20261204'},
              {'date': '坏数据'},
              {'date_ms': 1764604800000},
            ],
          }),
        ),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final days = await _client(adapter).fetchTradingDays(
      start: DateTime(2025, 12, 1),
      end: DateTime(2026, 12, 31),
    );

    // 去重、升序、截断到「日」。
    expect(days, [
      DateTime(2025, 12, 1),
      DateTime(2025, 12, 2),
      DateTime(2026, 12, 4),
    ]);
  });

  test('交易日历：省略区间时不传日期参数（服务端默认最近一年）', () async {
    final adapter = StubAdapter((options) async {
      expect(options.queryParameters, isEmpty);
      return ResponseBody.fromString(
        jsonEncode(
          _ok({
            'item': [
              {'date': '20261204'},
            ],
          }),
        ),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final days = await _client(adapter).fetchTradingDays();
    expect(days, [DateTime(2026, 12, 4)]);
  });

  test('交易日历：start/end 只给一个属于调用错误，不发请求', () async {
    final adapter = StubAdapter((_) async => throw StateError('不应发请求'));
    await expectLater(
      _client(adapter).fetchTradingDays(start: DateTime(2026, 1, 1)),
      throwsArgumentError,
    );
  });
}
