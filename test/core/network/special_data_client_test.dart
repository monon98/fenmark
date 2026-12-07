import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fin_pulse/core/models/special_market.dart';
import 'package:fin_pulse/core/network/hithink_client.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/stub_adapter.dart';

Map<String, Object?> _ok(Object? data) => <String, Object?>{
  'code': 0,
  'message': 'ok',
  'request_id': 'req-test',
  'data': data,
};

HithinkFinanceClient _client(StubAdapter adapter) => HithinkFinanceClient(
  dio: Dio(BaseOptions(baseUrl: 'https://api.example.com'))
    ..httpClientAdapter = adapter,
);

ResponseBody _json(Object? data) => ResponseBody.fromString(
  jsonEncode(data),
  200,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

void main() {
  test('涨停统计：封板率、家数与连板层级', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/limit-up-statistics');
      return _json(
        _ok({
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
    final stats = await _client(adapter).fetchLimitUpStatistics();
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
      return _json(_ok({'trade_date': '2026-12-04'}));
    });
    final stats = await _client(adapter)
        .fetchLimitUpStatistics(date: DateTime(2026, 12, 4));
    expect(stats.tradeDate, '2026-12-04');
  });

  test('连板天梯：按二板→七板以上排序，空组被过滤', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/limit-up-ladder');
      return _json(
        _ok({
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
    final ladder = await _client(adapter).fetchLimitUpLadder();
    expect(ladder.dates, ['2026-12-05', '2026-12-04']);
    final day = ladder.days.single;
    expect(day.nonEmptyBoards.map((e) => e.key), ['two_board', 'three_board']);
    expect(day.nonEmptyBoards.first.value.single.name, '平安银行');
  });

  test('龙虎榜：board_type 透传，概念与买卖额解析', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/dragon-tiger-list');
      expect(options.queryParameters, {'board_type': 'all'});
      return _json(
        _ok({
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
    final list = await _client(adapter).fetchDragonTigerList();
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
      return _json(
        _ok({
          'trade_date': '2026-12-04',
          'board_type': 'org',
          'stock_items': <Object?>[],
        }),
      );
    });
    final list = await _client(adapter).fetchDragonTigerList(
      boardType: 'org',
      date: DateTime(2026, 12, 4, 12, 30),
    );
    expect(list.tradeDate, '2026-12-04');
    expect(list.isEmpty, isTrue);
  });

  test('热股榜：排名趋势与热度', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/hot-stock-list');
      return _json(
        _ok({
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
    final items = await _client(adapter).fetchHotStocks();
    expect(items.single.rank, 1);
    expect(items.single.heat, 482731);
    expect(items.single.rankTrend, 'up');
    expect(items.single.rankChange, 2);
  });

  test('异动监控：state/page/size 透传与分页解析', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/abnormal-monitor-list');
      expect(options.queryParameters, {
        'state': 'history',
        'page': '2',
        'size': '10',
      });
      return _json(
        _ok({
          'item': [
            {
              'thscode': '300750.SZ',
              'name': '宁德时代',
              'start_date_ms': 1764000000000,
              'end_date_ms': 1764604800000,
              'monitor_type': 1,
              'monitor_label': '严重异动',
            },
          ],
          'pagination': {'page': 2, 'size': 10, 'total': 7, 'has_next': false},
        }),
      );
    });
    final page = await _client(
      adapter,
    ).fetchAbnormalMonitor(state: AbnMonitorState.history, page: 2, size: 10);
    expect(page.items.single.monitorLabel, '严重异动');
    expect(page.items.single.startDateMs, 1764000000000);
    expect(page.total, 7);
    expect(page.hasNext, isFalse);
  });

  test('日期区间异动解读：区间参数与截断标记', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/news/anomaly/analysis');
      expect(options.queryParameters, {
        'begin_date': '2026-12-01',
        'end_date': '2026-12-03',
      });
      return _json(
        _ok({
          'items': [
            {
              'analysis_id': '22014442',
              'domain': 'A_SHARES',
              'analysis_content': '高位人气股调整，九阳股份早盘跌停。',
              'key_word_list': ['高位人气股调整', '通用设备板块下跌'],
              'tag_name': '跌停',
              'create_time': 1796088304447,
            },
          ],
          'was_truncated': true,
        }),
      );
    });

    final page = await _client(adapter).fetchAnomalyNews(
      begin: DateTime(2026, 12, 1),
      end: DateTime(2026, 12, 3),
    );
    expect(page.wasTruncated, isTrue);
    expect(page.items.single.tagName, '跌停');
    expect(page.items.single.keyWords, hasLength(2));
    expect(page.items.single.createTimeMs, 1796088304447);
  });

  test('新股日历：market/status 必填透传，缺失字段容错', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/ipo/calendar-list');
      expect(options.queryParameters, {'market': 'bj', 'status': 'upcoming'});
      return _json(
        _ok({
          'item': [
            {
              'thscode': '920001.BJ',
              'ticker': '920001',
              'name': '示例股份',
              'subscription_code': '920001',
              'subscription_date': '2026-12-08',
              'listing_date': null,
              'issue_price': null,
            },
          ],
        }),
      );
    });
    final items = await _client(adapter)
        .fetchIpoCalendar(market: 'bj', status: 'upcoming');
    expect(items.single.name, '示例股份');
    expect(items.single.listingDate, isNull);
    expect(items.single.issuePrice, isNull);
  });

  test('港股新股：认购日历保留招股价文本、入场费与代码为空', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/hk-share/ipo/calendar-list');
      expect(options.queryParameters, {'status': 'subscribable'});
      return _json(
        _ok({
          'status': 'subscribable',
          'item': [
            {
              'issue_code': 'HK6157',
              'thscode': null,
              'name': '瘦西湖文旅',
              'listing_date': null,
              'issue_price': null,
              'currency': 'HKD',
              'subscription_end_date': '2026-10-20',
              'entry_fee': 5121.14,
              'issue_price_text': '3.92-5.07',
            },
          ],
        }),
      );
    });
    final items = await _client(adapter).fetchHkIpoCalendar('subscribable');
    expect(items.single.issueCode, 'HK6157');
    expect(items.single.thscode, isNull);
    expect(items.single.name, '瘦西湖文旅');
    expect(items.single.issuePriceText, '3.92-5.07');
    expect(items.single.entryFee, 5121.14);
    expect(items.single.subscriptionEndDate, '2026-10-20');
  });

  test('港股新股：递表分页 has_next 与发行详情价格区间', () async {
    final adapter = StubAdapter((options) async {
      if (options.path == '/api/hk-share/ipo/application-list') {
        expect(options.queryParameters, {'page': '2'});
        return _json(
          _ok({
            'item': [
              {
                'company_name': 'Pinnacle Marine Holdings Ltd',
                'application_date': '2026-10-08',
              },
            ],
            'pagination': {
              'page': 2,
              'size': 50,
              'total': null,
              'has_next': true,
            },
          }),
        );
      }
      expect(options.path, '/api/hk-share/ipo/issue-detail');
      expect(options.queryParameters, {'issue_code': 'HK2636'});
      return _json(
        _ok({
          'issue_code': 'HK2636',
          'currency': 'HKD',
          'issue_price_range': {'lower': 35.3, 'upper': 38.8},
          'lot_size': 100,
          'entry_fee': 3919.13,
        }),
      );
    });
    final client = _client(adapter);
    final page = await client.fetchHkIpoApplications(page: 2);
    expect(page.page, 2);
    expect(page.size, 50);
    expect(page.total, isNull);
    expect(page.hasNext, isTrue);
    expect(page.items.single.companyName, contains('Pinnacle'));

    final detail = await client.fetchHkIpoIssueDetail('HK2636');
    expect(detail.issueCode, 'HK2636');
    expect(detail.issuePriceLower, 35.3);
    expect(detail.issuePriceUpper, 38.8);
    expect(detail.lotSize, 100);
    expect(detail.entryFee, 3919.13);
  });

  test('集合竞价：按 100 个代码分片请求', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/auction/snapshot');
      expect(options.queryParameters['stage'], 'final');
      final codes = (options.queryParameters['thscodes'] as String).split(',');
      expect(codes.length, lessThanOrEqualTo(100));
      return _json(
        _ok({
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
    final quotes = await _client(adapter).fetchAuctionSnapshots([
      for (var i = 0; i < 150; i++) '600${i.toString().padLeft(3, '0')}.SH',
    ]);
    expect(quotes.items, hasLength(2));
    expect(quotes.items.first.auctionPct, closeTo(0.33, 1e-9));
    expect(quotes.items.first.auctionUnmatched, -12000);
    expect(quotes.phase, isEmpty);
  });

  test('龙虎榜：游资榜解析 hot_money_items', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/dragon-tiger-list');
      expect(options.queryParameters['board_type'], 'hot_money');
      return _json(
        _ok({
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
    final list = await _client(adapter)
        .fetchDragonTigerList(boardType: 'hot_money');
    expect(list.hotMoneyItems.single.name, '章盟主');
    expect(list.hotMoneyItems.single.buying, 12300000);
    final row = list.hotMoneyItems.single.rows.single;
    expect(row.orgNetValue, 5000000);
    expect(row.orgBuyNum, 2);
    expect(row.hotMoneyItemNetValue, 3000000);
    expect(row.hotMoneyItemNetRate, 0.0375);
  });

  test('热榜：飙升榜/热股榜 period+limit，历史榜 date 透传', () async {
    final requests = <Uri>[];
    final adapter = StubAdapter((options) async {
      requests.add(options.uri);
      if (options.path.endsWith('hot-stock-list-history')) {
        return _json(
          _ok({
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
      return _json(
        _ok({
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
    final client = _client(adapter);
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
      return _json(
        _ok({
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
    final client = _client(adapter);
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
      return _json(
        _ok({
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

    final trend = await _client(adapter).fetchHotStockRankTrend(
      '300034.SZ',
      start: DateTime(2026, 6, 21),
      end: DateTime(2026, 7, 1),
    );
    expect(trend.points, hasLength(2));
    expect(trend.points.first.rank, 1740);
    expect(trend.latestRank, 88);
    expect(trend.startDateMs, 1781971200000);
  });

  test('个股异动解读：按股票批量查询并解析标签与关键词', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/anomaly-analysis-stock');
      expect(options.queryParameters['thscodes'], '600519.SH,000001.SZ');
      return _json(
        _ok({
          'timestamp': 1786000000000,
          'item': [
            {
              'stock_name': '贵州茅台',
              'analysis_content': '白酒板块走强带动股价异动。',
              'keyword_list': ['白酒', '消费'],
              'thscode': '600519.SH',
              'tag_name': '大涨',
            },
            {
              'stock_name': '平安银行',
              'analysis_content': '银行股盘中快速拉升。',
              'keyword_list': <String>[],
              'thscode': '000001.SZ',
              'tag_name': '快速拉升',
            },
          ],
        }),
      );
    });

    final items = await _client(adapter)
        .fetchAnomalyAnalysisStock(['600519.SH', '000001.SZ']);
    expect(items, hasLength(2));
    expect(items.first.stockName, '贵州茅台');
    expect(items.first.tagName, '大涨');
    expect(items.first.keywordList, ['白酒', '消费']);
    expect(items.first.analysisContent, contains('白酒板块'));
    expect(items.last.keywordList, isEmpty);
  });

  test('个股异动解读：批量接口按 50 个代码分片', () async {
    final calls = <String>[];
    final adapter = StubAdapter((options) async {
      calls.add(options.queryParameters['thscodes']!);
      return _json(_ok({'timestamp': 1, 'item': []}));
    });
    final codes = [for (var i = 0; i < 51; i++) '60000$i.SH'];

    final items = await _client(adapter).fetchAnomalyAnalysisStock(codes);
    expect(items, isEmpty);
    expect(calls, hasLength(2));
    expect(calls.first.split(','), hasLength(50));
    expect(calls.last, '6000050.SH');
  });

  test('个股异动解读：列表接口透传 tag_codes', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/anomaly-analysis-list');
      expect(options.queryParameters['tag_codes'], 'LIMIT_UP,SHARP_FALL');
      return _json(
        _ok({
          'timestamp': 1786000000000,
          'item': [
            {
              'stock_name': '贵州茅台',
              'analysis_content': '涨停开板后回封。',
              'keyword_list': ['白酒'],
              'thscode': '600519.SH',
              'tag_name': '涨停',
            },
          ],
        }),
      );
    });

    final data = await _client(adapter)
        .fetchAnomalyAnalysisList(tagCodes: ['LIMIT_UP', 'SHARP_FALL']);
    expect(data.timestamp, 1786000000000);
    expect(data.items.single.tagName, '涨停');
  });

  test('个股异动解读：列表接口不传 tag_codes 时不带查询参数', () async {
    final adapter = StubAdapter((options) async {
      expect(options.queryParameters.containsKey('tag_codes'), isFalse);
      return _json(_ok({'timestamp': 1, 'item': []}));
    });

    final data = await _client(adapter).fetchAnomalyAnalysisList();
    expect(data.isEmpty, isTrue);
  });

  test('竞价基准：date 透传与标签解析', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/auction/short-term-benchmark');
      expect(options.queryParameters['date'], '2026-12-05');
      return _json(
        _ok({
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
    final benchmark = await _client(adapter)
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
      return _json(
        _ok({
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
    final list = await _client(adapter).fetchAuctionOpportunities(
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
      return _json(
        _ok({
          'timestamp': 1791957420099,
          'trade_date': '2026-12-04',
          'mode': 'history',
          'item': const <Object?>[],
          'pagination': {'page': 1, 'size': 20, 'total': 0, 'has_next': false},
        }),
      );
    });
    final list = await _client(adapter).fetchAuctionOpportunities();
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
      return _json(
        _ok({
          'timestamp': 1791957420098,
          'source_updated_at': 1791893766000,
          'dates': ['2025-10-13', '2026-10-13'],
          'latest_date': '2026-10-13',
        }),
      );
    });
    final dates = await _client(adapter).fetchAuctionOpportunityDates();
    expect(dates.dates, ['2025-10-13', '2026-10-13']);
    expect(dates.latestDate, '2026-10-13');
    expect(dates.latest, DateTime(2026, 10, 13));
  });
}
