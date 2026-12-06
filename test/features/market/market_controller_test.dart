import 'package:dio/dio.dart';
import 'package:fin_pulse/core/config/market_indices.dart';
import 'package:fin_pulse/core/data/quote_repository.dart';
import 'package:fin_pulse/core/di/providers.dart';
import 'package:fin_pulse/core/error/app_error.dart';
import 'package:fin_pulse/core/models/quote.dart';
import 'package:fin_pulse/core/network/hithink_client.dart';
import 'package:fin_pulse/core/storage/app_database.dart';
import 'package:fin_pulse/features/market/application/market_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeQuoteRepository extends QuoteRepository {
  _FakeQuoteRepository(this.behavior)
    : super(
        client: HithinkFinanceClient(dio: Dio()),
        database: AppDatabase(
          factory: databaseFactoryFfi,
          path: inMemoryDatabasePath,
        ),
      );

  final Future<QuoteResult> Function({required bool forceRefresh}) behavior;

  @override
  Future<QuoteResult> loadQuotes(
    List<String> thscodes, {
    required Duration ttl,
    bool isIndex = false,
    bool forceRefresh = false,
  }) {
    return behavior(forceRefresh: forceRefresh);
  }
}

ProviderContainer _container(QuoteRepository repository) {
  return ProviderContainer(
    overrides: [quoteRepositoryProvider.overrideWithValue(repository)],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  test('首次加载：缺失行情的指数用 stale 占位', () async {
    final container = _container(
      _FakeQuoteRepository(
        ({required bool forceRefresh}) async => const QuoteResult(
          quotes: [Quote(thscode: '000001.SH', lastPrice: 3200)],
        ),
      ),
    );
    addTearDown(container.dispose);

    final view = await container.read(marketViewControllerProvider.future);
    expect(view.indices, hasLength(kMarketIndices.length));
    expect(
      view.indices.firstWhere((i) => i.thscode == '000001.SH').quote.lastPrice,
      3200,
    );
    final missing = view.indices.firstWhere((i) => i.thscode != '000001.SH');
    expect(missing.quote.lastPrice, isNull);
    expect(missing.quote.thscode, isNotEmpty);
  });

  test('刷新成功返回 null；stale 数据返回错误提示', () async {
    var call = 0;
    final container = _container(
      _FakeQuoteRepository(({required bool forceRefresh}) async {
        call++;
        if (call == 1) {
          return const QuoteResult(quotes: []);
        }
        return const QuoteResult(
          quotes: [],
          stale: true,
          error: NetworkError(),
        );
      }),
    );
    addTearDown(container.dispose);

    await container.read(marketViewControllerProvider.future);
    final error = await container
        .read(marketViewControllerProvider.notifier)
        .refresh();
    expect(error, isA<NetworkError>());
    expect(
      container.read(marketViewControllerProvider).valueOrNull!.stale,
      isTrue,
    );
  });

  test('刷新失败但已有数据：保留旧数据并标记 stale', () async {
    var call = 0;
    final container = _container(
      _FakeQuoteRepository(({required bool forceRefresh}) async {
        call++;
        if (call == 1) {
          return const QuoteResult(
            quotes: [Quote(thscode: '000001.SH', lastPrice: 1)],
          );
        }
        throw const AppException(NetworkError());
      }),
    );
    addTearDown(container.dispose);

    final before = await container.read(marketViewControllerProvider.future);
    final error = await container
        .read(marketViewControllerProvider.notifier)
        .refresh();
    final after = container.read(marketViewControllerProvider).valueOrNull!;

    expect(error, isA<NetworkError>());
    expect(after.stale, isTrue);
    expect(after.indices, hasLength(before.indices.length));
  });

  test('首次加载失败且在错误态', () async {
    final container = _container(
      _FakeQuoteRepository(
        ({required bool forceRefresh}) async =>
            throw const AppException(NetworkError()),
      ),
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(marketViewControllerProvider.future),
      throwsA(isA<AppException>()),
    );
  });
}
