import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/models/instrument.dart';
import 'package:fin_pulse/core/models/quote.dart';
import 'package:fin_pulse/features/market/application/index_overview_provider.dart';
import 'package:fin_pulse/features/market/presentation/index_overview_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 指数总览的排序：选中项再点一次要在正序/逆序之间切换，
/// 且缺行情的行始终沉底（不能因为 null 被 reverse 甩到顶部）。
void main() {
  final rows = <IndexOverviewRow>[
    IndexOverviewRow(
      instrument: const Instrument(
        thscode: '885001.TI',
        name: '甲板块',
        assetType: AssetType.marketIndex,
      ),
      quote: const Quote(
        thscode: '885001.TI',
        lastPrice: 100,
        priceChange: 1,
        priceChangeRatioPct: 1,
        turnover: 300000000,
      ),
    ),
    IndexOverviewRow(
      instrument: const Instrument(
        thscode: '885002.TI',
        name: '乙板块',
        assetType: AssetType.marketIndex,
      ),
      quote: const Quote(
        thscode: '885002.TI',
        lastPrice: 200,
        priceChange: 6,
        priceChangeRatioPct: 3,
        turnover: 100000000,
      ),
    ),
    IndexOverviewRow(
      instrument: const Instrument(
        thscode: '885003.TI',
        name: '丙板块',
        assetType: AssetType.marketIndex,
      ),
      quote: const Quote(
        thscode: '885003.TI',
        lastPrice: 300,
        priceChange: -4,
        priceChangeRatioPct: -2,
        turnover: 200000000,
      ),
    ),
    // 无快照：排序时必须沉底。
    const IndexOverviewRow(
      instrument: Instrument(
        thscode: '885004.TI',
        name: '丁板块',
        assetType: AssetType.marketIndex,
      ),
    ),
  ];

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          for (final board in IndexBoard.values)
            indexOverviewProvider(board).overrideWith((ref) async => rows),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const IndexOverviewPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  double top(WidgetTester tester, String name) =>
      tester.getTopLeft(find.text(name)).dy;

  testWidgets('涨跌幅默认从大到小，再点一次切换为从小到大', (tester) async {
    await pump(tester);
    expect(find.text('涨跌幅 ↓'), findsOneWidget);
    // 3% > 1% > -2%，无行情行沉底。
    expect(top(tester, '乙板块'), lessThan(top(tester, '甲板块')));
    expect(top(tester, '甲板块'), lessThan(top(tester, '丙板块')));
    expect(top(tester, '丙板块'), lessThan(top(tester, '丁板块')));

    await tester.tap(find.text('涨跌幅 ↓'));
    await tester.pumpAndSettle();

    expect(find.text('涨跌幅 ↑'), findsOneWidget);
    expect(top(tester, '丙板块'), lessThan(top(tester, '甲板块')));
    expect(top(tester, '甲板块'), lessThan(top(tester, '乙板块')));
    expect(top(tester, '乙板块'), lessThan(top(tester, '丁板块')));
  });

  testWidgets('切到名称默认 A→Z，再点一次变 Z→A', (tester) async {
    await pump(tester);
    await tester.tap(find.text('名称'));
    await tester.pumpAndSettle();

    // 中文按码点排序：丁(4E01) < 丙(4E19) < 乙(4E59) < 甲(7532)。
    expect(find.text('名称 ↑'), findsOneWidget);
    expect(top(tester, '丁板块'), lessThan(top(tester, '甲板块')));

    await tester.tap(find.text('名称 ↑'));
    await tester.pumpAndSettle();
    expect(find.text('名称 ↓'), findsOneWidget);
    expect(top(tester, '甲板块'), lessThan(top(tester, '丁板块')));
  });
}
