import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/models/special_market.dart';
import 'package:fenmark/features/market/application/special_data_providers.dart';
import 'package:fenmark/features/market/presentation/special_data_pages.dart';
import 'package:fenmark/features/watchlist/application/watchlist_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_auction_controllers.dart';

const _quote = AuctionQuote(
  thscode: '600519.SH',
  name: '贵州茅台',
  auctionPrice: 1421,
  auctionPct: 0.35,
);

const _benchmark = AuctionBenchmark(
  date: '2026-12-09',
  items: [
    AuctionBenchmarkItem(
      thscode: '601318.SH',
      name: '中国平安',
      auctionPct: 1.2,
      tags: ['高开'],
    ),
  ],
);

Widget _page({
  required DateTime Function() clock,
  required AuctionRefreshRecorder recorder,
  List<Override> extra = const [],
}) {
  return ProviderScope(
    overrides: [
      watchlistCodesProvider.overrideWith((ref) async => const ['600519.SH']),
      auctionSnapshotProvider.overrideWith(
        () => RecordingAuctionSnapshotController(
          const AuctionSnapshot(items: [_quote], dataStatus: 'live'),
          recorder,
        ),
      ),
      auctionBenchmarkProvider.overrideWith(
        () => RecordingAuctionBenchmarkController(_benchmark, recorder),
      ),
      ...extra,
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      home: AuctionPage(clock: clock),
    ),
  );
}

/// 跨过一个 10 秒自动刷新周期（多留 500ms，避免计时器边界）。
Future<void> _tick(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 10, milliseconds: 500));
  await tester.pump();
}

/// 切换 Tab 并等页面切换动画结束；不等待机会页的网络加载动画。
Future<void> _switchTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

void main() {
  testWidgets('集合竞价：交易时段仅当前 Tab 每 10 秒自动刷新基准与快照', (tester) async {
    var now = DateTime(2026, 12, 9, 9, 20);
    final recorder = AuctionRefreshRecorder();
    await tester.pumpWidget(_page(clock: () => now, recorder: recorder));
    await tester.pumpAndSettle();
    expect(recorder.benchmarkRefreshTotal, 0);
    expect(recorder.snapshotRefreshTotal, 0);

    await _tick(tester);
    expect(recorder.benchmarkRefreshTotal, 1);
    expect(recorder.snapshotRefreshTotal, 0);

    await _switchTab(tester, 'A股集合竞价快照');
    await _tick(tester);
    expect(recorder.snapshotRefreshes['live'], 1);
    expect(recorder.benchmarkRefreshTotal, 1);

    await _switchTab(tester, '竞价机会');
    await _tick(tester);
    expect(recorder.snapshotRefreshTotal, 1);
    expect(recorder.benchmarkRefreshTotal, 1);

    await _switchTab(tester, 'A股集合竞价快照');
    await _tick(tester);
    expect(recorder.snapshotRefreshTotal, 2);
  });

  testWidgets('集合竞价：盘前不自动刷新', (tester) async {
    var now = DateTime(2026, 12, 9, 9, 5);
    final recorder = AuctionRefreshRecorder();
    await tester.pumpWidget(_page(clock: () => now, recorder: recorder));
    await tester.pumpAndSettle();
    await _switchTab(tester, 'A股集合竞价快照');
    await _tick(tester);
    await _tick(tester);
    expect(recorder.benchmarkRefreshTotal, 0);
    expect(recorder.snapshotRefreshTotal, 0);
  });

  testWidgets('集合竞价：选定历史日期时基准不自动刷新，快照仍刷新', (tester) async {
    var now = DateTime(2026, 12, 9, 9, 20);
    final recorder = AuctionRefreshRecorder();
    await tester.pumpWidget(
      _page(
        clock: () => now,
        recorder: recorder,
        extra: [
          auctionTradeDateProvider.overrideWith((ref) => DateTime(2026, 12, 8)),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await _tick(tester);
    expect(recorder.benchmarkRefreshTotal, 0);

    await _switchTab(tester, 'A股集合竞价快照');
    await _tick(tester);
    expect(recorder.snapshotRefreshes['live'], 1);
  });

  testWidgets('集合竞价：09:25 后自动从 live 切到 final 并只补刷一次', (tester) async {
    var now = DateTime(2026, 12, 9, 9, 24);
    final recorder = AuctionRefreshRecorder();
    await tester.pumpWidget(_page(clock: () => now, recorder: recorder));
    await tester.pumpAndSettle();
    await _switchTab(tester, 'A股集合竞价快照');
    expect(recorder.snapshotBuildStages.last, 'live');

    await _tick(tester);
    expect(recorder.snapshotRefreshes['live'], 1);
    expect(recorder.snapshotRefreshes['final'], isNull);

    now = DateTime(2026, 12, 9, 9, 26);
    await _tick(tester);
    expect(recorder.snapshotBuildStages, contains('final'));
    expect(recorder.snapshotRefreshes['final'], 1);

    await _tick(tester);
    expect(recorder.snapshotRefreshTotal, 2);
  });
}
