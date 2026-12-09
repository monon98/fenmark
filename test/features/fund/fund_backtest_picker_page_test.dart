import 'package:fin_pulse/core/data/watchlist_repository.dart';
import 'package:fin_pulse/features/fund/presentation/fund_backtest_picker_page.dart';
import 'package:fin_pulse/features/watchlist/application/watchlist_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('基金回测工具页：说明与空自选提示', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          watchlistAllEntriesProvider.overrideWith(
            (ref) async => const <WatchlistEntry>[],
          ),
        ],
        child: const MaterialApp(home: FundBacktestPickerPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('基金回测'), findsOneWidget);
    expect(find.textContaining('选择一只基金后进入在线回测'), findsOneWidget);
    expect(find.text('自选基金（全部分组）'), findsOneWidget);
    expect(find.text('自选里暂无基金，可用上方搜索选择。'), findsOneWidget);
  });
}
