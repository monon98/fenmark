import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/models/fund_extra.dart';
import 'package:fenmark/core/models/special_market.dart';
import 'package:fenmark/features/fund/application/fund_extra_providers.dart';
import 'package:fenmark/features/market/application/special_data_providers.dart';
import 'package:fenmark/features/market/presentation/new_share_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/text_scale.dart';

void main() {
  testWidgets('新股与募资：A 股申购 / 港股新股 / 基金募集三个 Tab 各自渲染', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ipoCalendarProvider.overrideWith(
            (ref, query) async => const [
              IpoCalendarItem(
                name: '奥普特',
                thscode: '688686.SH',
                subscriptionCode: '787686',
                subscriptionDate: '2026-12-08',
              ),
            ],
          ),
          hkIpoCalendarProvider.overrideWith(
            (ref, status) async => const [
              HkIpoCalendarItem(
                issueCode: '01376',
                name: '滴普科技',
                listingDate: '2026-12-10',
              ),
            ],
          ),
          fundOfferingsProvider.overrideWith(
            (ref, status) async => const [
              FundOffering(thscode: '024516.OF', ticker: '024516'),
            ],
          ),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const NewSharePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('新股与募资'), findsOneWidget);
    expect(find.text('A 股申购'), findsOneWidget);
    expect(find.text('奥普特'), findsOneWidget);

    await tester.tap(find.text('港股新股'));
    await tester.pumpAndSettle();
    expect(find.text('认购中'), findsOneWidget);
    expect(find.text('滴普科技'), findsOneWidget);

    await tester.tap(find.text('基金募集'));
    await tester.pumpAndSettle();
    expect(find.text('024516.OF'), findsOneWidget);
  });
  testWidgets('大字体（1.3×）新股与募资窄屏不溢出', (tester) async {
    useTextScale13(tester);
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ipoCalendarProvider.overrideWith(
            (ref, query) async => const [
              IpoCalendarItem(
                name: '奥普特',
                thscode: '688686.SH',
                subscriptionCode: '787686',
                subscriptionDate: '2026-12-08',
              ),
            ],
          ),
          hkIpoCalendarProvider.overrideWith(
            (ref, status) async => const [
              HkIpoCalendarItem(
                issueCode: '01376',
                name: '滴普科技',
                listingDate: '2026-12-10',
              ),
            ],
          ),
          fundOfferingsProvider.overrideWith(
            (ref, status) async => const [
              FundOffering(thscode: '024516.OF', ticker: '024516'),
            ],
          ),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const NewSharePage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('港股新股'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('基金募集'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
