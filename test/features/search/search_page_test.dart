import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/models/instrument.dart';
import 'package:fin_pulse/features/search/application/search_providers.dart';
import 'package:fin_pulse/features/settings/application/instrument_index_controller.dart';
import 'package:fin_pulse/features/search/presentation/search_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const maotai = Instrument(
    thscode: '600519.SH',
    name: '贵州茅台',
    ticker: '600519',
    exchange: 'SH',
  );

  testWidgets('搜索页：结果展示代码+交易所，并可按交易所/类型过滤', (tester) async {
    final queries = <SearchQuery>[];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          searchQueryProvider.overrideWith((ref) => '茅台'),
          instrumentIndexReadyProvider.overrideWithValue(false),
          searchResultsProvider.overrideWith((ref, query) async {
            queries.add(query);
            return const <Instrument>[maotai];
          }),
        ],
        child: MaterialApp(theme: AppTheme.dark(), home: const SearchPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('600519.SH · 上交所'), findsOneWidget);
    expect(queries.single.exchange, isNull);

    await tester.tap(find.text('深交所'));
    await tester.pumpAndSettle();
    expect(queries.last.exchange, 'SZ');

    await tester.tap(find.text('ETF'));
    await tester.pumpAndSettle();
    expect(queries.last.assetType, 'fund-etf');

    // 再次点击已选中项可取消过滤。
    await tester.tap(find.text('深交所'));
    await tester.pumpAndSettle();
    expect(queries.last.exchange, isNull);
  });
}
