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

ResponseBody _json(Object? data) => ResponseBody.fromString(
  jsonEncode(data),
  200,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

void main() {
  test('净值序列：range/nav_type 透传，按日期升序', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/fund/performance/nav');
      expect(options.queryParameters, {
        'thscode': '510300.SH',
        'range': '3y',
        'nav_type': 'unit',
      });
      return _json(
        _ok({
          'item': [
            {'nav_date': 1796227200000, 'unit_nav': 4.1},
            {'nav_date': 1796140800000, 'unit_nav': 4.0},
          ],
        }),
      );
    });
    final nav = await _client(adapter).fetchFundNav('510300.SH', range: '3y');
    expect(nav.points, hasLength(2));
    expect(nav.points.first.unitNav, 4.0);
    expect(nav.points.last.unitNav, 4.1);
  });

  test('分红：解析次数、合计与除息日倒序', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/fund/corporate-actions/dividends');
      return _json(
        _ok({
          'dividend_count': 2,
          'dividend_total': 0.42,
          'item': [
            {
              'per_ten_cash_before_tax': 0.2,
              'ex_dividend_date_ms': 1700000000000,
            },
            {
              'per_ten_cash_before_tax': 0.22,
              'ex_dividend_date_ms': 1800000000000,
            },
          ],
        }),
      );
    });
    final dividends = await _client(adapter).fetchFundDividends('510300.SH');
    expect(dividends.count, 2);
    expect(dividends.total, 0.42);
    expect(dividends.items.first.exDividendDateMs, 1800000000000);
  });

  test('报告期：stock/bond 路径与 report_type 透传', () async {
    var calls = 0;
    final adapter = StubAdapter((options) async {
      calls += 1;
      expect(options.queryParameters['report_type'], 'quarter');
      final path = options.path;
      if (path.contains('bond')) {
        expect(path, '/api/fund/portfolio/bond-report-dates');
      } else {
        expect(path, '/api/fund/portfolio/stock-report-dates');
      }
      return _json(
        _ok({
          'item': [
            {
              'report_type': 'quarter',
              'report_type_name': '2026年三季度',
              'end_date_ms': 1790000000000,
            },
          ],
        }),
      );
    });
    final client = _client(adapter);
    final stock = await client.fetchFundReportDates('510300.SH');
    final bond = await client.fetchFundReportDates('510300.SH', kind: 'bond');
    expect(stock.single.typeName, '2026年三季度');
    expect(bond.single.endDateMs, 1790000000000);
    expect(calls, 2);
  });

  test('历史持仓：end_date 使用 yyyy-MM-dd 且解析占比', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/fund/portfolio/stock-history');
      expect(options.queryParameters['report_type'], 'quarter');
      expect(options.queryParameters['end_date'], '2026-09-30');
      return _json(
        _ok({
          'item': [
            {
              'thscode': '300308.SZ',
              'ticker': '300308',
              'name': '中际旭创',
              'hold_ratio': 3.56,
              'market_value': 1200000000,
              'rank': 1,
            },
          ],
        }),
      );
    });
    final history = await _client(adapter)
        .fetchFundStockHistory('510300.SH', endDate: '2026-09-30');
    expect(history.items.single.name, '中际旭创');
    expect(history.items.single.ratioPct, 3.56);
  });
}
