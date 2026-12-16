import 'package:dio/dio.dart';
import 'package:fenmark/core/data/instrument_repository.dart';
import 'package:fenmark/core/data/quote_repository.dart';
import 'package:fenmark/core/di/providers.dart';
import 'package:fenmark/core/models/instrument.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/core/network/hithink_client.dart';
import 'package:fenmark/core/storage/app_database.dart';
import 'package:fenmark/features/stock_detail/application/stock_detail_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeQuoteRepository extends QuoteRepository {
  _FakeQuoteRepository()
    : super(
        client: HithinkFinanceClient(dio: Dio()),
        database: AppDatabase(
          factory: databaseFactoryFfi,
          path: inMemoryDatabasePath,
        ),
      );

  int price = 100;
  bool fail = false;
  final List<bool> forceFlags = [];

  @override
  Future<QuoteResult> loadQuotes(
    List<String> thscodes, {
    required Duration ttl,
    bool isIndex = false,
    bool forceRefresh = false,
  }) async {
    forceFlags.add(forceRefresh);
    if (fail) {
      throw StateError('network');
    }
    final value = price++;
    return QuoteResult(
      quotes: [
        Quote(
          thscode: thscodes.first,
          lastPrice: value.toDouble(),
          prevPrice: (value - 1).toDouble(),
        ),
      ],
    );
  }
}

class _EmptyInstrumentRepository extends InstrumentRepository {
  _EmptyInstrumentRepository()
    : super(
        client: HithinkFinanceClient(dio: Dio()),
        database: AppDatabase(
          factory: databaseFactoryFfi,
          path: inMemoryDatabasePath,
        ),
      );

  @override
  Future<Map<String, Instrument>> resolve(List<String> thscodes) async =>
      const <String, Instrument>{};
}

void main() {
  setUpAll(sqfliteFfiInit);

  test('详情行情自动刷新只强制重取快照，失败保留旧行情', () async {
    final repo = _FakeQuoteRepository();
    final container = ProviderContainer(
      overrides: [
        quoteRepositoryProvider.overrideWithValue(repo),
        instrumentRepositoryProvider.overrideWithValue(
          _EmptyInstrumentRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);

    final provider = stockDetailProvider('600519.SH');
    final sub = container.listen(provider, (_, _) {});
    addTearDown(sub.close);

    final first = await container.read(provider.future);
    expect(first.quote?.lastPrice, 100);
    expect(repo.forceFlags, [false]);

    await container.read(provider.notifier).refreshQuotes();
    expect(container.read(provider).valueOrNull?.quote?.lastPrice, 101);
    expect(repo.forceFlags, [false, true]);

    // 失败时保留上一份行情，不把页面变成错误态。
    repo.fail = true;
    await container.read(provider.notifier).refreshQuotes();
    final afterFail = container.read(provider).valueOrNull;
    expect(afterFail?.quote?.lastPrice, 101);
    expect(afterFail?.error, isNull);
    expect(repo.forceFlags, [false, true, true]);
  });
}
