import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fin_pulse/core/models/instrument.dart';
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
  test('指数目录：默认概念板块 tag，解析 thscode/name，跳过空代码', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share-index/catalog/ths-index-list');
      // 目录接口用 tag 选板块、不分页：只传 tag，不传 limit/offset/type。
      expect(options.queryParameters, {'tag': 'cn_concept'});
      return ResponseBody.fromString(
        jsonEncode(
          _ok({
            'timestamp': '2026-12-05',
            'item': [
              {'thscode': '885525.TI', 'name': '白酒'},
              {'thscode': '', 'name': '空代码'},
              {'thscode': '885000.TI'},
            ],
          }),
        ),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });
    final items = await _client(adapter).fetchIndexCatalog();
    expect(items, hasLength(2));
    expect(items.first.thscode, '885525.TI');
    expect(items.first.name, '白酒');
    expect(items.first.assetType, AssetType.marketIndex);
    // 缺 name 时用代码兜底，避免列表出现空标题。
    expect(items.last.name, '885000.TI');
  });

  test('指数目录：显式板块透传 tag', () async {
    final adapter = StubAdapter((options) async {
      expect(options.queryParameters, {'tag': 'industry'});
      return ResponseBody.fromString(
        jsonEncode(
          _ok({
            'item': [
              {'thscode': '881101.TI', 'name': '种植业与林业'},
            ],
          }),
        ),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });
    final items = await _client(adapter).fetchIndexCatalog(tag: 'industry');
    expect(items.single.name, '种植业与林业');
  });
}
