import 'package:fin_pulse/core/models/kline.dart';
import 'package:fin_pulse/features/fund/application/fund_extra_providers.dart';
import 'package:fin_pulse/features/fund/presentation/fund_compare_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Kline _bar(String code, int day, double close) => Kline(
  thscode: code,
  dateMs: DateTime(2026, 1, day).millisecondsSinceEpoch,
  closePrice: close,
);

Widget _app(List<Override> overrides, {int codes = 2}) => ProviderScope(
  overrides: overrides,
  child: MaterialApp(
    home: FundComparePage(
      args: FundCompareArgs(
        codes: <String>['510300.SH', '159915.SZ'].sublist(0, codes),
        names: const <String, String>{
          '510300.SH': '沪深300ETF',
          '159915.SZ': '创业板ETF',
        },
      ),
    ),
  ),
);

void main() {
  testWidgets('默认近 3 月：展示各基金与区间涨跌幅', (tester) async {
    final queries = <FundCompareQuery>[];
    await tester.pumpWidget(
      _app([
        fundCompareProvider.overrideWith((ref, query) async {
          queries.add(query);
          return <String, List<Kline>>{
            '510300.SH': <Kline>[
              _bar('510300.SH', 1, 4.0),
              _bar('510300.SH', 2, 4.4),
            ],
            '159915.SZ': <Kline>[
              _bar('159915.SZ', 1, 2.0),
              _bar('159915.SZ', 2, 2.1),
            ],
          };
        }),
      ]),
    );
    await tester.pumpAndSettle();
    expect(queries.single.days, 90);
    expect(find.text('沪深300ETF'), findsOneWidget);
    expect(find.text('创业板ETF'), findsOneWidget);
    expect(find.text('+10.00%'), findsOneWidget);
    expect(find.text('+5.00%'), findsOneWidget);

    await tester.tap(find.text('近 1 月'));
    await tester.pumpAndSettle();
    expect(queries.last.days, 30);
  });

  testWidgets('不足两只基金时提示添加', (tester) async {
    await tester.pumpWidget(
      _app(
        [
          fundCompareProvider.overrideWith(
            (ref, query) async => <String, List<Kline>>{
              '510300.SH': <Kline>[_bar('510300.SH', 1, 4.0)],
            },
          ),
        ],
        codes: 1,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('对比数据不足'), findsOneWidget);
  });
}
