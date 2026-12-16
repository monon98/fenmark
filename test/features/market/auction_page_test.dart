import 'package:dio/dio.dart';
import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/di/providers.dart';
import 'package:fenmark/core/models/special_market.dart';
import 'package:fenmark/core/network/hithink_client.dart';
import 'package:fenmark/features/market/application/special_data_providers.dart';
import 'package:fenmark/features/market/presentation/auction_opportunities_page.dart';
import 'package:fenmark/features/market/presentation/special_data_pages.dart';
import 'package:fenmark/features/watchlist/application/watchlist_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/stub_adapter.dart';
import '../../support/fake_auction_controllers.dart';
import '../../support/text_scale.dart';

HithinkFinanceClient _client(StubAdapter adapter) => HithinkFinanceClient(
  dio: Dio(BaseOptions(baseUrl: 'https://api.example.com'))
    ..httpClientAdapter = adapter,
);

void main() {
  testWidgets('集合竞价：自选 A 股过滤、基准与快照渲染', (tester) async {
    const quote = AuctionQuote(
      thscode: '600519.SH',
      name: '贵州茅台',
      auctionPrice: 1421,
      auctionPct: 0.35,
      auctionAmount: 17904600,
      auctionUnmatched: 800,
      auctionVolumeRatio: 1.12,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          watchlistCodesProvider.overrideWith(
            (ref) async => const ['600519.SH', '000001.SZ', '510300.SH'],
          ),
          auctionSnapshotProvider.overrideWith(
            () => StaticAuctionSnapshotController(
              const AuctionSnapshot(
                timestamp: 1791957420099,
                phase: 'final',
                dataStatus: 'final',
                total: 1,
                items: [quote],
              ),
            ),
          ),
          auctionBenchmarkProvider.overrideWith(
            () => StaticAuctionBenchmarkController(
              const AuctionBenchmark(
                date: '2026-12-05',
                items: [
                  AuctionBenchmarkItem(
                    thscode: '601318.SH',
                    name: '中国平安',
                    auctionPct: 1.2,
                    tags: ['高开'],
                  ),
                ],
              ),
            ),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const AuctionPage()),
      ),
    );
    await tester.pumpAndSettle();

    // 默认展示第一个 Tab：竞价基准（标签与卡标题各自一处）。
    expect(find.text('竞价基准'), findsOneWidget);
    expect(find.text('短线风向标竞价基准'), findsOneWidget);
    expect(find.text('中国平安'), findsOneWidget);

    await tester.tap(find.text('竞价快照'));
    await tester.pumpAndSettle();
    expect(find.text('贵州茅台'), findsOneWidget);
    expect(find.text('+0.35%'), findsOneWidget);
    expect(find.textContaining('A 股 1 只'), findsOneWidget);
    // 自选中的 ETF 已被过滤，不会出现在查询代码串里。
    expect(find.textContaining('510300.SH'), findsNothing);
  });

  testWidgets('集合竞价：点击行弹出完整竞价字段', (tester) async {
    const quote = AuctionQuote(
      thscode: '600519.SH',
      name: '贵州茅台',
      auctionPrice: 1421,
      auctionPct: 0.35,
      auctionAmount: 17904600,
      auctionUnmatched: 800,
      auctionVolumeRatio: 1.12,
      openPrice: 1421,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          watchlistCodesProvider.overrideWith(
            (ref) async => const ['600519.SH'],
          ),
          auctionSnapshotProvider.overrideWith(
            () => StaticAuctionSnapshotController(
              const AuctionSnapshot(items: [quote], dataStatus: 'ready'),
            ),
          ),
          auctionBenchmarkProvider.overrideWith(
            () => StaticAuctionBenchmarkController(const AuctionBenchmark()),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const AuctionPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('竞价快照'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('贵州茅台'));
    await tester.pumpAndSettle();

    expect(find.text('竞价额'), findsOneWidget);
    expect(find.text('进入个股详情'), findsOneWidget);
  });

  testWidgets('集合竞价：单一入口合并为三个 Tab', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          watchlistCodesProvider.overrideWith((ref) async => const []),
          auctionBenchmarkProvider.overrideWith(
            () => StaticAuctionBenchmarkController(const AuctionBenchmark()),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const AuctionPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('竞价基准'), findsOneWidget);
    expect(find.text('竞价机会'), findsOneWidget);
    expect(find.text('竞价快照'), findsOneWidget);
    expect(find.text('暂无竞价基准'), findsOneWidget);
  });

  testWidgets('竞价机会：默认最新可用日期，切换市场重新查询', (tester) async {
    final adapter = StubAdapter((options) async {
      expect(
        options.path,
        '/api/a-share/special-data/auction-stock-opportunities',
      );
      final page = int.parse(options.queryParameters['page'] as String);
      return {
        'code': 0,
        'message': 'ok',
        'request_id': 'test',
        'data': {
          'timestamp': 1791957420099,
          'trade_date': '2026-12-05',
          'mode': 'history',
          'item': [
            for (var i = 0; i < 3; i++)
              {
                'thscode': '60000$i.SH',
                'ticker': '60000$i',
                'name': '股票$i',
                'warn_type': '68710',
                'warn_name': '涨停试盘',
                'warn_timestamp': 1791767895000,
                'bid_price': 10.0 + i,
                'bid_change_ratio': 0.01 * i,
                'bid_amount': 1000 * (i + 1),
              },
          ],
          'pagination': {
            'page': page,
            'size': 20,
            'total': 3,
            'has_next': false,
          },
        },
      };
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          auctionOpportunityDatesProvider.overrideWith(
            (ref) async => const AuctionOpportunityDates(
              dates: ['2026-12-04', '2026-12-05'],
              latestDate: '2026-12-05',
            ),
          ),
          hithinkClientProvider.overrideWithValue(_client(adapter)),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: AuctionOpportunitiesView()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2026-12-05'), findsOneWidget);
    expect(find.text('股票0'), findsOneWidget);
    expect(adapter.requests.first.queryParameters['date'], '2026-12-05');
    expect(adapter.requests.first.queryParameters['market'], 'a_share');

    await tester.tap(find.text('创业板'));
    await tester.pumpAndSettle();
    expect(adapter.requests.last.queryParameters['market'], 'gem');
    expect(adapter.requests.last.queryParameters['date'], '2026-12-05');
  });

  testWidgets('竞价机会：接口为空时展示空态', (tester) async {
    final adapter = StubAdapter((options) async {
      return {
        'code': 0,
        'message': 'ok',
        'request_id': 'test',
        'data': {
          'timestamp': 1791957420099,
          'trade_date': '2026-12-05',
          'mode': 'history',
          'item': <Object?>[],
          'pagination': {'page': 1, 'size': 20, 'total': 0, 'has_next': false},
        },
      };
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          auctionOpportunityDatesProvider.overrideWith(
            (ref) async => const AuctionOpportunityDates(
              dates: ['2026-12-05'],
              latestDate: '2026-12-05',
            ),
          ),
          hithinkClientProvider.overrideWithValue(_client(adapter)),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: AuctionOpportunitiesView()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('没有集合竞价机会'), findsOneWidget);
  });

  testWidgets('集合竞价：手动日期与竞价机会共用，可切回自动', (tester) async {
    final adapter = StubAdapter((options) async {
      final date = options.queryParameters['date'] as String;
      return {
        'code': 0,
        'message': 'ok',
        'request_id': 'test',
        'data': {
          'timestamp': 1791957420099,
          'trade_date': date,
          'mode': 'history',
          'item': <Object?>[],
          'pagination': {'page': 1, 'size': 20, 'total': 0, 'has_next': false},
        },
      };
    });
    final container = ProviderContainer(
      overrides: [
        auctionOpportunityDatesProvider.overrideWith(
          (ref) async => const AuctionOpportunityDates(
            dates: ['2026-12-04', '2026-12-05'],
            latestDate: '2026-12-05',
          ),
        ),
        hithinkClientProvider.overrideWithValue(_client(adapter)),
      ],
    );
    addTearDown(container.dispose);
    container.read(auctionTradeDateProvider.notifier).state = DateTime(
      2026,
      12,
      4,
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(body: AuctionOpportunitiesView()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2026-12-04'), findsOneWidget);
    expect(adapter.requests.first.queryParameters['date'], '2026-12-04');

    await tester.tap(find.text('2026-12-04'));
    await tester.pumpAndSettle();
    expect(find.text('自动（最新交易日）'), findsOneWidget);

    await tester.tap(find.text('自动（最新交易日）'));
    await tester.pumpAndSettle();

    expect(find.text('2026-12-05'), findsOneWidget);
    expect(adapter.requests.last.queryParameters['date'], '2026-12-05');
  });
  testWidgets('大字体（1.3×）集合竞价页窄屏不溢出', (tester) async {
    useTextScale13(tester);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          watchlistCodesProvider.overrideWith((ref) async => const <String>[]),
          auctionSnapshotProvider.overrideWith(
            () => StaticAuctionSnapshotController(
              const AuctionSnapshot(
                timestamp: 1791957420099,
                phase: 'final',
                dataStatus: 'final',
                total: 0,
                items: [],
              ),
            ),
          ),
          auctionBenchmarkProvider.overrideWith(
            () => StaticAuctionBenchmarkController(
              const AuctionBenchmark(date: '2026-12-05', items: []),
            ),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light(), home: const AuctionPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('竞价快照'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
