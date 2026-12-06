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

ResponseBody _json(Object data) => ResponseBody.fromString(
  jsonEncode(data),
  200,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

void main() {
  test('复权因子事件：thscode 透传与除权除息解析', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/corporate-actions/adjustment-factors');
      expect(options.queryParameters['thscode'], '600519.SH');
      return _json(
        _ok({
          'count': 1,
          'item': [
            {
              'ticker': '600519',
              'ex_date_ms': 1761004800000,
              'dividend_per_share': 23.882,
              'per_share_bonus': 0.0,
            },
          ],
        }),
      );
    });
    final events = await _client(adapter).fetchAdjustmentFactors('600519.SH');
    expect(events, hasLength(1));
    expect(events.single.dividendPerShare, 23.882);
    expect(events.single.exDateMs, isNotNull);
  });

  test('期货仓单：合约与日期区间参数、折合手数解析', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/futures/warehouse-receipts/historical');
      expect(options.queryParameters['thscode'], 'CU2612.SHF');
      expect(options.queryParameters['start_date'], '2026-11-01');
      expect(options.queryParameters['end_date'], '2026-11-30');
      return _json(
        _ok({
          'count': 1,
          'item': [
            {
              'date': '2026-11-04',
              'amount': 43246.0,
              'amount_change': -1204.0,
              'equivalent_lots': 8649.2,
            },
          ],
        }),
      );
    });
    final points = await _client(adapter).fetchWarehouseReceipts(
      'CU2612.SHF',
      startDate: '2026-11-01',
      endDate: '2026-11-30',
    );
    expect(points, hasLength(1));
    expect(points.single.amountChange, -1204);
    expect(points.single.equivalentLots, 8649.2);
  });
}
