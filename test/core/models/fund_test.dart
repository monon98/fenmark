import 'package:fin_pulse/core/models/fund.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('重仓持仓：前十大按 rank，其余按持仓占比降序', () {
    final holdings = FundHoldings.fromJson(<String, Object?>{
      'item': [
        {'thscode': 'B', 'rank': null, 'hold_ratio': '9.9'},
        {'thscode': 'A', 'investment_rank': '2', 'hold_ratio': '1.0'},
        {'thscode': 'C', 'investment_rank': '1', 'hold_ratio': '8.0'},
        {'thscode': 'D', 'hold_ratio': '3.0'},
      ],
    });
    expect(holdings.items.map((item) => item.thscode), ['C', 'A', 'B', 'D']);
  });

  test('重仓持仓：position_capital 映射为持仓市值', () {
    final item = FundHolding.fromJson(<String, Object?>{
      'thscode': '600519.SH',
      'position_capital': '1234.5',
    });
    expect(item.marketValue, 1234.5);
  });
}
