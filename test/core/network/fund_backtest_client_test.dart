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
  test('基金回测：条件以 JSON 透传，结果解析指标/曲线/交易', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/fund/backtest/result');
      expect(options.queryParameters['thscode'], '000001.OF');
      expect(options.queryParameters['buy_frequency_type'], 'WEEKLY');
      expect(options.queryParameters['max_buy_times'], 5);
      expect(options.queryParameters['per_buy_amount'], 100);
      final buy = jsonDecode(
        options.queryParameters['buy_conditions'] as String,
      ) as Map<String, Object?>;
      expect(buy['indicator_code'], 'rsi_pct');
      expect(buy['operator'], '>');
      expect(buy['value'], 0.5);
      return _json(
        _ok({
          'thscode': '000001.OF',
          'start_date': '2023-09-08',
          'end_date': '2026-11-26',
          'metrics': {
            'strategy_return': 1.23,
            'fund_return': 0.8,
            'excess_return': 0.43,
            'win_rate': 0.61,
            'max_drawdown': -0.12,
          },
          'trade_count': 727,
          'trades': [
            {
              'trade_date': '2023-09-08',
              'type': 'BUY',
              'price': 1.2345,
              'amount': 100.0,
              'shares': 81.0,
              'profit': null,
            },
            {
              'trade_date': '2023-09-15',
              'type': 'SELL',
              'price': 1.3,
              'amount': 105.3,
              'profit': 5.3,
            },
          ],
          'curve_points': [
            {'2023-09-08': 0.0},
            {'2023-09-15': 0.05},
          ],
        }),
      );
    });

    final result = await _client(adapter).fetchFundBacktest(
      thscode: '000001.OF',
      buyConditions: const {
        'indicator_code': 'rsi_pct',
        'operator': '>',
        'value': 0.5,
      },
      sellConditions: const {
        'indicator_code': 'rsi_pct',
        'operator': '<',
        'value': 0.5,
      },
    );
    expect(result.startDate, '2023-09-08');
    expect(result.metrics.strategyReturn, 1.23);
    expect(result.metrics.maxDrawdown, -0.12);
    expect(result.tradeCount, 727);
    expect(result.points, hasLength(2));
    expect(result.points.last.value, 0.05);
    expect(result.trades.first.type, 'BUY');
    expect(result.trades[1].profit, 5.3);
  });

  test('基金回测：条件为数组时按数组透传', () async {
    final adapter = StubAdapter((options) async {
      final buy = jsonDecode(
        options.queryParameters['buy_conditions'] as String,
      );
      expect(buy, isA<List<Object?>>());
      expect(buy, hasLength(2));
      final sell = jsonDecode(
        options.queryParameters['sell_conditions'] as String,
      );
      expect(sell, isA<Map<String, Object?>>());
      expect(sell['operator'], '<');
      return _json(
        _ok({
          'start_date': '2023-09-08',
          'end_date': '2026-09-08',
          'metrics': <String, Object?>{},
          'trade_count': 0,
          'trades': <Object?>[],
          'curve_points': <Object?>[],
        }),
      );
    });
    final result = await _client(adapter).fetchFundBacktest(
      thscode: '000001.OF',
      buyConditions: const [
        {'indicator_code': 'rsi_pct', 'operator': '>', 'value': 0.5},
        {'indicator_code': 'donchianChannel', 'operator': '=', 'value': 5},
      ],
      sellConditions: const {
        'indicator_code': 'rsi_pct',
        'operator': '<',
        'value': 0.3,
      },
    );
    expect(result.tradeCount, 0);
  });

  test('回测指标：data 为数组', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/fund/backtest/indicators');
      return _json(
        _ok([
          {
            'indicator_code': 'rsi_pct',
            'indicator_name': '净值波动',
            'support_operation': '>,<',
            'type': 0,
            'value_kind': 0,
            'description': '净值波动波动值',
          },
          {
            'indicator_code': 'donchianChannel',
            'indicator_name': '趋势强弱',
            'support_operation': '=',
            'value_kind': 1,
            'state_rules': [
              {'name': '走强', 'min': 0, 'max': 10},
            ],
          },
        ]),
      );
    });
    final items = await _client(adapter).fetchFundBacktestIndicators();
    expect(items, hasLength(2));
    expect(items.first.code, 'rsi_pct');
    expect(items.first.name, '净值波动');
    expect(items.first.operations, '>,<');
    expect(items.first.description, '净值波动波动值');
    expect(items.first.valueKind, 0);
    final state = items[1];
    expect(state.isStateKind, isTrue);
    expect(state.stateRules.single.rangeLabel, '走强：0 < 值 < 10');
  });
}
