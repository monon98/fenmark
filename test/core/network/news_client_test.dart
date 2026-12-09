import 'dart:convert';

import 'package:dio/dio.dart';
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

void main() {
  test('快讯增量：透传 tag_id/seq/create_time_ms 并解析 items', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/news/flash/refresh');
      expect(options.queryParameters['tag_id'], '21103');
      expect(options.queryParameters['seq'], '9001');
      expect(options.queryParameters['create_time_ms'], '1760000000000');
      return ResponseBody.fromString(
        jsonEncode(
          _ok({
            'items': [
              {
                'id': 'f9',
                'seq': '9002',
                'title': '新快讯',
                'encoded_url': 'https://x/abc.shtml',
              },
            ],
          }),
        ),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });
    final items = await _client(adapter)
        .refreshFlash(seq: '9001', createTimeMs: 1760000000000);
    expect(items.single.seq, '9002');
    expect(items.single.title, '新快讯');
  });

  test('成分股：解析 thscode/ticker/name，跳过空代码', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share-index/constituents/ths-stock-list');
      expect(options.queryParameters['thscode'], '000300.SH');
      return ResponseBody.fromString(
        jsonEncode(
          _ok({
            'timestamp': 1,
            'item': [
              {'thscode': '601689.SH', 'ticker': '601689', 'name': '拓普集团'},
              {'thscode': '', 'ticker': 'x', 'name': '坏数据'},
              {'thscode': '000001.SZ', 'ticker': '000001', 'name': '平安银行'},
            ],
          }),
        ),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });
    final items = await _client(adapter).fetchIndexConstituents('000300.SH');
    expect(items.length, 2);
    expect(items.first.name, '拓普集团');
    expect(items.last.thscode, '000001.SZ');
  });

  test('热门话题：不传 tab_id，解析 items 与缺省字段', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/news/topic/hot-list');
      expect(options.queryParameters.containsKey('tab_id'), isFalse);
      return ResponseBody.fromString(
        jsonEncode(
          _ok({
            'items': [
              {
                'id': '5033',
                'title': '一文看懂新央企',
                'url': 'https://news.10jqka.com.cn/x',
                'type': 'DEEP_TOPIC',
                'propagation_chain': '重组->估值修复',
                'pin_label': '重点',
                'important_flag': 1,
                'source_created_at': '2026-12-04 10:43:34',
              },
              {'id': '1', 'title': '无链接'},
            ],
            'has_more': false,
          }),
        ),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });
    final page = await _client(adapter).fetchHotTopics();
    final items = page.articles;
    expect(items.length, 2);
    expect(items.first.title, '一文看懂新央企');
    expect(items.first.propagationChain, '重组->估值修复');
    expect(items.first.important, isTrue);
    expect(items.last.url, '');
    expect(items.last.important, isFalse);
    expect(page.hasMore, isFalse);
    expect(page.nextCursor, isNull);
  });

  test('正文：WEB 失败后依次回退 PC', () async {
    final seen = <String>[];
    final adapter = StubAdapter((options) async {
      final clientType = options.queryParameters['client_type'] as String;
      seen.add(clientType);
      final payload = clientType == 'PC'
          ? _ok({'title': '正文标题', 'content': '<p>第一段</p>'})
          : <String, Object?>{
              'code': 1002,
              'message': 'Invalid parameter format',
            };
      return ResponseBody.fromString(
        jsonEncode(payload),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });
    final detail = await _client(adapter)
        .fetchArticleDetailWithFallback('d99f04512552460424c');
    expect(seen, ['WEB', 'PC']);
    expect(detail.title, '正文标题');
  });

  test('公告列表：透传 thscode/ctime/classify/limit 并解析分页与分类', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/news/notice/list');
      expect(options.queryParameters['thscode'], '300033.SZ');
      expect(options.queryParameters['ctime'], '0');
      expect(options.queryParameters['classify'], 'eq-f1001');
      expect(options.queryParameters['limit'], '20');
      return ResponseBody.fromString(
        jsonEncode(
          _ok({
            'items': [
              {
                'seq': '60233885',
                'title': '同花顺：2026年三季度报告',
                'date': '2026-10-23',
                'guid': 'g1',
                'pc_url': 'http://x/60233885.shtml',
              },
            ],
            'total': 1041,
            'is_classify': true,
            'types': [
              {'name': '全部', 'value': 'all', 'stat': 1041},
              {'name': '业绩', 'value': 'eq-f1001', 'stat': 5},
            ],
            'next_ctime': 'D2',
          }),
        ),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });
    final page = await _client(adapter)
        .fetchStockNotices('300033.SZ', classify: 'eq-f1001');
    expect(page.items.single.seq, '60233885');
    expect(page.items.single.date, '2026-10-23');
    expect(page.types.last.value, 'eq-f1001');
    expect(page.total, 1041);
    expect(page.nextCtime, 'D2');
    expect(page.hasMore, isTrue);
  });
}
