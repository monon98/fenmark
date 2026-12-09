import 'package:fin_pulse/core/models/fund_extra.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('净值序列按日期升序并过滤缺失日期', () {
    final series = FundNavSeries.fromJson(<String, Object?>{
      'item': [
        {'nav_date': 2000, 'unit_nav': '1.2'},
        {'nav_date': null, 'unit_nav': '1.3'},
        {'nav_date': 1000, 'adj_nav': '2.0'},
      ],
    });
    expect(series.points.map((p) => p.dateMs), [1000, 2000]);
    expect(series.points.last.unitNav, 1.2);
    expect(series.hasData, isTrue);
    expect(const FundNavSeries().hasData, isFalse);
  });

  test('分红按除息日倒序，计数与合计原样解析', () {
    final dividends = FundDividends.fromJson(<String, Object?>{
      'dividend_count': '3',
      'dividend_total': '12.5',
      'item': [
        {'per_ten_cash_before_tax': '0.5', 'ex_dividend_date_ms': 1000},
        {'per_ten_cash_before_tax': '0.8', 'ex_dividend_date_ms': 3000},
        {
          'per_ten_cash_before_tax': null,
          'ex_dividend_date_ms': null,
          'in_dividend_date_ms': null,
        },
      ],
    });
    expect(dividends.count, 3);
    expect(dividends.total, 12.5);
    expect(dividends.items.first.exDividendDateMs, 3000);
    expect(dividends.items.first.perTenBeforeTax, 0.8);
    expect(dividends.items.first.reinvestmentDateMs, isNull);
    expect(dividends.items, hasLength(2));
    expect(dividends.hasData, isTrue);
    expect(const FundDividends().hasData, isFalse);
    expect(
      FundDividends.fromJson(<String, Object?>{
        'dividend_count': 0,
        'item': [
          {'per_ten_cash_before_tax': null, 'ex_dividend_date_ms': null},
        ],
      }).hasData,
      isFalse,
    );
  });

  test('公司与持有人字段映射', () {
    final company = FundCompany.fromJson(<String, Object?>{
      'company_id': '00089990',
      'company_name': '华泰柏瑞',
      'company_type': '基金公司',
      'established_date_ms': 1000,
      'fund_count': 280,
      'scale': 5000.5,
    });
    expect(company.name, '华泰柏瑞');
    expect(company.fundCount, 280);
    expect(company.scale, 5000.5);

    final detail = FundHolderDetail.fromJson(<String, Object?>{
      'timestamp': 1700000000000,
      'item': [
        {
          'merge_scope': 'merged',
          'report_date_ms': 1000,
          'ins_position': '12.3',
          'holder_amount': '99',
          'avg_holder_share': '5.5',
          'psnl_rate': '87.7',
          'mgmt_staff_hold_rate': '0.02',
        },
      ],
    });
    expect(detail.items.single.mergeScope, 'merged');
    expect(detail.items.single.insPositionPct, 12.3);
    expect(detail.items.single.holderAmount, 99);
    expect(detail.items.single.avgHolderShare, 5.5);
    expect(detail.items.single.psnlRatePct, 87.7);
    expect(detail.items.single.staffHoldRatePct, 0.02);

    final top = FundTopHolder.fromJson(<String, Object?>{
      'rank': '1',
      'holder_name': '中央汇金',
      'holder_code': '000001',
      'publish_date_ms': 2000,
      'hold_rate_pct': '20.5',
    });
    expect(top.rank, 1);
    expect(top.name, '中央汇金');
    expect(top.holdRatePct, 20.5);
  });

  test('经理资料/经历/风格/业绩解析与排序', () {
    final profile = FundManagerProfile.fromJson(<String, Object?>{
      'manager_name': '张三',
      'company_name': '某基金',
      'resume': '从业 10 年',
      'annual_return_pct': '8.5',
      'maximum_return_pct': '30',
    });
    expect(profile.name, '张三');
    expect(profile.annualReturnPct, 8.5);

    final experience = FundManagerExperience.fromJson(<String, Object?>{
      'heavy_assets': [
        {
          'stock': [
            {'trade_name': '茅台', 'trade_code': '600519.SH', 'scale': '9.1'},
            {'trade_name': '宁德', 'trade_code': '300750.SZ', 'scale': '5'},
          ],
        },
      ],
    });
    expect(experience.holdings.first.name, '茅台');
    expect(experience.holdings.first.scalePct, 9.1);
    expect(experience.hasData, isTrue);

    final style = FundManagerStyle.fromJson(<String, Object?>{
      'representative_fund_name': '代表基金',
      'total_fund_scale': '100',
    });
    expect(style.representativeFundName, '代表基金');
    expect(style.totalFundScale, 100);

    final performance = FundManagerPerformance.fromJson(<String, Object?>{
      'item': [
        {'date_ms': 2000, 'manager_return_pct': '3', 'peer_return_pct': '1'},
        {'date_ms': 1000, 'manager_return_pct': '2', 'peer_return_pct': '1.5'},
      ],
    });
    expect(performance.points.first.dateMs, 1000);
    expect(performance.points.last.managerPct, 3);
    expect(performance.hasData, isTrue);
  });

  test('新发基金与财务指标', () {
    final offering = FundOffering.fromJson(<String, Object?>{
      'thscode': '018888.OF',
      'ticker': '018888',
      'subscription_start_ms': 1000,
      'subscription_end_ms': 2000,
    });
    expect(offering.thscode, '018888.OF');
    expect(offering.endMs, 2000);

    final financials = FundFinancials.fromJson(<String, Object?>{
      'item': [
        {'end_date_ms': 1000, 'current_profit': '1.1', 'share_nav': '1.5'},
        {'end_date_ms': 3000, 'current_profit': '2.2'},
        {'end_date_ms': null},
      ],
    });
    expect(financials.periods.map((p) => p.endDateMs), [3000, 1000]);
    expect(financials.periods.last.shareNav, 1.5);
    expect(financials.hasData, isTrue);

    final full = FundFinancials.fromJson(<String, Object?>{
      'item': [
        {
          'start_date_ms': 100,
          'end_date_ms': 200,
          'publish_date_ms': 300,
          'distribution_profit': '11',
          'distribution_share_profit': '0.42',
          'average_nav_profit_margin': '3.21',
          'average_share_current_profit': '0.12',
          'sum_share_nav': '5.1',
          'asset_nav': '166800000000',
          'sum_nav_rate': '12.5',
        },
      ],
    });
    final period = full.periods.single;
    expect(period.publishDateMs, 300);
    expect(period.distributionProfit, 11);
    expect(period.distributionShareProfit, 0.42);
    expect(period.averageNavProfitMargin, 3.21);
    expect(period.averageShareCurrentProfit, 0.12);
    expect(period.sumShareNav, 5.1);
    expect(period.assetNav, 166800000000);
    expect(period.sumNavRate, 12.5);
  });

  test('三表序列按报告期倒序并生成每期字段行', () {
    final series = FundStatementSeries.fromJson(
      <String, Object?>{
        'item': [
          {'end_date_ms': 1000, 'total_income': 100},
          {'end_date_ms': 2000, 'total_income': 200, 'net_profit': 50},
        ],
      },
      fields: const [('total_income', '收入'), ('net_profit', '净利润')],
    );
    expect(series.periods, hasLength(2));
    expect(series.periods.first.endDateMs, 2000);
    expect(series.periods.first.rows.first.label, '收入');
    expect(series.periods.first.rows.first.value, 200);
    expect(series.periods.first.rows.last.value, 50);
    expect(series.periods.last.endDateMs, 1000);
    expect(series.hasData, isTrue);

    final empty = FundStatementSeries.fromJson(
      const <String, Object?>{},
      fields: const [('x', 'X')],
    );
    expect(empty.periods, isEmpty);
    expect(empty.hasData, isFalse);
  });

  test('指标历史/持仓历史/报告期/韧性解析', () {
    final indicators = FundIndicatorHistory.fromJson(<String, Object?>{
      'item': [
        {'date_ms': 2000, 'rsi_pct': '70', 'donchian_channel': '0.5'},
        {'date_ms': 1000, 'rsi_pct': '30'},
        {'date_ms': null},
      ],
    });
    expect(indicators.points.first.dateMs, 1000);
    expect(indicators.points.last.rsi, 70);
    expect(indicators.hasData, isTrue);

    final holdingHistory = FundHoldingHistory.fromJson(<String, Object?>{
      'item': [
        {
          'thscode': '600519.SH',
          'name': '贵州茅台',
          'hold_ratio': '5.1',
          'market_value': '1000',
          'period_increase_pct': '12',
          'rank': '1',
        },
        {'thscode': 'B', 'name': '乙', 'hold_ratio': '9.9'},
        {'thscode': 'C', 'name': '丙', 'hold_ratio': '3.0'},
      ],
    });
    expect(holdingHistory.items.first.name, '贵州茅台');
    expect(holdingHistory.items.first.rank, 1);
    expect(holdingHistory.items.map((item) => item.code), [
      '600519.SH',
      'B',
      'C',
    ]);
    expect(holdingHistory.hasData, isTrue);

    final reportDate = FundReportDate.fromJson(<String, Object?>{
      'report_type': 'quarter',
      'report_type_name': '季报',
      'end_date_ms': 1000,
    });
    expect(reportDate.typeName, '季报');
    expect(reportDate.endDateMs, 1000);

    final resilience = FundResilience.fromJson(
      <String, Object?>{'time_type': 'tYear', 'max_down': '20', 'sharpe': '1'},
      peers: [
        {'time_type': 'tYear', 'sharpe': '0.8'},
        {'time_type': 'oYear', 'sharpe': '1.2'},
      ],
    );
    expect(resilience.label, '近3年');
    expect(resilience.sharpe, 1);
    expect(resilience.peerSharpe, 0.8);

    final peerMissing = FundResilience.fromJson(<String, Object?>{
      'time_type': 'other',
    }, peers: const []);
    expect(peerMissing.label, 'other');
    expect(peerMissing.peerSharpe, isNull);
  });
}
