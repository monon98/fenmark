import 'dart:io';
import 'dart:typed_data';

import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/models/fund.dart';
import 'package:fenmark/core/models/kline.dart';
import 'package:fenmark/core/models/fund_extra.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/features/fund/application/fund_extra_providers.dart';
import 'package:fenmark/features/fund/application/fund_providers.dart';
import 'package:fenmark/features/fund/presentation/fund_detail_page.dart';
import 'package:fenmark/features/fund/presentation/fund_extra_sections.dart';
import 'package:fenmark/l10n/l10n.dart';
import 'package:fenmark/shared/share/capture_share.dart';
import 'package:fenmark/shared/widgets/long_screenshot_surface.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import '../../support/text_scale.dart';

import 'package:go_router/go_router.dart';

const _thscode = '510300.SH';

class _StaticSnapshotController extends FundSnapshotController {
  _StaticSnapshotController(this.value);

  final Quote? value;

  @override
  Future<Quote?> build(String thscode) async => value;
}

Widget _app(ProviderContainer scope, {Locale locale = const Locale('zh')}) =>
    UncontrolledProviderScope(
      container: scope,
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.light(),
        home: const FundDetailPage(thscode: _thscode),
      ),
    );

List<Override> _overrides({bool snapshotNull = false, DateTime? navDate}) => [
  if (snapshotNull)
    fundSnapshotProvider.overrideWith(() => _StaticSnapshotController(null))
  else
    fundSnapshotProvider.overrideWith(
      () => _StaticSnapshotController(
        const Quote(thscode: _thscode, lastPrice: 4.08),
      ),
    ),
  fundPriceHistoryProvider.overrideWith(
    (ref, code) async => const <Kline>[
      Kline(thscode: _thscode, dateMs: 1735689600000, closePrice: 3.90),
      Kline(thscode: _thscode, dateMs: 1735776000000, closePrice: 4.08),
    ],
  ),
  fundProfileProvider.overrideWith(
    (ref, code) async => const FundProfile(
      thscode: _thscode,
      name: '沪深300ETF',
      management: '华泰柏瑞',
      managerName: '柳军',
      unitNav: 4.08,
      scale: 2.36e11,
      managers: [
        FundManagerEntry(
          managerId: 'H002417139',
          name: '柳军',
          tenureReturnPct: 12.3,
          tenureDays: 860,
          startDateMs: 1704067200000,
        ),
        FundManagerEntry(
          managerId: 'H009999999',
          name: '陈晨',
          tenureReturnPct: -3.5,
          tenureDays: 365,
          startDateMs: 1735689600000,
        ),
      ],
      tradeRules: [FundTradeRule(title: '申购起始日', displayTime: '2012-05-04')],
      rateInfos: [
        FundRateInfo(
          rateType: 'management',
          chargeMode: 'ongoing',
          standardRate: '0.50%',
          discountedRate: '0.50%',
        ),
        FundRateInfo(
          rateType: 'purchase',
          chargeMode: 'front',
          condition: '≤100 万',
          standardRate: '1.50%',
          discountedRate: '0.15%',
        ),
      ],
    ),
  ),
  fundManagerProfileProvider.overrideWith(
    (ref, id) async => const FundManagerProfile(
      name: '柳军',
      companyName: '华泰柏瑞',
      sex: 'm',
      degree: '硕士',
      annualReturnPct: 0.12,
      maxReturnPct: 0.30,
      resume: '管理华泰柏瑞沪深300ETF。',
    ),
  ),
  fundHoldingsProvider.overrideWith(
    (ref, code) async => const FundHoldings(
      stockRatioPct: 97.02,
      mainIndustry: '均衡',
      items: [
        FundHolding(
          thscode: '300308.SZ',
          name: '中际旭创',
          assetType: 'stock',
          ratio: 3.56,
          changePct: 12.5,
          marketValue: 1200000000,
          positionCount: 1200000,
          securityMarketValueRatePct: 3.5,
          rank: 1,
          endDateMs: 1760457600000,
        ),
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
    (ref, code) async => const FundAssetAllocation(
      rows: [
        FundAssetAllocationRow(
          reportDateMs: 1760457600000,
          stockPct: 98.13,
          depositPct: 1.72,
        ),
      ],
    ),
  ),
  fundIndustryAllocationProvider.overrideWith(
    (ref, code) async => const FundIndustryAllocation(
      periods: [
        FundIndustryPeriod(
          reportPeriod: '2026Q3',
          items: [FundIndustryWeight(name: '通信', ratioPct: 5.69)],
        ),
      ],
    ),
  ),
  fundNavProvider.overrideWith(
    (ref, q) async => FundNavSeries(
      points: [
        const FundNavPoint(dateMs: 1764547200000, unitNav: 4.08),
        FundNavPoint(
          dateMs: navDate == null
              ? 1764633600000
              : DateTime.utc(
                  navDate.year,
                  navDate.month,
                  navDate.day,
                ).subtract(const Duration(hours: 8)).millisecondsSinceEpoch,
          unitNav: 4.12,
        ),
      ],
    ),
  ),
  fundNewsProvider.overrideWith(_EmptyFundNewsController.new),
  fundHolderDetailProvider.overrideWith(
    (ref, code) async => const FundHolderDetail(
      items: [
        FundHolderEntry(
          mergeScope: 'merged',
          reportDateMs: 1790726400000,
          insPositionPct: 12.34,
          psnlRatePct: 87.66,
          holderAmount: 123456,
          avgHolderShare: 4567.8,
          staffHoldRatePct: 0.02,
        ),
      ],
    ),
  ),
  fundTopHoldersProvider.overrideWith(
    (ref, code) async => const <FundTopHolder>[
      FundTopHolder(
        rank: 1,
        name: '中央汇金资产管理有限责任公司',
        type: 'institution',
        holdRatePct: 23.45,
        reportDateMs: 1790726400000,
      ),
      FundTopHolder(
        rank: 1,
        name: '中国证券金融股份有限公司',
        type: 'institution',
        holdRatePct: 21.0,
        reportDateMs: 1782777600000,
      ),
    ],
  ),
  fundReportDatesProvider.overrideWith(
    (ref, q) async => const <FundReportDate>[],
  ),
  fundHoldingHistoryProvider.overrideWith(
    (ref, q) async => const FundHoldingHistory(),
  ),
  fundFinancialsProvider.overrideWith(
    (ref, code) async => const FundFinancials(
      periods: [
        FundFinancialPeriod(
          startDateMs: 1751328000000,
          endDateMs: 1760457600000,
          publishDateMs: 1760054400000,
          currentIncome: 1680000000,
          currentProfit: 1360000000,
          distributionProfit: 1250000000,
          distributionShareProfit: 0.42,
          averageNavProfitMargin: 3.21,
          averageShareCurrentProfit: 0.12,
          shareNav: 4.753,
          sumShareNav: 5.01,
          assetNav: 166800000000,
          navRate: 3.21,
          sumNavRate: 12.5,
        ),
      ],
    ),
  ),
  fundIncomeStatementProvider.overrideWith(
    (ref, code) async => const FundStatementSeries(
      periods: [
        FundStatementPeriod(
          startDateMs: 1751328000000,
          endDateMs: 1760457600000,
          publishDateMs: 1760054400000,
          rows: [
            FundStatementRow(label: '收入合计', value: 1680000000),
            FundStatementRow(label: '净利润', value: 1360000000),
          ],
        ),
        FundStatementPeriod(
          startDateMs: 1722441600000,
          endDateMs: 1735689600000,
          publishDateMs: 1735603200000,
          rows: [
            FundStatementRow(label: '收入合计', value: 1500000000),
            FundStatementRow(label: '净利润', value: 1200000000),
          ],
        ),
      ],
    ),
  ),
  fundBalanceSheetProvider.overrideWith(
    (ref, code) async => const FundStatementSeries(
      periods: [
        FundStatementPeriod(
          startDateMs: 1751328000000,
          endDateMs: 1760457600000,
          publishDateMs: 1760054400000,
          rows: [
            FundStatementRow(label: '资产总计', value: 168000000000),
            FundStatementRow(label: '负债合计', value: 1200000000),
          ],
        ),
      ],
    ),
  ),
  fundDividendsProvider.overrideWith(
    (ref, code) async => const FundDividends(
      count: 2,
      total: 12.5,
      items: [
        FundDividend(
          perTenBeforeTax: 0.8,
          perTenAfterTax: 0.8,
          progress: '实施',
          publishDateMs: 1764547200000,
          registrationDateMs: 1765152000000,
          exDividendDateMs: 1765238400000,
          paymentDateMs: 1765324800000,
          reinvestmentDateMs: 1765324800000,
          profitBaseDateMs: 1764460800000,
          inDividendDateMs: 1765324800000,
        ),
      ],
    ),
  ),
  fundIndicatorHistoryProvider.overrideWith(
    (ref, query) async => const FundIndicatorHistory(
      points: [
        FundIndicatorPoint(
          dateMs: 1765296000000,
          rsi: 72.88,
          donchian: 1.472,
          pePercentile: 85.21,
        ),
        FundIndicatorPoint(
          dateMs: 1765382400000,
          rsi: 55.1,
          donchian: -2.3,
          pePercentile: 88,
        ),
      ],
    ),
  ),
  fundDiagnosticsProvider.overrideWith(
    (ref, code) async => const FundDiagnostics(
      years: [
        FundDiagnosticYear(
          year: '1',
          performance: 49,
          antiRisk: 90,
          fundamentals: 68,
          company: 85,
          manager: 92,
          integrate: 85,
        ),
      ],
      peerYears: [
        FundDiagnosticYear(
          year: '1',
          performance: 50,
          antiRisk: 50,
          fundamentals: 45,
          company: 66,
          manager: 85,
        ),
      ],
      probabilities: [
        FundDiagnosticOutlook(timeType: 'oYear', profits: 0.6086),
      ],
      ranges: [FundDiagnosticOutlook(timeType: 'oYear', profits: 0.0596)],
      resiliences: [
        FundResilience(
          timeType: 'oYear',
          maxDown: 21.934824,
          peerMaxDown: 22.954566,
          sharpe: 0.38902,
          peerSharpe: 0.2339,
        ),
      ],
    ),
  ),
];

Future<void> _pumpDetail(
  WidgetTester tester, {
  double width = 800,
  double height = 5200,
  Locale locale = const Locale('zh'),
}) async {
  L10n.use(locale);
  if (locale.languageCode == 'en') {
    addTearDown(() => L10n.use(const Locale('zh')));
  }
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(overrides: _overrides());
  addTearDown(container.dispose);
  await tester.pumpWidget(_app(container, locale: locale));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('基金详情概览：收益表与净值走势', (tester) async {
    await _pumpDetail(tester);
    expect(find.text('区间收益'), findsOneWidget);
    expect(find.text('最大回撤'), findsOneWidget);
    expect(find.text('近1周'), findsNWidgets(2)); // 收益表一行 + 净值区间胶囊
    expect(find.text('同类总数'), findsOneWidget);
    expect(find.text('净值走势'), findsOneWidget);
    expect(find.text('复权净值'), findsOneWidget);
    expect(find.text('场内价格'), findsNothing);
    expect(find.text('-1.41%'), findsOneWidget);
    expect(find.text('历史日线行情'), findsOneWidget);
    expect(find.textContaining('+4.62%'), findsWidgets);
  });

  testWidgets('基金详情持仓：持仓行弹层与资产配置', (tester) async {
    await _pumpDetail(tester);
    await tester.tap(find.text('持仓'));
    await tester.pumpAndSettle();
    expect(find.text('重仓持仓'), findsOneWidget);
    expect(find.text('股票（1）'), findsOneWidget);
    expect(find.text('主要持仓行业 均衡'), findsOneWidget);
    expect(find.text('债券资产 0.00%'), findsNothing);
    expect(find.text('中际旭创'), findsOneWidget);

    // 点击持仓行（名称现在跳个股详情，改点行内占比）：底部弹层展示全部字段。
    await tester.tap(find.text('3.56%'));
    await tester.pumpAndSettle();
    expect(find.text('资产名称'), findsOneWidget);
    expect(find.text('代码'), findsOneWidget);
    expect(find.text('占净值比'), findsOneWidget);
    expect(find.text('报告期增减'), findsOneWidget);
    expect(find.text('+12.50%'), findsOneWidget);
    Navigator.of(tester.element(find.text('资产名称'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('资产配置'), findsOneWidget);
    expect(find.text('行业配置'), findsOneWidget);
    expect(find.text('通信'), findsOneWidget);
  });

  testWidgets('基金详情评价：诊断五组与指标折线', (tester) async {
    await _pumpDetail(tester);
    await tester.tap(find.text('评价'));
    await tester.pumpAndSettle();
    expect(find.text('基金诊断'), findsOneWidget);
    expect(find.text('基金诊断维度数据'), findsOneWidget);
    expect(find.text('同类基金诊断维度数据'), findsOneWidget);
    expect(find.text('上涨概率'), findsOneWidget);
    expect(find.text('60.86%'), findsOneWidget);
    expect(find.text('盈利区间'), findsOneWidget);
    expect(find.text('5.96%'), findsOneWidget);
    expect(find.text('韧性指标'), findsOneWidget);
    expect(find.text('21.93%'), findsOneWidget);
    expect(find.text('同类回撤'), findsOneWidget);
    expect(find.text('22.95%'), findsOneWidget);
    expect(find.text('暂无数据'), findsNothing);
    expect(find.text('历史业绩指标'), findsOneWidget);

    // 指标折线：点按任意位置展示 tooltip（默认近 3 月）。
    final chart = find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint &&
          widget.painter.runtimeType.toString() == '_IndicatorChartPainter',
    );
    expect(chart, findsOneWidget);
    await tester.ensureVisible(chart);
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(chart));
    await tester.pumpAndSettle();
    expect(find.textContaining('趋势强弱（唐奇安） -2.30'), findsOneWidget);
    expect(find.text('净值波动（RSI）'), findsWidgets);
    expect(find.text('55.10'), findsOneWidget);
    expect(find.text('趋势强弱（唐奇安通道）'), findsWidgets);
    expect(find.text('-2.30'), findsOneWidget);
    expect(find.text('估值百分位（跟踪指数 PE TTM 五年分位）'), findsWidgets);
    expect(find.text('88.00%'), findsOneWidget);
  });

  testWidgets('基金详情评价：指标走势图暴露可读语义摘要', (tester) async {
    final handle = tester.ensureSemantics();
    await _pumpDetail(tester);
    await tester.tap(find.text('评价'));
    await tester.pumpAndSettle();
    final chart = find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint &&
          widget.painter.runtimeType.toString() == '_IndicatorChartPainter',
    );
    await tester.ensureVisible(chart);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp(r'基金指标走势，共 \d+ 个交易日')), findsOneWidget);
    handle.dispose();
  });

  testWidgets('基金详情财务：多期报表切换与分红弹层', (tester) async {
    await _pumpDetail(tester);
    await tester.tap(find.text('财务'));
    await tester.pumpAndSettle();
    expect(find.text('财务指标'), findsOneWidget);
    expect(find.text('本期收入'), findsOneWidget);
    expect(find.text('累计净值增长率'), findsOneWidget);
    expect(find.text('利润表'), findsOneWidget);
    expect(find.text('收入合计'), findsWidgets);
    expect(find.text('16.80亿'), findsWidgets);
    expect(find.text('2025-07-01 ~ 2025-10-15'), findsNWidgets(3));
    expect(find.text('2025-01-01'), findsOneWidget);
    // 利润表切到上一报告期，数值随期数变化。
    await tester.tap(find.text('2025-01-01'));
    await tester.pumpAndSettle();
    expect(find.text('15.00亿'), findsWidgets);
    expect(find.text('资产负债表'), findsOneWidget);
    expect(find.text('资产总计'), findsWidgets);
    expect(find.text('分红记录'), findsOneWidget);
    expect(find.text('每 10 份 税前 0.80 元 · 税后 0.80 元'), findsOneWidget);
    expect(find.textContaining('累计分红 12.50 元/份'), findsOneWidget);
    // 分红行点击弹层展示全部字段。
    await tester.tap(find.text('每 10 份 税前 0.80 元 · 税后 0.80 元'));
    await tester.pumpAndSettle();
    expect(find.text('权益登记日'), findsOneWidget);
    expect(find.text('派息日'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
  });

  testWidgets('基金详情资料：基本资料顺序与费率', (tester) async {
    await _pumpDetail(tester);
    await tester.tap(find.text('资料'));
    await tester.pumpAndSettle();
    expect(find.text('基金基本资料'), findsOneWidget);
    expect(find.text('华泰柏瑞'), findsOneWidget);
    expect(find.text('基金经理'), findsOneWidget);
    expect(find.text('柳军'), findsOneWidget);
    expect(find.text('等 2 人'), findsOneWidget);
    expect(find.text('任职回报'), findsOneWidget);
    expect(find.text('+12.30%'), findsOneWidget);
    expect(find.text('任职天数'), findsOneWidget);
    expect(find.text('860 天'), findsOneWidget);
    expect(find.text('任职起止'), findsOneWidget);
    expect(find.textContaining('2024-01-01 ~ 至今'), findsOneWidget);
    expect(find.text('查看更多经理'), findsOneWidget);
    // 基本资料顺序：规模 → 成立日期 → 单位净值 → 基金经理。
    final sizeY = tester.getTopLeft(find.text('基金规模')).dy;
    final estabY = tester.getTopLeft(find.text('成立日期')).dy;
    final navY = tester.getTopLeft(find.text('单位净值')).dy;
    final managerY = tester.getTopLeft(find.text('基金经理')).dy;
    expect(sizeY < estabY, isTrue);
    expect(estabY < navY, isTrue);
    expect(navY < managerY, isTrue);
    expect(find.text('交易规则'), findsOneWidget);
    expect(find.text('费率'), findsOneWidget);
    expect(find.text('管理费'), findsOneWidget);
    expect(find.text('0.50%/年'), findsOneWidget);
    expect(find.text('申购费 · 买入时收取'), findsOneWidget);
    expect(find.text('1.50% → 0.15%'), findsOneWidget);
  });

  testWidgets('场外基金：头部数据时间取最新净值日期', (tester) async {
    final container = ProviderContainer(
      overrides: _overrides(snapshotNull: true),
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const FundDetailPage(thscode: _thscode),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('4.08'), findsOneWidget);
    expect(find.textContaining('净值日期 2025-12-02 · 场外基金无实时行情'), findsOneWidget);
    expect(find.text('历史日线行情'), findsNothing);
  });

  testWidgets('场外基金：净值超过 3 个月显示过时提示', (tester) async {
    final container = ProviderContainer(
      overrides: _overrides(
        snapshotNull: true,
        navDate: DateTime.now().subtract(const Duration(days: 100)),
      ),
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(_app(container));
    await tester.pumpAndSettle();
    expect(find.textContaining('最新净值已超过 3 个月'), findsOneWidget);
  });

  testWidgets('场外基金：净值未超 3 个月不显示过时提示', (tester) async {
    final container = ProviderContainer(
      overrides: _overrides(
        snapshotNull: true,
        navDate: DateTime.now().subtract(const Duration(days: 10)),
      ),
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(_app(container));
    await tester.pumpAndSettle();
    expect(find.textContaining('最新净值已超过 3 个月'), findsNothing);
  });

  testWidgets('基金档案：点经理名称进入经理详情', (tester) async {
    final container = ProviderContainer(overrides: _overrides());
    addTearDown(container.dispose);
    final router = GoRouter(
      initialLocation: '/fund/$_thscode',
      routes: [
        GoRoute(
          path: '/fund/:thscode',
          builder: (context, state) => const FundDetailPage(thscode: _thscode),
        ),
        GoRoute(
          path: '/fund/managers/:id',
          builder: (context, state) =>
              Scaffold(body: Text('经理页 ${state.pathParameters['id']}')),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('资料'));
    await tester.pumpAndSettle();
    // 引用列表里的姓名与「基金经理」行一致：点按进入经理详情页。
    await tester.tap(find.text('柳军'));
    await tester.pumpAndSettle();
    expect(find.text('经理页 H002417139'), findsOneWidget);
  });

  testWidgets('基金档案：查看更多经理弹出选择并以所选经理刷新任职信息', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final container = ProviderContainer(overrides: _overrides());
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const FundDetailPage(thscode: _thscode),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('资料'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('查看更多经理'));
    await tester.tap(find.text('查看更多经理'));
    await tester.pumpAndSettle();
    expect(find.text('选择基金经理'), findsOneWidget);
    expect(find.text('陈晨'), findsOneWidget);
    await tester.tap(find.text('陈晨'));
    await tester.pumpAndSettle();
    expect(find.text('等 2 人'), findsOneWidget);
    expect(find.text('任职回报'), findsOneWidget);
    expect(find.text('-3.50%'), findsOneWidget);
    expect(find.text('365 天'), findsOneWidget);
  });

  testWidgets('基金持仓：持有人结构与前十大按报告期分组', (tester) async {
    final container = ProviderContainer(overrides: _overrides());
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  FundHoldersSection(thscode: _thscode),
                  FundTopHoldersSection(thscode: _thscode),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('持有人结构'), findsOneWidget);
    expect(find.text('机构投资者占比'), findsOneWidget);
    expect(find.text('个人投资者占比'), findsOneWidget);
    expect(find.text('基金份额持有人户数'), findsOneWidget);
    expect(find.text('平均每户持有基金份额'), findsOneWidget);
    expect(find.text('管理人员工持有比例'), findsOneWidget);
    expect(find.text('前十大持有人'), findsOneWidget);
    // 默认展示最新一期；切换胶囊查看上一期。
    expect(find.text('中央汇金资产管理有限责任公司'), findsOneWidget);
    expect(find.text('中国证券金融股份有限公司'), findsNothing);
    await tester.tap(find.text('2026-06-30'));
    await tester.pumpAndSettle();
    expect(find.text('中国证券金融股份有限公司'), findsOneWidget);
    expect(find.text('中央汇金资产管理有限责任公司'), findsNothing);
  });

  testWidgets('重仓持仓：股票名称点击进入个股详情', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final container = ProviderContainer(overrides: _overrides());
    addTearDown(container.dispose);
    final router = GoRouter(
      initialLocation: '/fund/$_thscode',
      routes: [
        GoRoute(
          path: '/fund/:thscode',
          builder: (context, state) => const FundDetailPage(thscode: _thscode),
        ),
        GoRoute(
          path: '/stock/:thscode',
          builder: (context, state) =>
              Scaffold(body: Text('股票页 ${state.pathParameters['thscode']}')),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('持仓'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('中际旭创'));
    await tester.pumpAndSettle();
    expect(find.text('股票页 300308.SZ'), findsOneWidget);
  });

  testWidgets('历史持仓：股票名称点击进入个股详情', (tester) async {
    final container = ProviderContainer(
      overrides: [
        fundReportDatesProvider.overrideWith(
          (ref, q) async => const [
            FundReportDate(typeName: '三季报', endDateMs: 1760457600000),
          ],
        ),
        fundHoldingHistoryProvider.overrideWith(
          (ref, q) async => const FundHoldingHistory(
            endDateMs: 1760457600000,
            items: [
              FundHoldingHistoryItem(
                code: '300750.SZ',
                name: '宁德时代',
                ratioPct: 5.1,
                marketValue: 1000000,
                rank: 1,
              ),
            ],
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    final router = GoRouter(
      initialLocation: '/history',
      routes: [
        GoRoute(
          path: '/history',
          builder: (context, state) => const Scaffold(
            body: FundHoldingHistorySection(thscode: '510300.SH'),
          ),
        ),
        GoRoute(
          path: '/stock/:thscode',
          builder: (context, state) =>
              Scaffold(body: Text('股票页 ${state.pathParameters['thscode']}')),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('宁德时代'));
    await tester.pumpAndSettle();
    expect(find.text('股票页 300750.SZ'), findsOneWidget);
  });
  testWidgets('大字体（1.3×）基金详情不溢出', (tester) async {
    useTextScale13(tester);
    await _pumpDetail(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('英文窄屏大字体：基金收益表头换行不溢出', (tester) async {
    useTextScale13(tester);
    await _pumpDetail(
      tester,
      width: 320,
      height: 6000,
      locale: const Locale('en'),
    );
    expect(find.text('Returns by Period'), findsOneWidget);
    expect(find.text('Peer Average'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('顶栏分享：打开分享弹层（复制基金摘要/保存截图）', (tester) async {
    await _pumpDetail(tester);
    await tester.tap(find.byTooltip('分享'));
    await tester.pumpAndSettle();
    expect(find.text('分享'), findsOneWidget);
    expect(find.text('复制基金摘要'), findsOneWidget);
    expect(find.text('保存截图…'), findsOneWidget);
  });

  testWidgets('长截图：基金详情包含固定行情头与完整概览正文', (tester) async {
    await _pumpDetail(tester, height: 700);
    final header = tester
        .widgetList<LongScreenshotSurface>(find.byType(LongScreenshotSurface))
        .first;
    final body = tester.widget<LongScreenshotSurface>(
      find.ancestor(
        of: find.text('区间收益'),
        matching: find.byType(LongScreenshotSurface),
      ),
    );
    final headerHeight =
        (header.boundaryKey.currentContext!.findRenderObject()! as RenderBox)
            .size
            .height;
    final bodyHeight =
        (body.boundaryKey.currentContext!.findRenderObject()! as RenderBox)
            .size
            .height;
    // 默认测试字体下正文长度明显超过 700 高的视口，确认捕获的是整页而非可见段。
    expect(headerHeight, greaterThan(0));
    expect(bodyHeight, greaterThan(700));

    final root = Directory.systemTemp.createTempSync('fenmark_fund_capture_');
    final temp = Directory(p.join(root.path, 'temp'))..createSync();
    PathProviderPlatform.instance = _CapturePathProvider(temp);
    addTearDown(() {
      if (root.existsSync()) {
        try {
          root.deleteSync(recursive: true);
        } on FileSystemException {
          // Windows 上偶发文件句柄未释放，忽略临时目录清理失败。
        }
      }
    });
    final dialog = _CaptureSaveDialog();
    final saved = await tester.runAsync(
      () => saveLongWidgetScreenshot(
        [header.boundaryKey, body.boundaryKey],
        fileBase: 'fenmark_fund_long',
        saveDialog: dialog.call,
      ),
    );
    expect(saved, isNotNull);
    expect(dialog.calls, 1);
    final bytes = dialog.bytes!;
    final pngHeight =
        (bytes[20] << 24) | (bytes[21] << 16) | (bytes[22] << 8) | bytes[23];
    expect((headerHeight + bodyHeight) * 2, closeTo(pngHeight, 2));
    expect(pngHeight, greaterThan(1400));
  });
}

class _EmptyFundNewsController extends FundNewsController {
  @override
  Future<List<FundNewsItem>> build(String arg) async => const <FundNewsItem>[];
}

class _CapturePathProvider extends PathProviderPlatform {
  _CapturePathProvider(this.temp);

  final Directory temp;

  @override
  Future<String?> getTemporaryPath() async => temp.path;
}

class _CaptureSaveDialog {
  int calls = 0;
  Uint8List? bytes;

  Future<String?> call({
    String? dialogTitle,
    required String fileName,
    required FileType type,
    List<String>? allowedExtensions,
    required Uint8List bytes,
  }) async {
    calls++;
    this.bytes = bytes;
    return p.join(Directory.systemTemp.path, 'fenmark_fund_long.png');
  }
}
