import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/models/special_market.dart';
import 'package:fin_pulse/features/market/application/special_data_providers.dart';
import 'package:fin_pulse/features/market/presentation/special_data_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('新股发行与申购：空列表展示空态', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ipoCalendarProvider.overrideWith((ref, query) async => const []),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(body: IpoCalendarView()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('该阶段暂无新股'), findsOneWidget);
  });

  testWidgets('港股新股：认购中/待上市/递表记录三个 Tab', (tester) async {
    const calendarItems = [
      HkIpoCalendarItem(
        issueCode: 'HK6157',
        name: '瘦西湖文旅',
        entryFee: 5121.14,
        subscriptionEndDate: '2026-10-20',
        issuePriceText: '3.92-5.07',
        currency: 'HKD',
      ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hkIpoCalendarProvider.overrideWith(
            (ref, status) async => calendarItems,
          ),
          hkIpoApplicationProvider.overrideWith(
            (ref, page) async => HkIpoApplicationPage(
              items: const [
                HkIpoApplicationItem(
                  companyName: 'Pinnacle Marine Holdings Ltd',
                  applicationDate: '2026-10-08',
                ),
              ],
              page: page,
              hasNext: false,
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(body: HkIpoView()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('认购中'), findsOneWidget);
    expect(find.text('瘦西湖文旅'), findsOneWidget);
    expect(find.textContaining('3.92-5.07'), findsOneWidget);
    expect(find.textContaining('入场费'), findsOneWidget);

    await tester.tap(find.text('递表记录'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Pinnacle'), findsOneWidget);
    expect(find.text('第 1 页'), findsOneWidget);
    expect(find.text('上一页'), findsOneWidget);
  });
}
