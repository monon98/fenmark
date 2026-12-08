import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fin_pulse/core/models/financial_statement.dart';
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
  test('利润表：透传 thscode/period=annual 并解析多期', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/financials/income-statements');
      expect(options.queryParameters['thscode'], '600519.SH');
      expect(options.queryParameters['period'], 'annual');
      // 页面展示近 20 期，客户端显式传上限。
      expect(options.queryParameters['limit'], 20);
      return ResponseBody.fromString(
        jsonEncode(
          _ok({
            'item': [
              {
                'fiscal_year': 2025,
                'fiscal_period': 'FY',
                'operating_income': 168838102514.79,
                'net_profit': 85310324833.67,
                'basic_eps': 65.66,
              },
              {
                'fiscal_year': 2024,
                'fiscal_period': 'FY',
                'operating_income': 170899152276.34,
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

    final statement = await _client(adapter).fetchIncomeStatement('600519.SH');
    expect(statement.period, StatementPeriod.annual);
    expect(statement.periods, ['2025 年报', '2024 年报']);
    final netProfit = statement.lines.firstWhere((line) => line.label == '净利润');
    expect(netProfit.values, [85310324833.67, null]);
  });

  test('现金流量表：季度口径参数正确', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/financials/cash-flow-statements');
      expect(options.queryParameters['period'], 'quarterly');
      return ResponseBody.fromString(
        jsonEncode(
          _ok({
            'item': [
              {
                'fiscal_year': 2025,
                'fiscal_period': 'Q3',
                'act_cash_flow_net': 61522204989.35,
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

    final statement = await _client(adapter)
        .fetchCashFlowStatement('600519.SH', period: StatementPeriod.quarterly);
    expect(statement.periods, ['2025 Q3']);
    final operating = statement.lines.firstWhere(
      (line) => line.label == '经营活动现金流净额',
    );
    expect(operating.values.single, 61522204989.35);
  });
}
