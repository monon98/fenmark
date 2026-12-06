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
  test('龙虎榜机构详情：date 透传、区间与买卖营业部解析', () async {
    final adapter = StubAdapter((options) async {
      expect(
        options.path,
        '/api/a-share/special-data/dragon-tiger-stock-institution',
      );
      expect(options.queryParameters['thscode'], '301052.SZ');
      expect(options.queryParameters['date'], '2026-10-12');
      return _json(
        _ok({
          'timestamp': 1765000000000,
          'trade_date': '2026-10-12',
          'count': 2,
          'thscode': '301052.SZ',
          'item': [
            {
              'range_days': 1,
              'org_buy_value': 100.5,
              'org_sell_value': 20.1,
              'org_net_value': 80.4,
              'org_net_rate': 5.2,
              'org_buy_num': 2,
              'org_sell_num': 1,
              'buy_departments': [
                {'department_id': 'THS59', 'department_name': '机构专用'},
              ],
              'sell_departments': [
                {'department_id': 'T000027098', 'department_name': '国泰海通总部'},
              ],
            },
            {'range_days': 3, 'org_net_value': -12.0},
          ],
        }),
      );
    });
    final detail = await _client(adapter)
        .fetchDragonTigerInstitution('301052.SZ', date: '2026-10-12');
    expect(detail.tradeDate, '2026-10-12');
    expect(detail.ranges, hasLength(2));
    expect(detail.ranges.first.orgBuyNum, 2);
    expect(detail.ranges.first.buyDepartments.single.id, 'THS59');
    expect(detail.ranges[1].orgNetValue, -12);
  });

  test('营业部经典战绩与历史：参数与分页解析', () async {
    final adapter = StubAdapter((options) async {
      if (options.path.endsWith('department-classic-record')) {
        expect(options.queryParameters['department_id'], 'THS59');
        return _json(
          _ok({
            'department_id': 'THS59',
            'department_name': '机构专用',
            'classic_record': {
              'thscode': '603986.SH',
              'name': '兆易创新',
              'board_pattern': '存储芯片',
            },
          }),
        );
      }
      expect(
        options.path,
        '/api/a-share/special-data/dragon-tiger-department-history',
      );
      expect(options.queryParameters['page'], 2);
      expect(options.queryParameters['size'], 30);
      expect(options.queryParameters['min_net_buy_amount'], 100);
      return _json(
        _ok({
          'pagination': {'total': 99, 'pages': 5, 'page': 2, 'size': 30},
          'timestamp': 1765000000000,
          'item': [
            {
              'thscode': '600519.SH',
              'name': '贵州茅台',
              'trade_date': '2026-09-18',
              'net_buy_amount': 12345.0,
              'price_change_ratio_pct': 1.2,
            },
          ],
        }),
      );
    });
    final client = _client(adapter);
    final classic = await client.fetchDragonTigerDepartmentClassic('THS59');
    expect(classic.hasRecord, isTrue);
    expect(classic.stockName, '兆易创新');
    final history = await client.fetchDragonTigerDepartmentHistory(
      'THS59',
      page: 2,
      minNetBuyAmount: 100,
    );
    expect(history.total, 99);
    expect(history.items.single.name, '贵州茅台');
  });
}
