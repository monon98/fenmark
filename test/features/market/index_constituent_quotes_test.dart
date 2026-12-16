import 'package:dio/dio.dart';
import 'package:fenmark/core/di/providers.dart';
import 'package:fenmark/core/models/instrument.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/core/models/valuation.dart';
import 'package:fenmark/core/network/hithink_client.dart';
import 'package:fenmark/core/storage/app_database.dart';
import 'package:fenmark/features/market/application/index_constituents_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeClient extends HithinkFinanceClient {
  _FakeClient() : super(dio: Dio());

  int constituentCalls = 0;
  int quoteCalls = 0;

  @override
  Future<List<Instrument>> fetchIndexConstituents(String indexCode) async {
    constituentCalls++;
    return const <Instrument>[
      Instrument(
        thscode: '600519.SH',
        name: '贵州茅台',
        assetType: AssetType.stock,
      ),
      Instrument(
        thscode: '000001.SZ',
        name: '平安银行',
        assetType: AssetType.stock,
      ),
    ];
  }

  @override
  Future<List<Quote>> fetchQuotes(List<String> thscodes) async {
    quoteCalls++;
    return <Quote>[
      for (final code in thscodes)
        Quote(thscode: code, lastPrice: 100, prevPrice: 99),
    ];
  }

  @override
  Future<Map<String, Valuation>> fetchValuations(List<String> thscodes) async =>
      const <String, Valuation>{};
}

class _RefreshClient extends HithinkFinanceClient {
  _RefreshClient() : super(dio: Dio());

  int quoteCalls = 0;
  int price = 100;
  bool fail = false;

  @override
  Future<List<Instrument>> fetchIndexConstituents(String indexCode) async {
    return const <Instrument>[
      Instrument(
        thscode: '600519.SH',
        name: '贵州茅台',
        assetType: AssetType.stock,
      ),
    ];
  }

  @override
  Future<List<Quote>> fetchQuotes(List<String> thscodes) async {
    quoteCalls++;
    if (fail) {
      throw StateError('quote failed');
    }
    final value = price++;
    return <Quote>[
      for (final code in thscodes)
        Quote(
          thscode: code,
          lastPrice: value.toDouble(),
          prevPrice: (value - 1).toDouble(),
        ),
    ];
  }

  @override
  Future<Map<String, Valuation>> fetchValuations(List<String> thscodes) async =>
      const <String, Valuation>{};
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  test('成分股快照第二次读取命中 quotes 缓存，不再请求远端', () async {
    final client = _FakeClient();
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        hithinkClientProvider.overrideWithValue(client),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(database.close);

    final first = await container.read(
      indexConstituentQuotesProvider('000300.SH').future,
    );
    expect(first['600519.SH']?.lastPrice, 100);
    expect(client.quoteCalls, 1);

    final second = await container.read(
      indexConstituentQuotesProvider('000300.SH').future,
    );
    expect(second.length, 2);
    expect(client.quoteCalls, 1, reason: '收盘后/盘中 TTL 内应命中缓存');
  });

  test('成分股行情刷新强制绕过缓存，失败保留旧行情', () async {
    final client = _RefreshClient();
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        hithinkClientProvider.overrideWithValue(client),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(database.close);

    final provider = indexConstituentQuotesProvider('000300.SH');
    final sub = container.listen(provider, (_, _) {});
    addTearDown(sub.close);

    final first = await container.read(provider.future);
    expect(first['600519.SH']!.lastPrice, 100);
    expect(client.quoteCalls, 1);

    await container.read(provider.notifier).refreshQuotes();
    expect(container.read(provider).valueOrNull!['600519.SH']!.lastPrice, 101);
    expect(client.quoteCalls, 2);

    client.fail = true;
    await container.read(provider.notifier).refreshQuotes();
    expect(container.read(provider).valueOrNull!['600519.SH']!.lastPrice, 101);
    expect(client.quoteCalls, 3);
  });
}
