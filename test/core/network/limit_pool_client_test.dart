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
  test('涨停池：分页参数与条目解析', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/limit-up-pool');
      expect(options.queryParameters['page'], 2);
      expect(options.queryParameters['size'], 50);
      expect(options.queryParameters['sort_field'], 'limit_up_time');
      return ResponseBody.fromString(
        jsonEncode(
          _ok({
            'timestamp': 1765000000000,
            'pagination': {'total': 126, 'pages': 3, 'size': 50, 'page': 2},
            'item': [
              {
                'thscode': '603986.SH',
                'ticker': '603986',
                'name': '兆易创新',
                'last_price': 118.23,
                'price_change_ratio_pct': 10.0008,
                'limit_up_time': '09:34',
                'limit_up_reason': '存储芯片',
                'continue_day_text': '2连板',
                'continue_day_cnt': 2,
                'seal_money': 123456789.12,
                'open_times': 1,
                'is_st': false,
              },
            ],
          }),
        ),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });
    final page = await _client(adapter).fetchLimitUpPool(page: 2);
    expect(page.total, 126);
    expect(page.pages, 3);
    expect(page.items, hasLength(1));
    final item = page.items.single;
    expect(item.name, '兆易创新');
    expect(item.continueDayText, '2连板');
    expect(item.limitUpReason, '存储芯片');
    expect(item.sealMoney, closeTo(123456789.12, 0.01));
  });

  test('跌停池：首次/最后跌停时间与换手率', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/limit-down-pool');
      expect(options.queryParameters['sort_field'], 'last_limit_time');
      return ResponseBody.fromString(
        jsonEncode(
          _ok({
            'pagination': {'total': 1, 'pages': 1, 'size': 50, 'page': 1},
            'item': [
              {
                'thscode': '600000.SH',
                'ticker': '600000',
                'name': '浦发银行',
                'last_price': 9.99,
                'price_change_ratio_pct': -10,
                'first_limit_time': '09:31',
                'last_limit_time': '14:57',
                'turnover_ratio_pct': 1.23,
              },
            ],
          }),
        ),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });
    final page = await _client(adapter).fetchLimitDownPool();
    final item = page.items.single;
    expect(item.firstLimitTime, '09:31');
    expect(item.lastLimitTime, '14:57');
    expect(item.turnoverRatioPct, 1.23);
  });

  test('炸板池：空 item 与缺失字段容错', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/limit-break-pool');
      return ResponseBody.fromString(
        jsonEncode(
          _ok({
            'pagination': {'total': 0, 'pages': 0, 'size': 50, 'page': 1},
            'item': [
              {
                'thscode': '000001.SZ',
                'name': '平安银行',
                'last_price': 11.11,
                'price_change_ratio_pct': 5,
                'open_times': 3,
                'first_seal_time': null,
              },
            ],
          }),
        ),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });
    final page = await _client(adapter).fetchLimitBreakPool();
    expect(page.total, 0);
    final item = page.items.single;
    expect(item.ticker, '');
    expect(item.openTimes, 3);
    expect(item.firstSealTime, isNull);
  });
}
