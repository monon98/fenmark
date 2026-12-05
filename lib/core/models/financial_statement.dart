import 'json_utils.dart';

/// 财报口径：年报 / 季报（接口 `period=annual|quarterly`）。
enum StatementPeriod {
  annual('annual', '年报'),
  quarterly('quarterly', '季报');

  const StatementPeriod(this.wire, this.label);

  final String wire;
  final String label;
}

/// 报表里的一行：一个指标在若干报告期上的取值。
class StatementLine {
  const StatementLine({
    required this.label,
    required this.values,
    this.percent = false,
  });

  final String label;

  /// 与 [FinancialStatement.periods] 一一对齐；缺失为 null。
  final List<double?> values;

  /// 是否按百分比展示（如毛利率 91.29%）。
  final bool percent;
}

/// 某张报表（利润表 / 资产负债表 / 现金流量表）的若干期数据。
class FinancialStatement {
  const FinancialStatement({
    required this.period,
    required this.periods,
    required this.lines,
  });

  /// 从接口 `data.item` 构造：每个 item 一期，字段名见 [fields]。
  factory FinancialStatement.fromJson({
    required Map<String, Object?> data,
    required StatementPeriod period,
    required List<StatementField> fields,
  }) {
    final items = asMapList(data['item']);
    final periods = <String>[];
    for (final item in items) {
      periods.add(
        statementPeriodLabel(
          asInt(item['fiscal_year']),
          asString(item['fiscal_period']),
        ),
      );
    }
    return FinancialStatement(
      period: period,
      periods: periods,
      lines: [
        for (final field in fields)
          StatementLine(
            label: field.label,
            percent: field.percent,
            values: [for (final item in items) asDouble(item[field.key])],
          ),
      ],
    );
  }

  final StatementPeriod period;

  /// 报告期标签，按接口返回顺序（最新在前）。
  final List<String> periods;
  final List<StatementLine> lines;

  bool get isEmpty => periods.isEmpty || lines.isEmpty;
}

/// 一个报表字段：展示名 + 接口字段名。
class StatementField {
  const StatementField(this.label, this.key, {this.percent = false});

  final String label;
  final String key;
  final bool percent;
}

/// 报告期展示：「2025 + Q3」→「2025 Q3」，「2025 + FY」→「2025 年报」。
String statementPeriodLabel(int? year, String? fiscalPeriod) {
  if (year == null) {
    return fiscalPeriod ?? '--';
  }
  final suffix = fiscalPeriod ?? '';
  if (suffix.isEmpty || suffix == 'FY') {
    return '$year 年报';
  }
  return '$year $suffix';
}

/// 利润表字段（金额单位为元）。
const List<StatementField> incomeStatementFields = [
  StatementField('营业总收入', 'operating_income'),
  StatementField('营业成本', 'operating_costs'),
  StatementField('营业费用', 'operating_expenses'),
  StatementField('销售费用', 'sales_fee'),
  StatementField('管理费用', 'manage_fee'),
  StatementField('研发费用', 'research_and_development_expenses'),
  StatementField('营业利润', 'operating_profit'),
  StatementField('利息费用', 'interest_expenses'),
  StatementField('利润总额', 'profit_total'),
  StatementField('所得税费用', 'income_tax_expense'),
  StatementField('净利润', 'net_profit'),
  StatementField('归母净利润', 'parent_holder_net_profit'),
  StatementField('基本每股收益', 'basic_eps'),
];

/// 资产负债表字段（金额单位为元）。
const List<StatementField> balanceSheetFields = [
  StatementField('资产总计', 'assets_total'),
  StatementField('流动资产合计', 'total_current_assets'),
  StatementField('非流动资产合计', 'non_current_nets_total'),
  StatementField('货币资金', 'cash'),
  StatementField('应收账款', 'accounts_receivable'),
  StatementField('负债合计', 'total_debt'),
  StatementField('股东权益合计', 'holder_equity_total'),
];

/// 现金流量表字段（金额单位为元）。
const List<StatementField> cashFlowStatementFields = [
  StatementField('经营活动现金流净额', 'act_cash_flow_net'),
  StatementField('投资活动现金流净额', 'invest_cash_flow_net'),
  StatementField('筹资活动现金流净额', 'financing_cash_flow_net'),
  StatementField('购建资产等支付', 'pay_fixed_assets_etc_cash'),
  StatementField('分配股利等支付', 'pay_dividends_profits_interest_cash'),
  StatementField('现金及等价物净增加', 'cash_equivalents_net_addition'),
];
