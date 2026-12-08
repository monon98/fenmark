import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/models/financial_statement.dart';
import 'package:fin_pulse/features/stock_detail/application/stock_detail_provider.dart';
import 'package:fin_pulse/features/stock_detail/presentation/financial_statements_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

FinancialStatement _income() => FinancialStatement.fromJson(
  period: StatementPeriod.annual,
  fields: incomeStatementFields,
  data: {
    'item': [
      for (var year = 2025; year >= 2018; year--)
        {
          'fiscal_year': year,
          'fiscal_period': 'FY',
          'operating_income': 168838102514.79,
          'basic_eps': 65.66,
        },
    ],
  },
);

void main() {
  testWidgets('财务报表页：三个报表 Tab、指标行与亿元格式', (tester) async {
    const thscode = '600519.SH';
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          for (final kind in StatementKind.values)
            for (final period in StatementPeriod.values)
              financialStatementProvider((
                thscode: thscode,
                kind: kind,
                period: period,
              )).overrideWith((ref) async => _income()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const FinancialStatementsPage(thscode: thscode),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('营业总收入'), findsOneWidget);
    expect(find.text('基本每股收益'), findsOneWidget);
    // 1688.38 亿；基本每股收益按元展示 65.66。
    expect(find.text('1688.38亿'), findsWidgets);
    expect(find.text('65.66'), findsWidgets);
    expect(find.text('年报'), findsOneWidget);
    expect(find.text('季报'), findsOneWidget);
    expect(find.text('数据来自最近 20 期财报'), findsOneWidget);
  });

  testWidgets('财务报表页：横向滚动时首列指标固定，表头随列滚动', (tester) async {
    const thscode = '600519.SH';
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          for (final kind in StatementKind.values)
            for (final period in StatementPeriod.values)
              financialStatementProvider((
                thscode: thscode,
                kind: kind,
                period: period,
              )).overrideWith((ref) async => _income()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const FinancialStatementsPage(thscode: thscode),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final horizontal = find.byWidgetPredicate(
      (widget) =>
          widget is SingleChildScrollView &&
          widget.scrollDirection == Axis.horizontal,
    );
    expect(horizontal, findsOneWidget);
    final scrollable = find.descendant(
      of: horizontal,
      matching: find.byType(Scrollable),
    );
    final labelBefore = tester.getTopLeft(find.text('营业总收入')).dx;
    final headerBefore = tester.getTopLeft(find.text('2025 年报')).dx;

    tester.state<ScrollableState>(scrollable).position.jumpTo(200);
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.text('营业总收入')).dx, labelBefore);
    expect(tester.getTopLeft(find.text('2025 年报')).dx, lessThan(headerBefore));
  });
}
