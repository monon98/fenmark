import 'package:flutter_test/flutter_test.dart';

import '../../support/special_data_client_support.dart';

void main() {
  test('龙虎榜：board_type 透传，概念与买卖额解析', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/dragon-tiger-list');
      expect(options.queryParameters, {'board_type': 'all'});
      return jsonBody(
        okData({
          'trade_date': '2026-12-05',
          'board_type': 'all',
          'stock_count': 76,
          'stock_items': [
            {
              'thscode': '600519.SH',
              'name': '贵州茅台',
              'change': 0.1,
              'net_value': 123456789.0,
              'buy_value': 200000000.0,
              'sell_value': 76543211.0,
              'hot_rank': 3,
              'limit_reason': '日涨幅偏离值达 7%',
              'concept_list': [
                {'name': '白酒'},
                {'name': '消费'},
              ],
            },
          ],
        }),
      );
    });
    final list = await specialClient(adapter).fetchDragonTigerList();
    expect(list.stockCount, 76);
    final stock = list.stocks.single;
    expect(stock.name, '贵州茅台');
    expect(stock.change, closeTo(0.1, 1e-9));
    expect(stock.concepts, ['白酒', '消费']);
    expect(stock.hotRank, 3);
    expect(stock.netValue, closeTo(123456789, 1e-3));
  });

  test('龙虎榜：显式 date 按 yyyy-MM-dd 透传', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/dragon-tiger-list');
      expect(options.queryParameters, {
        'board_type': 'org',
        'date': '2026-12-04',
      });
      return jsonBody(
        okData({
          'trade_date': '2026-12-04',
          'board_type': 'org',
          'stock_items': <Object?>[],
        }),
      );
    });
    final list = await specialClient(adapter).fetchDragonTigerList(
      boardType: 'org',
      date: DateTime(2026, 12, 4, 12, 30),
    );
    expect(list.tradeDate, '2026-12-04');
    expect(list.isEmpty, isTrue);
  });

  test('龙虎榜：游资榜解析 hot_money_items', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/dragon-tiger-list');
      expect(options.queryParameters['board_type'], 'hot_money');
      return jsonBody(
        okData({
          'trade_date': '2026-12-05',
          'board_type': 'hot_money',
          'hot_money_items': [
            {
              'name': '章盟主',
              'buying': 12300000,
              'rows': [
                {
                  'thscode': '600519.SH',
                  'name': '贵州茅台',
                  'net_value': 8000000,
                  'org_net_value': 5000000,
                  'org_buy_num': 2,
                  'hot_money_item_net_value': 3000000,
                  'hot_money_item_net_rate': 0.0375,
                },
              ],
            },
          ],
        }),
      );
    });
    final list = await specialClient(adapter)
        .fetchDragonTigerList(boardType: 'hot_money');
    expect(list.hotMoneyItems.single.name, '章盟主');
    expect(list.hotMoneyItems.single.buying, 12300000);
    final row = list.hotMoneyItems.single.rows.single;
    expect(row.orgNetValue, 5000000);
    expect(row.orgBuyNum, 2);
    expect(row.hotMoneyItemNetValue, 3000000);
    expect(row.hotMoneyItemNetRate, 0.0375);
  });
}
