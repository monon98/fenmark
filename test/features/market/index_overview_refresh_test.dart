import 'package:dio/dio.dart';
import 'package:fenmark/core/di/providers.dart';
import 'package:fenmark/core/models/instrument.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/core/network/hithink_client.dart';
import 'package:fenmark/core/storage/app_database.dart';
import 'package:fenmark/features/market/application/index_overview_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _IndexFakeClient extends HithinkFinanceClient {
  _IndexFakeClient() : super(dio: Dio());

  int catalogCalls = 0;
  int quoteCalls = 0;
  int price = 3600;
  bool failQuotes = false;

  @override
  Future<List<Instrument>> fetchIndexCatalog({
    String tag = 'cn_concept',
  }) async {
    catalogCalls++;
    return const <Instrument>[
      Instrument(
        thscode: '000001.SH',
        name: '上证指数',
        assetType: AssetType.marketIndex,
      ),
    ];
  }

  @override
  Future<List<Quote>> fetchIndexQuotes(List<String> thscodes) async {
    quoteCalls++;
    if (failQuotes) {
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
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  test('指数总览自动刷新强制绕过快照缓存，失败保留旧行情', () async {
    final client = _IndexFakeClient();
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

    final provider = indexOverviewProvider(IndexBoard.industry);
    final sub = container.listen(provider, (_, _) {});
    addTearDown(sub.close);

    final first = await container.read(provider.future);
    expect(first.single.lastPrice, 3600);
    expect(client.quoteCalls, 1);

    // 30 秒 TTL 内再次普通读取会命中缓存；自动刷新必须绕过缓存拿到新快照。
    await container.read(provider.notifier).refreshQuotes();
    expect(container.read(provider).valueOrNull!.single.lastPrice, 3601);
    expect(client.quoteCalls, 2);

    client.failQuotes = true;
    await container.read(provider.notifier).refreshQuotes();
    expect(container.read(provider).valueOrNull!.single.lastPrice, 3601);
    expect(client.quoteCalls, 3);

    client.failQuotes = false;
    await container.read(provider.notifier).refresh();
    expect(container.read(provider).valueOrNull!.single.lastPrice, 3602);
    expect(client.catalogCalls, 2);
    expect(client.quoteCalls, 4);
  });
}
