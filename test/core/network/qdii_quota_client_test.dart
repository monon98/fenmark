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
  test('QDII 汇总：tab 编码为 JSON 数组，data 为 List', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/fund/quota/summary');
      expect(options.queryParameters['tab'], '["nazhi100"]');
      return ResponseBody.fromString(
        jsonEncode(
          _ok([
            {
              'name': 'nazhi100',
              'unlimited': '0',
              'total_limit': '10690.00',
              'total': '25',
              'buy': '25',
            },
          ]),
        ),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });
    final summaries = await _client(adapter)
        .fetchQdiiQuotaSummary(const ['nazhi100']);
    expect(summaries, hasLength(1));
    expect(summaries.single.total, '25');
    expect(summaries.single.totalLimit, '10690.00');
    expect(summaries.single.label, '纳指100');
  });

  test('QDII 列表：buy 参数与子分类/fund_list 解析', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/fund/quota/list');
      expect(options.queryParameters['tab'], '["biaopu"]');
      expect(options.queryParameters['buy'], 'true');
      return ResponseBody.fromString(
        jsonEncode(
          _ok([
            {
              'name': '标普',
              'sub_tab': [
                {
                  'name': '标普500',
                  'fund_list': [
                    {
                      'thscode': '513500.SH',
                      'fund_name': '标普500ETF',
                      'quota': '1000',
                      'year': '12.5',
                      'classify': ['qdi'],
                    },
                    {
                      'thscode': '000001.OF',
                      'fund_name': '无限额基金',
                      'quota': null,
                      'year': null,
                      'classify': null,
                    },
                  ],
                },
              ],
            },
          ]),
        ),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });
    final groups = await _client(adapter)
        .fetchQdiiQuotaList('biaopu', buy: true);
    expect(groups, hasLength(1));
    expect(groups.single.name, '标普500');
    final funds = groups.single.funds;
    expect(funds, hasLength(2));
    expect(funds.first.quota, '1000');
    expect(funds.first.yearReturnPct, 12.5);
    expect(funds.last.unlimited, isTrue);
    expect(funds.last.yearReturnPct, isNull);
  });
}
