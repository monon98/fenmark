import 'package:flutter_test/flutter_test.dart';

import '../../support/special_data_client_support.dart';

void main() {
  test('集合竞价：按 100 个代码分片请求', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/auction/snapshot');
      expect(options.queryParameters['stage'], 'final');
      final codes = (options.queryParameters['thscodes'] as String).split(',');
      expect(codes.length, lessThanOrEqualTo(100));
      return jsonBody(
        okData({
          'item': [
            {
              'thscode': codes.first,
              'auction_price': 10.2,
              'auction_pct': 0.33,
              'auction_unmatched': -12000,
              'auction_volume_ratio': 2.5,
              'pre_close_price': 10.16,
            },
          ],
        }),
      );
    });
    final quotes = await specialClient(adapter).fetchAuctionSnapshots([
      for (var i = 0; i < 150; i++) '600${i.toString().padLeft(3, '0')}.SH',
    ]);
    expect(quotes.items, hasLength(2));
    expect(quotes.items.first.auctionPct, closeTo(0.33, 1e-9));
    expect(quotes.items.first.auctionUnmatched, -12000);
    expect(quotes.phase, isEmpty);
  });

  test('竞价基准：date 透传与标签解析', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/auction/short-term-benchmark');
      expect(options.queryParameters['date'], '2026-12-05');
      return jsonBody(
        okData({
          'timestamp': 1791957420099,
          'date': '2026-12-05',
          'date_ms': 1764864000000,
          'item': [
            {
              'thscode': '600519.SH',
              'ticker': '600519',
              'name': '贵州茅台',
              'auction_pct': 0.35,
              'tags': ['高开', '放量'],
            },
          ],
        }),
      );
    });
    final benchmark = await specialClient(adapter)
        .fetchShortTermBenchmark(date: DateTime(2026, 12, 5));
    expect(benchmark.date, '2026-12-05');
    final item = benchmark.items.single;
    expect(item.name, '贵州茅台');
    expect(item.code, '600519');
    expect(item.auctionPct, closeTo(0.35, 1e-9));
    expect(item.tags, ['高开', '放量']);
  });

  test('竞价机会：筛选参数、分页与字段解析', () async {
    final adapter = StubAdapter((options) async {
      expect(
        options.path,
        '/api/a-share/special-data/auction-stock-opportunities',
      );
      expect(options.queryParameters['date'], '2026-12-04');
      expect(options.queryParameters['warn_types'], '68710,68711');
      expect(options.queryParameters['market'], 'gem');
      expect(options.queryParameters['exclude_st'], 'true');
      expect(options.queryParameters['page'], '2');
      expect(options.queryParameters['size'], '20');
      expect(options.queryParameters['sort_by'], 'warn_time');
      expect(options.queryParameters['sort_order'], 'desc');
      return jsonBody(
        okData({
          'timestamp': 1791957420099,
          'trade_date': '2026-12-04',
          'mode': 'history',
          'item': [
            {
              'thscode': '603190.SH',
              'ticker': '603190',
              'name': '亚通精工',
              'warn_type': '68710',
              'warn_name': '涨停试盘',
              'warn_timestamp': 1791767895000,
              'bid_price': 16.03,
              'bid_change_ratio': 0,
              'bid_amount': 137858,
              'previous_amount': 29087826,
              'bid_volume': 8600,
              'previous_volume': 1847020,
              'explain': '1.0',
              'grade': null,
              'related_block': null,
            },
          ],
          'pagination': {'page': 2, 'size': 20, 'total': 33, 'has_next': false},
        }),
      );
    });
    final list = await specialClient(adapter).fetchAuctionOpportunities(
      date: DateTime(2026, 12, 4),
      warnTypes: const ['68710', '68711'],
      market: 'gem',
      excludeSt: true,
      page: 2,
    );
    expect(list.tradeDate, '2026-12-04');
    expect(list.mode, 'history');
    expect(list.total, 33);
    expect(list.hasNext, isFalse);
    final item = list.items.single;
    expect(item.warnName, '涨停试盘');
    expect(item.code, '603190');
    expect(item.bidChangeRatio, 0);
    expect(item.explain, '1.0');
  });

  test('竞价机会：省略 warn_types 时查询全部', () async {
    final adapter = StubAdapter((options) async {
      expect(
        options.path,
        '/api/a-share/special-data/auction-stock-opportunities',
      );
      expect(options.queryParameters.containsKey('warn_types'), isFalse);
      return jsonBody(
        okData({
          'timestamp': 1791957420099,
          'trade_date': '2026-12-04',
          'mode': 'history',
          'item': const <Object?>[],
          'pagination': {'page': 1, 'size': 20, 'total': 0, 'has_next': false},
        }),
      );
    });
    final list = await specialClient(adapter).fetchAuctionOpportunities();
    expect(list.items, isEmpty);
    expect(list.total, 0);
  });

  test('竞价机会日期：升序列表与 latest_date', () async {
    final adapter = StubAdapter((options) async {
      expect(
        options.path,
        '/api/a-share/special-data/auction-opportunity-dates',
      );
      expect(options.queryParameters, isEmpty);
      return jsonBody(
        okData({
          'timestamp': 1791957420098,
          'source_updated_at': 1791893766000,
          'dates': ['2025-10-13', '2026-10-13'],
          'latest_date': '2026-10-13',
        }),
      );
    });
    final dates = await specialClient(adapter).fetchAuctionOpportunityDates();
    expect(dates.dates, ['2025-10-13', '2026-10-13']);
    expect(dates.latestDate, '2026-10-13');
    expect(dates.latest, DateTime(2026, 10, 13));
  });
}
