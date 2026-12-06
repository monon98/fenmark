import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/models/fund_quota.dart';
import 'package:fin_pulse/features/market/application/qdii_quota_providers.dart';
import 'package:fin_pulse/features/market/presentation/qdii_quota_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('QDII 额度：5 类汇总 + 分组基金行 + 无限额标记', (tester) async {
    final view = QdiiQuotaView(
      summaries: const [
        QdiiQuotaSummary(
          name: 'nazhi100',
          unlimited: '1',
          totalLimit: '10690.00',
          total: '25',
          buy: '20',
        ),
      ],
      groups: const [
        QdiiQuotaGroup(
          name: '标普500',
          funds: [
            QdiiQuotaFund(
              thscode: '513500.SH',
              name: '标普500ETF',
              quota: '1000',
              yearReturn: '12.5',
            ),
            QdiiQuotaFund(thscode: '000001.OF', name: '无限额基金'),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [qdiiQuotaProvider.overrideWith((ref, tab) async => view)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const QdiiQuotaPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('纳指100'), findsOneWidget);
    expect(find.text('总数 25 · 可购 20 · 限额 10690.00'), findsOneWidget);
    expect(find.text('无限额 1'), findsOneWidget);
    expect(find.text('标普500ETF'), findsOneWidget);
    expect(find.text('限额 1000'), findsOneWidget);
    // 汇总行「无限额 1」与基金行「无限额」。
    expect(find.text('无限额'), findsOneWidget);
    expect(find.text('近一年 +12.50%'), findsOneWidget);
  });
}
