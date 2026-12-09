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
  test('区间收益：thscode 透传，8 档收益/同类均值/排名', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/fund/performance/returns');
      expect(options.queryParameters, {'thscode': '510300.SH'});
      return _json(
        _ok({
          'item': [
            {
              'return_week': -1.41,
              'peer_average_week': -0.44,
              'rank_week': 3741,
              'rank_total_week': 5000,
              'return_month': -2.32,
              'return_year': -10.11,
              'return_nowyear': 2.49,
              'return_now': 121.58,
            },
          ],
        }),
      );
    });
    final returns = await _client(adapter).fetchFundReturns('510300.SH');
    expect(returns.periods, hasLength(10));
    expect(returns.periods.first.label, '近1周');
    expect(returns.periods.first.value, closeTo(-1.41, 1e-9));
    expect(returns.periods.first.peerAverage, closeTo(-0.44, 1e-9));
    expect(returns.periods.first.rank, 3741);
    expect(returns.periods.first.rankTotal, 5000);
    expect(returns.periods[8].label, '今年以来');
    expect(returns.periods[8].value, closeTo(2.49, 1e-9));
    expect(returns.periods[8].peerAverage, isNull);
    expect(returns.periods[8].rank, isNull);
    expect(returns.periods[9].label, '成立以来');
    // 缺省字段为 null，页面显示 --。
    expect(returns.periods[2].value, isNull);
  });

  test('最大回撤：按区间解析百分比原值', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/fund/performance/drawdowns');
      return _json(
        _ok({
          'item': [
            {'week': 2.6384, 'month': 5.228, 'fyear': 35.1367},
          ],
        }),
      );
    });
    final drawdowns = await _client(adapter).fetchFundDrawdowns('510300.SH');
    expect(drawdowns.periods, hasLength(8));
    expect(drawdowns.periods[4].value, isNull);
    expect(drawdowns.periods.last.value, closeTo(35.1367, 1e-9));
  });

  test('资产配置：保留全部报告期行', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/fund/portfolio/asset-allocation');
      return _json(
        _ok({
          'item': [
            {
              'report_date_ms': 1000,
              'stock_ratio_pct': 0,
              'bond_ratio_pct': 0,
              'other_ratio_pct': 0.34,
            },
            {
              'report_date_ms': 2000,
              'stock_ratio_pct': 98.13,
              'bond_ratio_pct': 0,
              'deposit_ratio_pct': 1.72,
              'other_ratio_pct': 0.15,
            },
          ],
        }),
      );
    });
    final allocation = await _client(adapter)
        .fetchFundAssetAllocation('510300.SH');
    expect(allocation.rows, hasLength(2));
    final latest = allocation.rows.firstWhere(
      (row) => (row.stockPct ?? 0) > 90,
    );
    expect(latest.stockPct, closeTo(98.13, 1e-9));
    expect(latest.depositPct, closeTo(1.72, 1e-9));
    expect(allocation.hasData, isTrue);
  });

  test('行业配置：取最新报告期、按占比降序、最多 10 条', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/fund/portfolio/industry-allocation');
      return _json(
        _ok({
          'item': [
            {
              'report_period': '2026Q2',
              'industry_name': '旧期',
              'ratio_pct': 9.0,
            },
            {
              'report_period': '2026Q3',
              'industry_name': '通信',
              'ratio_pct': 5.69,
            },
            {
              'report_period': '2026Q3',
              'industry_name': '食品饮料',
              'ratio_pct': 3.09,
            },
          ],
        }),
      );
    });
    final industry = await _client(adapter)
        .fetchFundIndustryAllocation('510300.SH');
    expect(industry.periods.first.reportPeriod, '2026Q3');
    expect(industry.periods.first.items.first.name, '通信');
    expect(industry.periods.first.items, hasLength(2));
  });

  test('诊断：1/3/5 年五维评分解析', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/fund/diagnostics/detail');
      return _json(
        _ok({
          'item': [
            {
              'dimensions': [
                {
                  'year': '1',
                  'performance_capability_score': '49',
                  'anti_risk_score': '90',
                  'fundamentals_score': '68',
                  'company_score': '85',
                  'manager_score': '92',
                  'integrate_score': '85',
                },
              ],
            },
          ],
        }),
      );
    });
    final diagnostics = await _client(adapter)
        .fetchFundDiagnostics('510300.SH');
    final year = diagnostics.years.single;
    expect(year.year, '1');
    expect(year.performance, closeTo(49, 1e-9));
    expect(year.antiRisk, closeTo(90, 1e-9));
    expect(year.integrate, closeTo(85, 1e-9));
  });

  test('资产配置：report_date_ms 缺失时只保留首个报告期', () async {
    final adapter = StubAdapter((options) async {
      return _json(
        _ok({
          'item': [
            {'stock_ratio_pct': 98.13, 'deposit_ratio_pct': 1.72},
            {'stock_ratio_pct': 60.0, 'deposit_ratio_pct': 10.0},
          ],
        }),
      );
    });
    final allocation = await _client(adapter)
        .fetchFundAssetAllocation('510300.SH');
    expect(allocation.rows, hasLength(1));
    expect(allocation.rows.first.stockPct, closeTo(98.13, 1e-9));
  });

  test('基金资讯分页：offset 原样回传、读取下一页游标与 has_more', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/fund/news/article-list');
      if (options.queryParameters['offset'] == 'cursor-1') {
        expect(options.queryParameters, {
          'thscode': '510300.SH',
          'limit': 20,
          'offset': 'cursor-1',
        });
        return _json(
          _ok({
            'item': [
              {'id': 'n2', 'title': '第二页', 'publish_time_ms': 1765000000000},
            ],
            'offset': null,
            'has_more': false,
          }),
        );
      }
      expect(options.queryParameters, {'thscode': '510300.SH', 'limit': 20});
      return _json(
        _ok({
          'item': [
            {'id': 'n1', 'title': '第一页', 'publish_time_ms': 1764900000000},
          ],
          'offset': 'cursor-1',
          'has_more': true,
        }),
      );
    });
    final first = await _client(adapter).fetchFundNewsPage('510300.SH');
    expect(first.items.single.id, 'n1');
    expect(first.hasMore, isTrue);
    expect(first.nextOffset, 'cursor-1');

    final second = await _client(adapter)
        .fetchFundNewsPage('510300.SH', offset: first.nextOffset);
    expect(second.items.single.id, 'n2');
    expect(second.hasMore, isFalse);
    expect(second.nextOffset, isNull);
  });
}
