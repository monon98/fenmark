import 'package:dio/dio.dart';
import 'package:fenmark/core/data/instrument_repository.dart';
import 'package:fenmark/core/data/watchlist_repository.dart';
import 'package:fenmark/core/di/providers.dart';
import 'package:fenmark/core/models/instrument.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/core/network/hithink_client.dart';
import 'package:fenmark/core/storage/app_database.dart';
import 'package:fenmark/features/watchlist/application/watchlist_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeClient extends HithinkFinanceClient {
  _FakeClient() : super(dio: Dio());

  @override
  Future<List<Quote>> fetchQuotes(List<String> thscodes) async => [
    for (final code in thscodes) Quote(thscode: code, lastPrice: 10),
  ];

  @override
  Future<List<Quote>> fetchIndexQuotes(List<String> thscodes) async => [
    for (final code in thscodes) Quote(thscode: code, lastPrice: 4000),
  ];

  @override
  Future<List<Quote>> fetchFundSnapshots(
    List<String> thscodes, {
    int chunkSize = 100,
  }) async => [
    for (final code in thscodes) Quote(thscode: code, lastPrice: 4.2),
  ];
}

class _TestRepository extends WatchlistRepository {
  _TestRepository({
    required super.database,
    required super.client,
    required super.instruments,
  });

  bool failLoad = false;

  @override
  Future<List<WatchlistEntry>> loadEntries() {
    if (failLoad) {
      throw StateError('offline');
    }
    return super.loadEntries();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(sqfliteFfiInit);

  late AppDatabase database;
  late _FakeClient client;
  late _TestRepository repository;
  late ProviderContainer container;

  setUp(() {
    database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    client = _FakeClient();
    repository = _TestRepository(
      database: database,
      client: client,
      instruments: InstrumentRepository(client: client, database: database),
    );
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        watchlistRepositoryProvider.overrideWithValue(repository),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await database.close();
  });

  test('拖动排序保留类别，置顶项仍排在未置顶项之前', () async {
    final fundList = await repository.createList(
      '基金',
      category: AssetType.fund,
    );
    await repository.add(
      '510300.SH',
      name: '沪深300ETF',
      category: AssetType.fund,
    );
    await repository.add(
      '510500.SH',
      name: '中证500ETF',
      category: AssetType.fund,
    );
    expect((await repository.listWatchlists()).activeId, fundList);

    await container.read(watchlistControllerProvider.future);
    final controller = container.read(watchlistControllerProvider.notifier);
    await controller.togglePinned('510300.SH');

    await controller.reorder(<String>['510500.SH', '510300.SH']);
    final entries = container.read(watchlistControllerProvider).valueOrNull!;
    expect(entries.map((entry) => entry.thscode), <String>[
      '510300.SH',
      '510500.SH',
    ]);
    expect(entries.map((entry) => entry.category).toSet(), <AssetType>{
      AssetType.fund,
    });
    expect(entries.first.pinned, isTrue);
    expect(entries.map((entry) => entry.sortOrder), <int>[0, 1]);
  });

  test('删除后撤销：恢复类别、置顶、位置并同步分组计数', () async {
    await repository.add('600519.SH', name: '贵州茅台');
    await repository.add('000001.SZ', name: '平安银行');
    await repository.setPinned('000001.SZ', true);
    final activeId = (await repository.listWatchlists()).activeId;

    await container.read(watchlistListsProvider.future);
    await container.read(watchlistControllerProvider.future);
    final removed = (await container.read(watchlistControllerProvider.future))
        .first;
    expect(removed.thscode, '000001.SZ');

    final controller = container.read(watchlistControllerProvider.notifier);
    await controller.remove(removed.thscode);
    expect(
      container.read(watchlistListsProvider).valueOrNull!.lists.single.count,
      1,
    );

    await controller.restore(removed, listId: activeId);
    final entries = await container.read(watchlistControllerProvider.future);
    expect(entries.map((entry) => entry.thscode), <String>[
      '000001.SZ',
      '600519.SH',
    ]);
    expect(entries.first.pinned, isTrue);
    expect(entries.first.category, AssetType.stock);
    expect(entries.first.name, '平安银行');
    expect(
      container.read(watchlistListsProvider).valueOrNull!.lists.single.count,
      2,
    );
    expect(await repository.listCodes(), <String>['000001.SZ', '600519.SH']);
  });

  test('刷新失败时保留上次列表并记录错误', () async {
    await repository.add('600519.SH', name: '贵州茅台');
    await container.read(watchlistControllerProvider.future);
    final controller = container.read(watchlistControllerProvider.notifier);

    repository.failLoad = true;
    await controller.refresh();

    final state = container.read(watchlistControllerProvider);
    expect(state.hasError, isTrue);
    expect(state.valueOrNull?.map((entry) => entry.thscode), <String>[
      '600519.SH',
    ]);

    repository.failLoad = false;
    await controller.refresh();
    expect(container.read(watchlistControllerProvider).hasError, isFalse);
  });

  test('刷新成功替换为新数据', () async {
    await repository.add('600519.SH', name: '贵州茅台');
    await container.read(watchlistControllerProvider.future);
    await repository.add('000001.SZ', name: '平安银行');

    final controller = container.read(watchlistControllerProvider.notifier);
    await controller.refresh();
    expect(
      container
          .read(watchlistControllerProvider)
          .valueOrNull!
          .map((entry) => entry.thscode),
      <String>['600519.SH', '000001.SZ'],
    );
    expect(container.read(watchlistControllerProvider).isLoading, isFalse);
  });
}
