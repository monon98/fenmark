import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/models/instrument.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/features/market/application/index_constituents_provider.dart';
import 'package:fenmark/features/market/presentation/index_constituents_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _StaticQuotesController extends IndexConstituentQuotesController {
  _StaticQuotesController(this.initial);

  final Map<String, Quote> initial;
  int refreshQuotesCalls = 0;

  @override
  Future<Map<String, Quote>> build(String indexCode) async => initial;

  @override
  Future<void> refreshQuotes() async {
    refreshQuotesCalls++;
    final quote = initial['600519.SH']!;
    state = AsyncData(<String, Quote>{
      '600519.SH': Quote(
        thscode: '600519.SH',
        lastPrice: 108,
        prevPrice: quote.prevPrice,
        priceChange: 8,
        priceChangeRatioPct: 8,
      ),
    });
  }
}

void main() {
  testWidgets('指数成分股页：交易时段每 10 秒刷新行情并更新价格，休市不刷新', (tester) async {
    final created = <_StaticQuotesController>[];
    var now = DateTime(2026, 12, 9, 10);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          indexConstituentsProvider.overrideWith(
            (ref, indexCode) async => const <Instrument>[
              Instrument(
                thscode: '600519.SH',
                name: '贵州茅台',
                assetType: AssetType.stock,
              ),
            ],
          ),
          indexConstituentQuotesProvider.overrideWith(() {
            final controller = _StaticQuotesController(const <String, Quote>{
              '600519.SH': Quote(
                thscode: '600519.SH',
                lastPrice: 100,
                prevPrice: 92,
                priceChange: 1,
                priceChangeRatioPct: 1,
              ),
            });
            created.add(controller);
            return controller;
          }),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: IndexConstituentsPage(thscode: '000300.SH', clock: () => now),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('100.00'), findsOneWidget);
    expect(created.single.refreshQuotesCalls, 0);

    await tester.pump(const Duration(seconds: 11));
    await tester.pump();
    expect(created.single.refreshQuotesCalls, 1);
    expect(find.text('108.00'), findsOneWidget);

    // 午间休市：到点也不发请求。
    now = DateTime(2026, 12, 9, 12);
    await tester.pump(const Duration(seconds: 30));
    expect(created.single.refreshQuotesCalls, 1);

    await tester.pumpWidget(const SizedBox());
  });
}
