import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fin_pulse/core/models/instrument.dart';
import 'package:fin_pulse/core/models/quote.dart';
import 'package:fin_pulse/core/network/hithink_client.dart';
import 'package:fin_pulse/features/fund/application/fund_providers.dart';
import 'package:fin_pulse/features/fund/data/fund_universe_repository.dart';
import 'package:fin_pulse/features/fund/presentation/fund_ranking_page.dart';
import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/stub_adapter.dart';

Map<String, Object?> _ok(Object? data) => <String, Object?>{
  'code': 0,
  'message': 'ok',
  'request_id': 'req-test',
  'data': data,
};

ResponseBody _json(Object body) => ResponseBody.fromString(
  jsonEncode(body),
  200,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

HithinkFinanceClient _client(StubAdapter adapter) => HithinkFinanceClient(
  dio: Dio(BaseOptions(baseUrl: 'https://api.example.com'))
    ..httpClientAdapter = adapter,
);

Map<String, Object?> _instrument(
  String thscode,
  String name,
  String assetType,
) => {
  'thscode': thscode,
  'ticker': thscode.split('.').first,
  'name': name,
  'asset_type': assetType,
};

void main() {
  test('代码表分页：解析 name/asset_type，空代码跳过', () async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/meta/tickers/list');
      expect(options.queryParameters['limit'], 2);
      expect(options.queryParameters['offset'], 0);
      return _json(
        _ok({
          'item': [
            _instrument('510300.SH', '沪深300ETF', 'fund-etf'),
            {'thscode': '', 'name': '坏数据'},
          ],
        }),
      );
    });
    final items = await _client(adapter).fetchTickerList(limit: 2);
    expect(items.length, 1);
    expect(items.single.assetType, AssetType.fund);
    expect(items.single.name, '沪深300ETF');
  });

  test('基金快照批量：每 100 个一次请求，结果合并', () async {
    final requests = <List<String>>[];
    final adapter = StubAdapter((options) async {
      final codes = (options.queryParameters['thscode'] as String).split(',');
      requests.add(codes);
      return _json(
        _ok({
          'item': [
            for (final code in codes)
              {
                'thscode': code,
                'last_price': 1.0,
                'price_change_ratio_pct': 1.0,
              },
          ],
        }),
      );
    });
    final codes = [for (var i = 0; i < 150; i++) '${(510000 + i)}.SH'];
    final quotes = await _client(adapter).fetchFundSnapshots(codes);
    expect(requests.length, 2);
    expect(requests.first.length, 100);
    expect(requests.last.length, 50);
    expect(quotes.length, 150);
  });

  test('场内基金仓库：翻页到短页为止，只保留基金并缓存', () async {
    var calls = 0;
    final adapter = StubAdapter((options) async {
      calls++;
      final offset = options.queryParameters['offset'];
      if (offset == 0) {
        return _json(
          _ok({
            'item': [
              _instrument('510300.SH', '沪深300ETF', 'fund-etf'),
              _instrument('600519.SH', '贵州茅台', 'a-share'),
            ],
          }),
        );
      }
      return _json(
        _ok({
          'item': [_instrument('161725.SZ', '白酒LOF', 'fund-lof')],
        }),
      );
    });
    final repo = FundUniverseRepository(client: _client(adapter), pageSize: 2);
    final funds = await repo.tradedFunds();
    expect(funds.map((f) => f.thscode), ['510300.SH', '161725.SZ']);
    expect(calls, 2);
    // 二次调用命中缓存，不再请求。
    await repo.tradedFunds();
    expect(calls, 2);
  });

  testWidgets('排行页：涨幅榜在前，切到跌幅榜后顺序反转', (tester) async {
    final entries = [
      FundRankEntry(
        fund: const Instrument(
          thscode: '510300.SH',
          name: '沪深300ETF',
          assetType: AssetType.fund,
        ),
        quote: const Quote(
          thscode: '510300.SH',
          lastPrice: 4.0,
          priceChangeRatioPct: 2.0,
        ),
      ),
      FundRankEntry(
        fund: const Instrument(
          thscode: '159915.SZ',
          name: '创业板ETF',
          assetType: AssetType.fund,
        ),
        quote: const Quote(
          thscode: '159915.SZ',
          lastPrice: 2.0,
          priceChangeRatioPct: -1.0,
        ),
      ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [fundRankingProvider.overrideWith((ref) async => entries)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const FundRankingPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final topName = tester.getTopLeft(find.text('沪深300ETF')).dy;
    final bottomName = tester.getTopLeft(find.text('创业板ETF')).dy;
    expect(topName, lessThan(bottomName));
    await tester.tap(find.text('跌幅榜'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('创业板ETF')).dy,
      lessThan(tester.getTopLeft(find.text('沪深300ETF')).dy),
    );
  });
}
