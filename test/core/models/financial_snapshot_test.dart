import 'package:fin_pulse/core/models/financial_snapshot.dart';
import 'package:fin_pulse/features/stock_detail/application/stock_detail_provider.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _fixture() => {
  'thscode': '600519.SH',
  'report': '2025-3',
  'abilities': [
    {
      'ability': 'growth',
      'indicators': [
        {
          'index_id': 'calculate_operating_income_yoy_growth_ratio',
          'value': '6.35686500',
        },
        {
          'index_id': 'calculate_parent_holder_net_profit_yoy_growth_ratio',
          'value': '6.24584500',
        },
      ],
    },
    {
      'ability': 'solvency',
      'indicators': [
        {'index_id': 'assets_debt_ratio', 'value': '12.8088'},
        {'index_id': 'current_ratio', 'value': null},
      ],
    },
  ],
};

void main() {
  test('解析指标分组、字符串数值与 null', () {
    final snapshot = FinancialSnapshot.fromJson(_fixture());
    expect(snapshot.thscode, '600519.SH');
    expect(snapshot.report, '2025-3');
    expect(snapshot.groups.length, 2);
    expect(snapshot.hasData, isTrue);
    expect(
      snapshot.value('calculate_operating_income_yoy_growth_ratio'),
      closeTo(6.356865, 1e-6),
    );
    expect(snapshot.value('assets_debt_ratio'), closeTo(12.8088, 1e-4));
    expect(snapshot.value('current_ratio'), isNull);
    expect(snapshot.value('not-exist'), isNull);
  });

  test('没有有效指标时 hasData 为 false', () {
    final snapshot = FinancialSnapshot.fromJson({
      'thscode': '600519.SH',
      'report': '2025-4',
      'abilities': [
        {
          'ability': 'growth',
          'indicators': [
            {'index_id': 'x', 'value': null},
          ],
        },
      ],
    });
    expect(snapshot.hasData, isFalse);
  });

  test('报告期标签：季度短名与未知格式兜底', () {
    String label(String report) =>
        FinancialSnapshot.fromJson({'report': report}).reportLabel;
    expect(label('2025-1'), '2025 一季报');
    expect(label('2025-2'), '2025 中报');
    expect(label('2025-3'), '2025 三季报');
    expect(label('2025-4'), '2025 年报');
    expect(label('2025'), '2025');
    expect(label('2025-9'), '2025-9');
  });

  test('候选报告期按披露日倒序，且不会给出未来期', () {
    expect(financialReportCandidates(DateTime(2026, 12, 4)), [
      '2026-3',
      '2026-2',
      '2026-1',
    ]);
    expect(financialReportCandidates(DateTime(2026, 1, 15)), [
      '2025-3',
      '2025-2',
      '2025-1',
    ]);
    // 4 月底年报与一季报同日披露，年报在后但都可用。
    expect(financialReportCandidates(DateTime(2026, 5, 1)), [
      '2026-1',
      '2025-4',
      '2025-3',
    ]);
  });
}
