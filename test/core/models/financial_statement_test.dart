import 'package:fin_pulse/core/models/financial_statement.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('资产负债表：按期对齐、缺失字段为 null、报告期标签', () {
    final statement = FinancialStatement.fromJson(
      period: StatementPeriod.quarterly,
      fields: balanceSheetFields,
      data: {
        'item': [
          {
            'fiscal_year': 2025,
            'fiscal_period': 'Q3',
            'assets_total': 303834844021.44,
            'cash': 51690610946.5,
          },
          {'fiscal_year': 2024, 'fiscal_period': 'FY', 'assets_total': 100},
        ],
      },
    );

    expect(statement.periods, ['2025 Q3', '2024 年报']);
    expect(statement.lines, hasLength(balanceSheetFields.length));
    expect(statement.isEmpty, isFalse);

    final assets = statement.lines.firstWhere((line) => line.label == '资产总计');
    expect(assets.values, [303834844021.44, 100.0]);

    final cash = statement.lines.firstWhere((line) => line.label == '货币资金');
    expect(cash.values, [51690610946.5, null]);
  });

  test('空 item 视为空表；报告期标签兜底', () {
    final statement = FinancialStatement.fromJson(
      period: StatementPeriod.annual,
      fields: cashFlowStatementFields,
      data: {'item': <Object?>[]},
    );
    expect(statement.isEmpty, isTrue);
    expect(statement.periods, isEmpty);

    expect(statementPeriodLabel(2025, 'Q1'), '2025 Q1');
    expect(statementPeriodLabel(2025, 'FY'), '2025 年报');
    expect(statementPeriodLabel(2025, null), '2025 年报');
    expect(statementPeriodLabel(null, 'Q2'), 'Q2');
  });
}
