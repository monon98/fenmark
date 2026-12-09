import 'package:fin_pulse/core/models/special_market.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/special_data_client_support.dart';

void main() {
  test('热股榜：排名趋势与热度', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/hot-stock-list');
      return jsonBody(
        okData({
          'item': [
            {
              'thscode': '600519.SH',
              'name': '贵州茅台',
              'rank': 1,
              'heat': '482731',
              'rank_change': 2,
              'rank_trend': 'up',
            },
          ],
        }),
      );
    });
    final items = await specialClient(adapter).fetchHotStocks();
    expect(items.single.rank, 1);
    expect(items.single.heat, 482731);
    expect(items.single.rankTrend, 'up');
    expect(items.single.rankChange, 2);
  });

  test('热榜：飙升榜/热股榜 period+limit，历史榜 date 透传', () async {
    final requests = <Uri>[];
    final adapter = StubAdapter((options) async {
      requests.add(options.uri);
      if (options.path.endsWith('hot-stock-list-history')) {
        return jsonBody(
          okData({
            'date': '2026-12-04',
            'item': [
              {
                'thscode': '600519.SH',
                'ticker': '600519',
                'name': '贵州茅台',
                'rank': 1,
              },
            ],
          }),
        );
      }
      return jsonBody(
        okData({
          'item': [
            {
              'thscode': '600519.SH',
              'name': '贵州茅台',
              'rank': 1,
              'heat': '482731',
              'rank_change': 2,
              'rank_trend': 'up',
            },
          ],
        }),
      );
    });
    final client = specialClient(adapter);
    final hot = await client.fetchHotStocks(
      period: HotListPeriod.hour,
      limit: 50,
    );
    final soar = await client.fetchSkyrocketList();
    final history = await client.fetchHotStockHistory(
      date: DateTime(2026, 12, 4),
    );
    expect(hot.single.heat, 482731);
    expect(soar.single.rank, 1);
    expect(history.date, '2026-12-04');
    expect(history.items.single.name, '贵州茅台');
    expect(requests[0].queryParameters['period'], 'hour');
    expect(requests[0].queryParameters['limit'], '50');
    expect(requests[2].queryParameters['date'], '2026-12-04');
  });

  test('热榜：默认 limit=100，热度带小数也能解析', () async {
    final requests = <Uri>[];
    final adapter = StubAdapter((options) async {
      requests.add(options.uri);
      return jsonBody(
        okData({
          'item': [
            {
              'thscode': '600519.SH',
              'name': '贵州茅台',
              'rank': 1,
              'heat': '1941909.0',
            },
          ],
        }),
      );
    });
    final client = specialClient(adapter);
    final hot = await client.fetchHotStocks();
    await client.fetchSkyrocketList();
    expect(hot.single.heat, 1941909);
    expect(requests[0].queryParameters['limit'], '100');
    expect(requests[1].queryParameters['limit'], '100');
  });

  test('个股排名走势：按自然日窗口查询，跳过无排名点位', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/hot-stock-rank-trend');
      expect(options.queryParameters['thscode'], '300034.SZ');
      expect(options.queryParameters['start_date'], '2026-06-21');
      expect(options.queryParameters['end_date'], '2026-07-01');
      return jsonBody(
        okData({
          'timestamp': 1781971200000,
          'item': [
            {
              'thscode': '300034.SZ',
              'ticker': '300034',
              'date': '2026-06-21',
              'date_ms': 1781971200000,
              'rank': 1740,
            },
            {
              'thscode': '300034.SZ',
              'ticker': '300034',
              'date': '2026-06-22',
              'date_ms': 1782057600000,
              'rank': null,
            },
            {
              'thscode': '300034.SZ',
              'ticker': '300034',
              'date': '2026-06-23',
              'date_ms': 1782144000000,
              'rank': 88,
            },
          ],
        }),
      );
    });

    final trend = await specialClient(adapter).fetchHotStockRankTrend(
      '300034.SZ',
      start: DateTime(2026, 6, 21),
      end: DateTime(2026, 7, 1),
    );
    expect(trend.points, hasLength(2));
    expect(trend.points.first.rank, 1740);
    expect(trend.latestRank, 88);
    expect(trend.startDateMs, 1781971200000);
  });
}
