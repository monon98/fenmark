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

ResponseBody _json(Object body) => ResponseBody.fromString(
  jsonEncode(body),
  200,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

void main() {
  test('基金档案：空 item 返回 null；有数据解析名称/公司/规模', () async {
    var call = 0;
    final adapter = StubAdapter((options) async {
      call++;
      if (call == 1) {
        return _json(_ok({'item': []}));
      }
      expect(options.path, '/api/fund/profile/detail');
      expect(options.queryParameters['thscode'], '510300.SH');
      return _json(
        _ok({
          'item': [
            {
              'thscode': '510300.SH',
              'ticker': '510300',
              'fund_name': '沪深300ETF华泰柏瑞',
              'mgmt_name': '华泰柏瑞基金管理有限公司',
              'manager_name': '柳军',
              'fund_scale': 230537631039.82,
              'unit_nav': 4.1366,
            },
          ],
        }),
      );
    });
    final client = _client(adapter);
    expect(await client.fetchFundProfile('510300.SH'), isNull);
    final profile = await client.fetchFundProfile('510300.SH');
    expect(profile!.name, '沪深300ETF华泰柏瑞');
    expect(profile.management, '华泰柏瑞基金管理有限公司');
    expect(profile.managerName, '柳军');
    expect(profile.scale, closeTo(230537631039.82, 0.01));
  });

  test('基金持仓：解析仓位/集中度与十大持仓', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/fund/portfolio/holdings');
      return _json(
        _ok({
          'stock_ratio_pct': 97.02,
          'total_stock_ratio_pct': 97.5,
          'turnover_rate_pct': 12.3,
          'main_industry': '均衡',
          'concentration_ratio': 0.232,
          'item': [
            {
              'thscode': '300308.SZ',
              'ticker': '300308',
              'stock_name': '中际旭创',
              'asset_type': 'stock',
              'hold_ratio': 3.56,
              'position_capital': 1234.5,
              'position_count': 8,
              'security_market_value_rate_pct': 3.56,
              'investment_rank': '1',
              'end_date_ms': 1760457600000,
              'period_increase_rate_pct': -1.19,
            },
          ],
        }),
      );
    });
    final holdings = await _client(adapter).fetchFundHoldings('510300.SH');
    expect(holdings.stockRatioPct, closeTo(97.02, 0.001));
    expect(holdings.mainIndustry, '均衡');
    expect(holdings.items.single.name, '中际旭创');
    expect(holdings.items.single.ratio, closeTo(3.56, 0.001));
    expect(holdings.items.single.assetType, 'stock');
    expect(holdings.items.single.marketValue, closeTo(1234.5, 0.001));
    expect(holdings.items.single.positionCount, 8);
    expect(holdings.items.single.rank, 1);
    expect(holdings.totalStockRatioPct, closeTo(97.5, 0.001));
    expect(holdings.turnoverRatePct, closeTo(12.3, 0.001));
    expect(holdings.hasData, isTrue);
  });
}
