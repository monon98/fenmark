import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/models/fund.dart';
import 'package:fin_pulse/core/models/fund_extra.dart';
import 'package:fin_pulse/core/models/kline.dart';
import 'package:fin_pulse/core/models/quote.dart';
import 'package:fin_pulse/features/fund/application/fund_extra_providers.dart';
import 'package:fin_pulse/features/fund/application/fund_providers.dart';
import 'package:fin_pulse/features/fund/presentation/fund_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _thscode = '510300.SH';

Widget _app(ProviderContainer scope) => UncontrolledProviderScope(
  container: scope,
  child: MaterialApp(
    theme: AppTheme.light(),
    home: const FundDetailPage(thscode: _thscode),
  ),
);

void main() {
  testWidgets('基金详情：三个 Tab 分别展示收益/持仓/诊断', (tester) async {
    final container = ProviderContainer(
      overrides: [
        fundSnapshotProvider.overrideWith(
          (ref, code) async => const Quote(thscode: _thscode, lastPrice: 4.08),
        ),
        fundProfileProvider.overrideWith(
          (ref, code) async => const FundProfile(
            thscode: _thscode,
            name: '沪深300ETF',
            management: '华泰柏瑞',
            managerName: '柳军',
            scale: 2.36e11,
          ),
        ),
        fundHoldingsProvider.overrideWith(
          (ref, code) async => const FundHoldings(
            stockRatioPct: 97.02,
            mainIndustry: '均衡',
            items: [
              FundHolding(thscode: '300308.SZ', name: '中际旭创', ratio: 3.56),
            ],
          ),
        ),
        fundReturnsProvider.overrideWith(
          (ref, code) async => const FundReturns(
            periods: [
              FundPeriodMetric(
                label: '近1周',
                value: -1.41,
                peerAverage: -0.44,
                rank: 3741,
              ),
              FundPeriodMetric(label: '近1月', value: -2.32),
            ],
          ),
        ),
        fundDrawdownsProvider.overrideWith(
          (ref, code) async => const FundDrawdowns(
            periods: [FundPeriodMetric(label: '近1周', value: 2.64)],
          ),
        ),
        fundAssetAllocationProvider.overrideWith(
          (ref, code) async =>
              const FundAssetAllocation(stockPct: 98.13, depositPct: 1.72),
        ),
        fundIndustryAllocationProvider.overrideWith(
          (ref, code) async => const FundIndustryAllocation(
            reportPeriod: '2026Q3',
            items: [FundIndustryWeight(name: '通信', ratioPct: 5.69)],
          ),
        ),
        fundNavProvider.overrideWith(
          (ref, q) async => const FundNavSeries(
            points: [
              FundNavPoint(dateMs: 1764547200000, unitNav: 4.08),
              FundNavPoint(dateMs: 1764633600000, unitNav: 4.12),
            ],
          ),
        ),
        fundPriceHistoryProvider.overrideWith(
          (ref, code) async => const <Kline>[],
        ),
        fundDividendsProvider.overrideWith(
          (ref, code) async => const FundDividends(),
        ),
        fundNewsProvider.overrideWith(
          (ref, code) async => const <FundNewsItem>[],
        ),
        fundHolderSummaryProvider.overrideWith((ref, code) async => null),
        fundTopHoldersProvider.overrideWith(
          (ref, code) async => const <FundTopHolder>[],
        ),
        fundReportDatesProvider.overrideWith(
          (ref, q) async => const <FundReportDate>[],
        ),
        fundHoldingHistoryProvider.overrideWith(
          (ref, q) async => const FundHoldingHistory(),
        ),
        fundFinancialsProvider.overrideWith(
          (ref, code) async => const FundFinancials(),
        ),
        fundIncomeStatementProvider.overrideWith(
          (ref, code) async => const FundStatementSnapshot(),
        ),
        fundBalanceSheetProvider.overrideWith(
          (ref, code) async => const FundStatementSnapshot(),
        ),
        fundIndicatorHistoryProvider.overrideWith(
          (ref, code) async => const FundIndicatorHistory(),
        ),
        fundDiagnosticsProvider.overrideWith(
          (ref, code) async => const FundDiagnostics(
            years: [
              FundDiagnosticYear(
                year: '1',
                performance: 49,
                antiRisk: 90,
                integrate: 85,
              ),
            ],
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(_app(container));
    await tester.pumpAndSettle();

    // 概览：收益表 + 回撤表。
    expect(find.text('区间收益'), findsOneWidget);
    expect(find.text('最大回撤'), findsOneWidget);
    expect(find.text('近1周'), findsNWidgets(2)); // 收益表 + 回撤表各一行
    expect(find.text('-1.41%'), findsOneWidget);

    // 持仓 Tab。
    await tester.tap(find.text('持仓'));
    await tester.pumpAndSettle();
    expect(find.text('前十大持仓'), findsOneWidget);
    expect(find.text('中际旭创'), findsOneWidget);
    expect(find.text('资产配置'), findsOneWidget);
    expect(find.text('行业配置'), findsOneWidget);
    expect(find.text('通信'), findsOneWidget);

    // 评价 Tab。
    await tester.tap(find.text('评价'));
    await tester.pumpAndSettle();
    expect(find.text('基金诊断'), findsOneWidget);

    // 资料 Tab：档案 / 经理 / 公司。
    await tester.tap(find.text('资料'));
    await tester.pumpAndSettle();
    expect(find.text('基金档案'), findsOneWidget);
    expect(find.text('华泰柏瑞'), findsOneWidget);
  });
}
