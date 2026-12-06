import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/models/special_market.dart';
import 'package:fin_pulse/features/fund/application/backtest_providers.dart';
import 'package:fin_pulse/features/fund/presentation/fund_backtest_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('回测页：默认条件 + 运行后展示指标与交易', (tester) async {
    const result = FundBacktestResult(
      startDate: '2023-09-08',
      endDate: '2026-11-26',
      tradeCount: 2,
      metrics: FundBacktestMetrics(
        strategyReturn: 0.23,
        fundReturn: 0.18,
        excessReturn: 0.05,
        winRate: 0.61,
        maxDrawdown: -0.12,
      ),
      trades: [
        FundBacktestTrade(
          tradeDate: '2023-09-08',
          type: 'BUY',
          price: 1.2345,
          amount: 100,
        ),
      ],
      points: [
        FundBacktestPoint(date: '2023-09-08', value: 0),
        FundBacktestPoint(date: '2023-09-15', value: 0.05),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          backtestIndicatorsProvider.overrideWith(
            (ref, _) async => const [
              FundBacktestIndicator(code: 'rsi_pct', name: '净值波动'),
            ],
          ),
          backtestResultProvider.overrideWith((ref, query) async => result),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const FundBacktestPage(thscode: '000001.OF'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('净值波动'), findsOneWidget);
    expect(find.text('尚未运行回测'), findsOneWidget);

    await tester.tap(find.text('运行回测'));
    await tester.pumpAndSettle();

    expect(find.text('2023-09-08 ~ 2026-11-26 · 2 笔交易'), findsOneWidget);
    expect(find.text('+23.00%'), findsOneWidget);
    expect(find.text('买入'), findsOneWidget);
  });
}
