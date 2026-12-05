import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fin_pulse/core/models/kline.dart';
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
  test('指数批量日 K：只传 1d + 毫秒窗口，解析嵌套 item', () async {
    final start = DateTime(2024, 1, 1);
    final end = DateTime(2026, 12, 5);
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share-index/prices/historical-batch');
      expect(options.queryParameters['thscodes'], '000300.SH,000001.SH');
      expect(options.queryParameters['interval'], '1d');
      expect(options.queryParameters['start'], start.millisecondsSinceEpoch);
      expect(options.queryParameters['end'], end.millisecondsSinceEpoch);
      return ResponseBody.fromString(
        jsonEncode(
          _ok({
            'item': [
              {
                'thscode': '000300.SH',
                'timestamp': '2026-12-05',
                'item': [
                  {
                    'date_ms': 1764864000000,
                    'open_price': 3900.0,
                    'high_price': 3920.0,
                    'low_price': 3880.0,
                    'close_price': 3910.0,
                  },
                ],
              },
              {
                'thscode': '000001.SH',
                'item': [
                  {'date_ms': 1764864000000, 'close_price': 3200.0},
                ],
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

    final result = await _client(adapter).fetchIndexHistoryBatch(
      ['000300.SH', '000001.SH'],
      start: start,
      end: end,
    );

    expect(result.keys, containsAll(['000300.SH', '000001.SH']));
    final bars = result['000300.SH']!;
    expect(bars, hasLength(1));
    expect(bars.single.closePrice, 3910.0);
    // 指数批量接口没有复权概念，客户端统一标 none。
    expect(bars.single.adjust, AdjustType.none);
    expect(bars.single.interval, KlineInterval.day);
  });

  test('个股所属指数：解析 index_list 并跳过空条目', () async {
    final adapter = StubAdapter((options) async {
      expect(
        options.path,
        '/api/a-share-index/constituents/ths-index-list-by-stock',
      );
      expect(options.queryParameters['thscode'], '600519.SH');
      return ResponseBody.fromString(
        jsonEncode(
          _ok({
            'item': [
              {
                'thscode': '600519.SH',
                'index_list': [
                  {'thscode': '881273.TI', 'name': '白酒', 'type': 'industry'},
                  {
                    'thscode': '885525.TI',
                    'name': '白酒概念',
                    'type': 'cn_concept',
                  },
                  {'thscode': '', 'name': '坏数据', 'type': 'region'},
                ],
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

    final refs = await _client(adapter).fetchStockIndexList('600519.SH');

    expect(refs, hasLength(2));
    expect(refs.first.thscode, '881273.TI');
    expect(refs.first.typeLabel, '行业');
    expect(refs.last.typeLabel, '概念');
  });
}
