import 'package:flutter_test/flutter_test.dart';

import '../../support/special_data_client_support.dart';

void main() {
  test('涨停统计：封板率、家数与连板层级', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/limit-up-statistics');
      return jsonBody(
        okData({
          'trade_date': '2026-12-05',
          'seal_rate': 0.578,
          'open_stock_count': 27,
          'limit_up_stock_count': 37,
          'touched_limit_up_stock_count': 64,
          'page_boards': [
            {
              'board_level': 'two_board',
              'stock_count': 6,
              'promotion_rate': 0.3,
            },
          ],
        }),
      );
    });
    final stats = await specialClient(adapter).fetchLimitUpStatistics();
    expect(stats.tradeDate, '2026-12-05');
    expect(stats.sealRate, closeTo(0.578, 1e-9));
    expect(stats.limitUpStockCount, 37);
    expect(stats.touchedLimitUpStockCount, 64);
    expect(stats.pageBoards.single.label, '二板');
    expect(stats.pageBoards.single.promotionRate, closeTo(0.3, 1e-9));
  });

  test('涨停统计：显式 date 参数按 yyyy-MM-dd 透传', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/limit-up-statistics');
      expect(options.queryParameters, {'date': '2026-12-04'});
      return jsonBody(okData({'trade_date': '2026-12-04'}));
    });
    final stats = await specialClient(adapter)
        .fetchLimitUpStatistics(date: DateTime(2026, 12, 4));
    expect(stats.tradeDate, '2026-12-04');
  });

  test('连板天梯：按二板→七板以上排序，空组被过滤', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/limit-up-ladder');
      return jsonBody(
        okData({
          'window': {
            'length': 30,
            'date_list': ['2026-12-05', '2026-12-04'],
          },
          'item': [
            {
              'date': '2026-12-05',
              'boards': {
                'three_board': [
                  {'thscode': '600000.SH', 'name': '浦发银行', 'board_num': 3},
                ],
                'two_board': [
                  {'thscode': '000001.SZ', 'name': '平安银行', 'board_num': 2},
                ],
                'seven_over': [],
              },
            },
          ],
        }),
      );
    });
    final ladder = await specialClient(adapter).fetchLimitUpLadder();
    expect(ladder.dates, ['2026-12-05', '2026-12-04']);
    final day = ladder.days.single;
    expect(day.nonEmptyBoards.map((e) => e.key), ['two_board', 'three_board']);
    expect(day.nonEmptyBoards.first.value.single.name, '平安银行');
  });
}
