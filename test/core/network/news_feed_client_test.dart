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

ResponseBody _json(Object? payload) => ResponseBody.fromString(
  jsonEncode(payload),
  200,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

void main() {
  test('热门话题：单流透传 cursor/limit，不传 tab_id', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/news/topic/hot-list');
      expect(options.queryParameters.containsKey('tab_id'), isFalse);
      expect(options.queryParameters['cursor'], 'c1');
      expect(options.queryParameters['limit'], '10');
      return _json(
        _ok({
          'items': [
            {'id': 'a', 'title': '新闻', 'url': 'https://x/1.shtml'},
          ],
          'next_cursor': 'c2',
          'has_more': true,
        }),
      );
    });
    final page = await _client(adapter).fetchHotTopics(cursor: 'c1');
    expect(page.articles.single.title, '新闻');
    expect(page.nextCursor, 'c2');
    expect(page.hasMore, isTrue);
  });

  test('热门话题：仅重要透传 important_only=true', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/news/topic/hot-list');
      expect(options.queryParameters['important_only'], 'true');
      return _json(_ok({'items': const <Object?>[], 'has_more': false}));
    });
    final page = await _client(adapter).fetchHotTopics(importantOnly: true);
    expect(page.articles, isEmpty);
  });

  test('资讯正文：带 client_type/encoded_seq，正文是 HTML', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/news/article/detail');
      expect(options.queryParameters['client_type'], 'WEB');
      expect(options.queryParameters['encoded_seq'], 'd99f0451');
      return _json(
        _ok({
          'title': '正文标题',
          'author': '作者',
          'content': '<p>第一段</p><p>第二段</p>',
          'source': '同花顺',
          'publish_time_ms': 1760000000000,
        }),
      );
    });
    final detail = await _client(adapter).fetchArticleDetail('d99f0451');
    expect(detail.title, '正文标题');
    expect(detail.paragraphs, ['第一段', '第二段']);
  });

  test('快讯：首屏 seq=0，翻页透传 seq 与 tag_id', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/news/flash/list');
      expect(options.queryParameters['tag_id'], '21103');
      expect(options.queryParameters['seq'], '0');
      return _json(
        _ok({
          'items': [
            {'id': 'f1', 'seq': '9', 'title': '快讯一'},
            {'id': 'f2', 'seq': '8', 'title': '快讯二'},
          ],
        }),
      );
    });
    final items = await _client(adapter).fetchFlashList();
    expect(items.length, 2);
    expect(items.first.title, '快讯一');
  });

  test('个股新闻：首屏 offset=first，返回下一页 offset', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/news/stock/timeline-list');
      expect(options.queryParameters['thscode'], '600519.SH');
      expect(options.queryParameters['offset'], 'first');
      expect(options.queryParameters['size'], '20');
      return _json(
        _ok({
          'items': [
            {'id': 'n1', 'title': '个股新闻', 'jump_url': 'https://x/c1.shtml'},
          ],
          'has_more': true,
          'offset': '2',
        }),
      );
    });
    final page = await _client(adapter).fetchStockTimeline('600519.SH');
    expect(page.items.single.title, '个股新闻');
    expect(page.hasMore, isTrue);
    expect(page.nextOffset, '2');
  });
}
