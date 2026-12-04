import 'package:fin_pulse/core/models/fund.dart';
import 'package:fin_pulse/core/models/quote.dart';
import 'package:fin_pulse/features/fund/application/fund_providers.dart';
import 'package:fin_pulse/features/fund/presentation/fund_detail_page.dart';
import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('基金详情：展示净值涨跌、档案与持仓，空持仓降级', (tester) async {
    const thscode = '510300.SH';
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fundSnapshotProvider(thscode).overrideWith(
            (ref) async => const Quote(
              thscode: thscode,
              lastPrice: 4.077,
              priceChange: -0.052,
              priceChangeRatioPct: -1.26,
            ),
          ),
          fundProfileProvider(thscode).overrideWith(
            (ref) async => const FundProfile(
              thscode: thscode,
              name: '沪深300ETF华泰柏瑞',
              management: '华泰柏瑞基金管理有限公司',
              managerName: '柳军',
              scale: 230537631039.82,
            ),
          ),
          fundHoldingsProvider(thscode).overrideWith(
            (ref) async =>
                const FundHoldings(stockRatioPct: 97.02, mainIndustry: '均衡'),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const FundDetailPage(thscode: thscode),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('沪深300ETF华泰柏瑞'), findsWidgets);
    expect(find.textContaining('-1.26%'), findsOneWidget);
    expect(find.text('华泰柏瑞基金管理有限公司'), findsOneWidget);
    expect(find.text('暂无持仓数据'), findsOneWidget);
  });
}
