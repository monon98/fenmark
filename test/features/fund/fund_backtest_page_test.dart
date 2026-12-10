import 'dart:convert';

import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/models/special_market.dart';
import 'package:fin_pulse/features/fund/application/backtest_providers.dart';
import 'package:fin_pulse/features/fund/presentation/fund_backtest_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
        shares: 81,
      ),
      FundBacktestTrade(
        tradeDate: '2023-09-15',
        type: 'SELL',
        price: 1.3,
        amount: 105.3,
        shares: 81,
        profit: 5.3,
      ),
    ],
    points: [
      FundBacktestPoint(date: '2023-09-08', value: 0),
      FundBacktestPoint(date: '2023-09-15', value: 0.05),
    ],
  );

  Widget page({List<BacktestQuery>? queries}) {
    return ProviderScope(
      overrides: [
        backtestIndicatorsProvider.overrideWith(
          (ref, _) async => const [
            FundBacktestIndicator(
              code: 'rsi_pct',
              name: '净值波动',
              operations: '>,<',
              description: '净值波动波动值',
              type: 0,
              valueKind: 0,
            ),
            FundBacktestIndicator(
              code: 'donchianChannel',
              name: '趋势强弱',
              operations: '=',
              valueKind: 1,
              stateRules: [
                FundBacktestStateRule(name: '走强', min: 0, max: 10),
                FundBacktestStateRule(name: '创新高', min: 10, minInclusive: true),
              ],
            ),
          ],
        ),
        backtestResultProvider.overrideWith((ref, query) async {
          queries?.add(query);
          return result;
        }),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const FundBacktestPage(thscode: '000001.OF'),
      ),
    );
  }

  testWidgets('回测页：默认条件 + 运行后展示指标、交易收益与曲线', (tester) async {
    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();

    expect(find.text('买入条件'), findsOneWidget);
    expect(find.text('卖出条件'), findsOneWidget);
    // 买入与卖出各有一行，指标名出现两次。
    expect(find.text('净值波动'), findsNWidgets(2));
    expect(find.textContaining('说明：净值波动波动值'), findsNWidgets(2));

    await tester.ensureVisible(find.text('运行回测'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('运行回测'));
    await tester.pumpAndSettle();

    expect(find.text('2023-09-08 ~ 2026-11-26 · 2 笔交易'), findsOneWidget);
    expect(find.text('+23.00%'), findsOneWidget);
    expect(find.text('交易收益'), findsOneWidget);
    expect(find.text('--'), findsOneWidget);
    expect(find.text('收益曲线（相对起始日）'), findsOneWidget);
  });

  testWidgets('回测页：多条条件按数组提交，卖出可单独设置', (tester) async {
    final queries = <BacktestQuery>[];
    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(page(queries: queries));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('添加条件').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('添加条件').first);
    await tester.pumpAndSettle();
    expect(find.text('2 条条件将以 JSON 数组提交，需同时满足。'), findsOneWidget);

    await tester.tap(find.text('运行回测'));
    await tester.pumpAndSettle();

    expect(find.text('请填写有效的阈值、买入次数与单次金额'), findsNothing);
    final query = queries.single;
    final buy = jsonDecode(query.buyConditions);
    final sell = jsonDecode(query.sellConditions);
    expect(buy, isA<List<Object?>>());
    expect(buy, hasLength(2));
    expect(sell, isA<Map<String, Object?>>());
    expect((sell as Map)['operator'], '<');
  });

  testWidgets('回测页：状态型指标展示 state_rules 说明', (tester) async {
    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('指标说明'));
    await tester.pumpAndSettle();

    expect(find.text('可用指标说明'), findsOneWidget);
    expect(find.textContaining('走强：0 < 值 < 10'), findsOneWidget);
    expect(find.textContaining('创新高：值 ≥ 10'), findsOneWidget);
  });
}
