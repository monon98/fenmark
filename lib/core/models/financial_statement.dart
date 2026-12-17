import '../../l10n/l10n.dart';
import 'json_utils.dart';

/// 财报口径：年报 / 季报（接口 `period=annual|quarterly`）。
enum StatementPeriod {
  annual('annual'),
  quarterly('quarterly');

  const StatementPeriod(this.wire);

  final String wire;

  String get label => switch (this) {
    StatementPeriod.annual => L10n.current.coreReportAnnual,
    StatementPeriod.quarterly => L10n.current.coreReportQuarterly,
  };
}

/// 报表里的一行：一个指标在若干报告期上的取值。
class StatementLine {
  const StatementLine({
    required this.fieldKey,
    required this.values,
    this.percent = false,
  });

  /// 接口字段名；稳定的逻辑标识，不随语言变化。
  final String fieldKey;

  /// 展示用指标名，随当前语言变化。
  String get label => statementFieldLabel(fieldKey);

  /// 基本每股收益按「元/股」展示，不做亿/万缩写。
  bool get isBasicEps => fieldKey == 'basic_eps';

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
            fieldKey: field.key,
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
  const StatementField(this.key, {this.percent = false});

  final String key;
  final bool percent;

  String get label => statementFieldLabel(key);
}

/// 利润表 / 资产负债表 / 现金流量表字段名的展示文案。
String statementFieldLabel(String fieldKey) => switch (fieldKey) {
  'operating_income' => L10n.current.coreStatementOperatingIncome,
  'operating_costs' => L10n.current.coreStatementOperatingCosts,
  'operating_expenses' => L10n.current.coreStatementOperatingExpenses,
  'sales_fee' => L10n.current.coreStatementSellingExpenses,
  'manage_fee' => L10n.current.coreStatementAdminExpenses,
  'research_and_development_expenses' => L10n.current.coreStatementRndExpenses,
  'operating_profit' => L10n.current.coreStatementOperatingProfit,
  'interest_expenses' => L10n.current.coreStatementInterestExpense,
  'profit_total' => L10n.current.coreStatementProfitTotal,
  'income_tax_expense' => L10n.current.coreStatementIncomeTaxExpense,
  'net_profit' => L10n.current.coreStatementNetProfit,
  'parent_holder_net_profit' => L10n.current.coreStatementParentNetProfit,
  'basic_eps' => L10n.current.coreStatementBasicEps,
  'assets_total' => L10n.current.coreStatementTotalAssets,
  'total_current_assets' => L10n.current.coreStatementTotalCurrentAssets,
  'non_current_nets_total' => L10n.current.coreStatementTotalNonCurrentAssets,
  'cash' => L10n.current.coreStatementCash,
  'accounts_receivable' => L10n.current.coreStatementAccountsReceivable,
  'total_debt' => L10n.current.coreStatementTotalDebt,
  'holder_equity_total' => L10n.current.coreStatementTotalEquity,
  'act_cash_flow_net' => L10n.current.coreStatementOperatingCashFlow,
  'invest_cash_flow_net' => L10n.current.coreStatementInvestingCashFlow,
  'financing_cash_flow_net' => L10n.current.coreStatementFinancingCashFlow,
  'pay_fixed_assets_etc_cash' => L10n.current.coreStatementPayFixedAssets,
  'pay_dividends_profits_interest_cash' =>
    L10n.current.coreStatementPayDividends,
  'cash_equivalents_net_addition' => L10n.current.coreStatementCashNetIncrease,
  _ => fieldKey,
};

/// 报告期展示：「2025 + Q3」→「2025 Q3」，「2025 + FY」→「2025 年报」。
String statementPeriodLabel(int? year, String? fiscalPeriod) {
  if (year == null) {
    return fiscalPeriod ?? '--';
  }
  final suffix = fiscalPeriod ?? '';
  if (suffix.isEmpty || suffix == 'FY') {
    return '$year ${L10n.current.coreReportAnnual}';
  }
  return '$year $suffix';
}

/// 利润表字段（金额单位为元）。
const List<StatementField> incomeStatementFields = [
  StatementField('operating_income'),
  StatementField('operating_costs'),
  StatementField('operating_expenses'),
  StatementField('sales_fee'),
  StatementField('manage_fee'),
  StatementField('research_and_development_expenses'),
  StatementField('operating_profit'),
  StatementField('interest_expenses'),
  StatementField('profit_total'),
  StatementField('income_tax_expense'),
  StatementField('net_profit'),
  StatementField('parent_holder_net_profit'),
  StatementField('basic_eps'),
];

/// 资产负债表字段（金额单位为元）。
const List<StatementField> balanceSheetFields = [
  StatementField('assets_total'),
  StatementField('total_current_assets'),
  StatementField('non_current_nets_total'),
  StatementField('cash'),
  StatementField('accounts_receivable'),
  StatementField('total_debt'),
  StatementField('holder_equity_total'),
];

/// 现金流量表字段（金额单位为元）。
const List<StatementField> cashFlowStatementFields = [
  StatementField('act_cash_flow_net'),
  StatementField('invest_cash_flow_net'),
  StatementField('financing_cash_flow_net'),
  StatementField('pay_fixed_assets_etc_cash'),
  StatementField('pay_dividends_profits_interest_cash'),
  StatementField('cash_equivalents_net_addition'),
];
