import 'package:fin_pulse/core/models/special_market.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/special_data_client_support.dart';

void main() {
  test('异动监控：state/page/size 透传与分页解析', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/abnormal-monitor-list');
      expect(options.queryParameters, {
        'state': 'history',
        'page': '2',
        'size': '10',
      });
      return jsonBody(
        okData({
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
    final page = await specialClient(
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
      return jsonBody(
        okData({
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

    final page = await specialClient(adapter).fetchAnomalyNews(
      begin: DateTime(2026, 12, 1),
      end: DateTime(2026, 12, 3),
    );
    expect(page.wasTruncated, isTrue);
    expect(page.items.single.tagName, '跌停');
    expect(page.items.single.keyWords, hasLength(2));
    expect(page.items.single.createTimeMs, 1796088304447);
  });

  test('个股异动解读：按股票批量查询并解析标签与关键词', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/anomaly-analysis-stock');
      expect(options.queryParameters['thscodes'], '600519.SH,000001.SZ');
      return jsonBody(
        okData({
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

    final items = await specialClient(adapter)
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
      return jsonBody(okData({'timestamp': 1, 'item': []}));
    });
    final codes = [for (var i = 0; i < 51; i++) '60000$i.SH'];

    final items = await specialClient(adapter).fetchAnomalyAnalysisStock(codes);
    expect(items, isEmpty);
    expect(calls, hasLength(2));
    expect(calls.first.split(','), hasLength(50));
    expect(calls.last, '6000050.SH');
  });

  test('个股异动解读：列表接口透传 tag_codes', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/anomaly-analysis-list');
      expect(options.queryParameters['tag_codes'], 'LIMIT_UP,SHARP_FALL');
      return jsonBody(
        okData({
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

    final data = await specialClient(adapter)
        .fetchAnomalyAnalysisList(tagCodes: ['LIMIT_UP', 'SHARP_FALL']);
    expect(data.timestamp, 1786000000000);
    expect(data.items.single.tagName, '涨停');
  });

  test('个股异动解读：列表接口不传 tag_codes 时不带查询参数', () async {
    final adapter = StubAdapter((options) async {
      expect(options.queryParameters.containsKey('tag_codes'), isFalse);
      return jsonBody(okData({'timestamp': 1, 'item': []}));
    });

    final data = await specialClient(adapter).fetchAnomalyAnalysisList();
    expect(data.isEmpty, isTrue);
  });
}
