import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/models/special_market.dart';
import 'package:fin_pulse/features/market/application/dragon_tiger_detail_providers.dart';
import 'package:fin_pulse/features/market/presentation/dragon_tiger_institution_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('机构详情：区间金额与买卖营业部', (tester) async {
    const detail = DragonTigerInstitution(
      thscode: '301052.SZ',
      tradeDate: '2026-10-12',
      ranges: [
        DragonTigerInstitutionRange(
          rangeDays: 1,
          orgBuyValue: 100.5,
          orgSellValue: 20.1,
          orgNetValue: 80.4,
          orgNetRate: 0.052,
          orgBuyNum: 2,
          orgSellNum: 1,
          buyDepartments: [DragonTigerDepartment(id: 'THS59', name: '机构专用')],
          sellDepartments: [
            DragonTigerDepartment(id: 'T000027098', name: '国泰海通总部'),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dragonTigerInstitutionProvider.overrideWith(
            (ref, query) async => detail,
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DragonTigerInstitutionPage(thscode: '301052.SZ'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 日区间'), findsOneWidget);
    expect(find.text('2026-10-12'), findsOneWidget);
    expect(find.text('80'), findsOneWidget);
    expect(find.text('机构专用'), findsOneWidget);
    expect(find.text('国泰海通总部'), findsOneWidget);
  });

  testWidgets('机构详情：首卡展示股票名称与代码，比例为小数换算百分数', (tester) async {
    const detail = DragonTigerInstitution(
      thscode: '301052.SZ',
      tradeDate: '2026-10-12',
      ranges: [DragonTigerInstitutionRange(rangeDays: 1, orgNetRate: 0.052)],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dragonTigerInstitutionProvider.overrideWith(
            (ref, query) async => detail,
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DragonTigerInstitutionPage(
            thscode: '301052.SZ',
            name: '国泰海通',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('国泰海通'), findsOneWidget);
    expect(find.textContaining('301052.SZ'), findsOneWidget);
    expect(find.text('+5.20%'), findsOneWidget);
  });

  testWidgets('机构详情：可回看近一年交易日，点开日期选择器', (tester) async {
    final now = DateTime.now();
    final day = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 30));
    final ymd =
        '${day.year.toString().padLeft(4, '0')}-'
        '${day.month.toString().padLeft(2, '0')}-'
        '${day.day.toString().padLeft(2, '0')}';
    final queries = <String>[];
    final detail = DragonTigerInstitution(
      thscode: '301052.SZ',
      tradeDate: ymd,
      ranges: const [DragonTigerInstitutionRange(rangeDays: 1, orgNetValue: 1)],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dragonTigerInstitutionProvider.overrideWith((ref, query) async {
            queries.add(query.date);
            return detail;
          }),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: DragonTigerInstitutionPage(thscode: '301052.SZ', date: ymd),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('可回看近一年任意交易日'), findsOneWidget);
    expect(queries, [ymd]);
    expect(find.text(ymd), findsNWidgets(2));

    await tester.tap(find.text(ymd).first);
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
  });

  testWidgets('机构详情：机构专用席位重复时聚合展示且不可点击', (tester) async {
    const detail = DragonTigerInstitution(
      thscode: '301052.SZ',
      tradeDate: '2026-10-12',
      ranges: [
        DragonTigerInstitutionRange(
          rangeDays: 1,
          buyDepartments: [
            DragonTigerDepartment(id: 'THS59', name: '机构专用'),
            DragonTigerDepartment(id: 'THS59', name: '机构专用'),
            DragonTigerDepartment(id: 'THS59', name: '机构专用'),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dragonTigerInstitutionProvider.overrideWith(
            (ref, query) async => detail,
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DragonTigerInstitutionPage(thscode: '301052.SZ'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('机构专用 ×3'), findsOneWidget);
  });

  testWidgets('营业部：经典战绩 + 历史分页', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          departmentClassicProvider.overrideWith(
            (ref, id) async => const DepartmentClassicRecord(
              departmentId: 'THS59',
              departmentName: '机构专用',
              thscode: '603986.SH',
              stockName: '兆易创新',
              boardPattern: '存储芯片',
            ),
          ),
          departmentHistoryProvider.overrideWith(
            (ref, query) async => const DepartmentHistoryPage(
              items: [
                DepartmentHistoryItem(
                  thscode: '600519.SH',
                  name: '贵州茅台',
                  tradeDate: '2026-09-18',
                  netBuyAmount: 12345,
                  changeRatio: 1.2,
                ),
              ],
              total: 99,
              pages: 2,
              page: 1,
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DepartmentPage(
            departmentId: 'THS59',
            departmentName: '机构专用',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('经典战绩'), findsOneWidget);
    expect(find.text('兆易创新'), findsOneWidget);
    expect(find.text('贵州茅台'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('1 / 2'), 200);
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.text('下一页'), findsOneWidget);
  });
}
