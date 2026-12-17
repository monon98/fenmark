import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/models/financial_statement.dart';
import 'package:fenmark/features/stock_detail/application/stock_detail_provider.dart';
import 'package:fenmark/features/stock_detail/presentation/financial_statements_page.dart';
import 'package:fenmark/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/text_scale.dart';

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
    // 表头与每个数据行各有一个横向滚动区，共用一个 ScrollController 同步位置。
    expect(horizontal, findsWidgets);
    final scrollable = find.descendant(
      of: horizontal.first,
      matching: find.byType(Scrollable),
    );
    final labelBefore = tester.getTopLeft(find.text('营业总收入')).dx;
    final headerBefore = tester.getTopLeft(find.text('2025 年报')).dx;

    tester.state<ScrollableState>(scrollable).position.jumpTo(200);
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.text('营业总收入')).dx, labelBefore);
    expect(tester.getTopLeft(find.text('2025 年报')).dx, lessThan(headerBefore));
  });

  testWidgets('英文 320dp × 1.3 倍字号：报表标签换行且首列固定', (tester) async {
    const thscode = '600519.SH';
    useTextScale13(tester);
    addTearDown(() => L10n.use(const Locale('zh')));
    L10n.use(const Locale('en'));
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final income = _income();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          for (final kind in StatementKind.values)
            for (final period in StatementPeriod.values)
              financialStatementProvider((
                thscode: thscode,
                kind: kind,
                period: period,
              )).overrideWith((ref) async => income),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: AppTheme.light(),
          home: const FinancialStatementsPage(thscode: thscode),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Financial Statements'), findsOneWidget);
    expect(find.text('Total operating income'), findsOneWidget);
    expect(find.text('Basic EPS'), findsOneWidget);

    final horizontal = find.byWidgetPredicate(
      (widget) =>
          widget is SingleChildScrollView &&
          widget.scrollDirection == Axis.horizontal,
    );
    final scrollable = find.descendant(
      of: horizontal.first,
      matching: find.byType(Scrollable),
    );
    final labelBefore = tester
        .getTopLeft(find.text('Total operating income'))
        .dx;
    tester.state<ScrollableState>(scrollable).position.jumpTo(120);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Total operating income')).dx,
      labelBefore,
    );
    expect(tester.takeException(), isNull);
  });
}
