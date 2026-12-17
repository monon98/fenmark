import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/models/fund_extra.dart';
import 'package:fenmark/features/fund/application/fund_extra_providers.dart';
import 'package:fenmark/features/fund/presentation/fund_manager_page.dart';
import 'package:fenmark/features/fund/presentation/fund_offerings_page.dart';
import 'package:fenmark/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/text_scale.dart';

Widget _app(ProviderContainer scope, Widget home) => UncontrolledProviderScope(
  container: scope,
  child: MaterialApp(theme: AppTheme.light(), home: home),
);

ProviderContainer _managerContainer() => ProviderContainer(
  overrides: [
    fundManagerProfileProvider.overrideWith(
      (ref, id) async => const FundManagerProfile(
        name: '柳军',
        companyName: '华泰柏瑞基金',
        resume: '管理学硕士，多年指数投资经验。',
        annualReturnPct: 8.5,
      ),
    ),
    fundManagerExperienceProvider.overrideWith(
      (ref, id) async => const FundManagerExperience(
        holdings: [FundManagerHolding(name: '中际旭创', scalePct: 3.56)],
        careers: [
          FundManagerCareer(
            name: '易方达基金',
            type: '混合型',
            start: '2015-06',
            end: '2020-01',
          ),
        ],
        awards: [
          FundManagerAward(year: '2023', name: '三年期金牛奖', companyName: '易方达基金'),
        ],
      ),
    ),
    fundManagerStyleProvider.overrideWith(
      (ref, id) async =>
          const FundManagerStyle(representativeFundName: '沪深300ETF'),
    ),
    fundManagerPerformanceProvider.overrideWith(
      (ref, query) async => const FundManagerPerformance(
        points: [
          FundManagerPerformancePoint(
            dateMs: 1000,
            managerPct: 1.5,
            peerPct: 2,
            benchmarkPct: 0.8,
          ),
          FundManagerPerformancePoint(
            dateMs: 2000,
            peerPct: 2.5,
            benchmarkPct: 1,
          ),
        ],
      ),
    ),
  ],
);

void main() {
  testWidgets('基金募集：展示募集期与代码', (tester) async {
    final container = ProviderContainer(
      overrides: [
        fundOfferingsProvider.overrideWith(
          (ref, status) async => const [
            FundOffering(
              thscode: '024516.OF',
              ticker: '024516',
              startMs: 1764547200000,
              endMs: 1765502400000,
            ),
          ],
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(_app(container, const FundOfferingsPage()));
    await tester.pumpAndSettle();
    expect(find.text('024516.OF'), findsOneWidget);
    expect(find.textContaining('募集期'), findsOneWidget);
  });

  testWidgets('基金募集：即将募集为空时给状态空态', (tester) async {
    final container = ProviderContainer(
      overrides: [
        fundOfferingsProvider.overrideWith(
          (ref, status) async => status == FundOfferingStatus.upcoming
              ? const <FundOffering>[]
              : const [FundOffering(thscode: '024516.OF', ticker: '024516')],
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(_app(container, const FundOfferingsPage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('即将募集'));
    await tester.pumpAndSettle();
    expect(find.text('当前没有即将募集的基金'), findsOneWidget);
  });

  testWidgets('基金经理：展示姓名、公司与年化回报', (tester) async {
    final container = _managerContainer();
    addTearDown(container.dispose);
    tester.view.physicalSize = const Size(800, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(container, const FundManagerPage(managerId: 'H000200384')),
    );
    await tester.pumpAndSettle();
    expect(find.text('柳军'), findsWidgets);
    expect(find.text('华泰柏瑞基金'), findsOneWidget);
    expect(find.text('+8.50%'), findsOneWidget);
    expect(find.text('中际旭创'), findsOneWidget);
    expect(find.text('暂无雷达对比数据'), findsOneWidget);
    expect(find.text('暂无投资理念'), findsOneWidget);
    expect(find.text('暂无行业偏好'), findsOneWidget);
    expect(find.text('易方达基金（混合型）'), findsOneWidget);
    expect(find.text('2023 · 三年期金牛奖'), findsOneWidget);
    // 业绩卡片取最近一个有基金经理收益率的点，且不再展示统计点文案。
    expect(find.text('业绩走势'), findsOneWidget);
    expect(find.text('+1.50%'), findsOneWidget);
    expect(find.textContaining('个统计点'), findsNothing);
    // 投资风格在代表持仓之前。
    final styleTop = tester.getTopLeft(find.text('投资风格')).dy;
    final holdingsTop = tester.getTopLeft(find.text('代表持仓')).dy;
    expect(styleTop, lessThan(holdingsTop));
  });

  testWidgets('基金经理：英文大字体窄屏不溢出', (tester) async {
    L10n.use(const Locale('en'));
    addTearDown(() => L10n.use(const Locale('zh')));
    final container = _managerContainer();
    addTearDown(container.dispose);
    useTextScale13(tester);
    tester.view.physicalSize = const Size(960, 2080);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(container, const FundManagerPage(managerId: 'H000200384')),
    );
    await tester.pumpAndSettle();
    // 320dp + 1.3 倍字号内容较长，滚动到投资风格区，确保下半页也完成布局。
    await tester.dragUntilVisible(
      find.text('Investment Style'),
      find.byType(Scrollable).first,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(find.text('No investment philosophy provided'), findsOneWidget);
    expect(find.text('No industry preference data'), findsOneWidget);
    expect(find.text('Investment Style'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
