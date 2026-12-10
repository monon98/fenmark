import 'package:dio/dio.dart';
import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/di/providers.dart';
import 'package:fin_pulse/core/models/kline.dart';
import 'package:fin_pulse/core/network/hithink_client.dart';
import 'package:fin_pulse/features/fund/presentation/fund_daily_klines_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _KlineClient extends HithinkFinanceClient {
  _KlineClient({this.bars = const <Kline>[]}) : super(dio: Dio());

  final List<Kline> bars;
  int calls = 0;

  @override
  Future<List<Kline>> fetchFundPriceHistory(
    String thscode, {
    required DateTime start,
    required DateTime end,
  }) async {
    calls++;
    // 只有第一个窗口有数据，后续窗口为空 → 页面显示「已到最早可查日期」。
    return calls == 1 ? bars : const <Kline>[];
  }
}

Kline _bar(int day, double close) => Kline(
  thscode: '510300.SH',
  dateMs: DateTime(2026, 1, day).millisecondsSinceEpoch,
  closePrice: close,
);

Widget _app(HithinkFinanceClient client) => ProviderScope(
  overrides: [hithinkClientProvider.overrideWithValue(client)],
  child: MaterialApp(
    theme: AppTheme.light(),
    home: const FundDailyKlinesPage(thscode: '510300.SH'),
  ),
);

void main() {
  testWidgets('历史日线：最新一根在最上，涨跌按上一交易日计算', (tester) async {
    await tester.pumpWidget(
      _app(
        _KlineClient(
          bars: <Kline>[_bar(1, 3.90), _bar(2, 4.08), _bar(3, 4.00)],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('历史日线行情'), findsOneWidget);
    expect(find.text('日期'), findsOneWidget);
    expect(find.text('收盘'), findsOneWidget);
    // 最新 01-03 收盘 4.00，相对 01-02 的 4.08 下跌。
    expect(find.textContaining('2026-01-03'), findsOneWidget);
    expect(find.textContaining('-0.08'), findsOneWidget);
  });

  testWidgets('历史日线：无数据时展示空态', (tester) async {
    await tester.pumpWidget(_app(_KlineClient()));
    await tester.pumpAndSettle();
    expect(find.text('暂无历史日线'), findsOneWidget);
    expect(find.textContaining('仅 ETF 支持'), findsOneWidget);
  });
}
