import 'package:dio/dio.dart';
import 'package:fin_pulse/core/data/instrument_repository.dart';
import 'package:fin_pulse/core/data/watchlist_repository.dart';
import 'package:fin_pulse/core/models/instrument.dart';
import 'package:fin_pulse/core/models/quote.dart';
import 'package:fin_pulse/core/network/hithink_client.dart';
import 'package:fin_pulse/core/storage/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// 记录行情调用来源的客户端：按端点返回不同价格，验证分组类别决定行情接口。
class _FakeClient extends HithinkFinanceClient {
  _FakeClient() : super(dio: Dio());

  int quoteCalls = 0;
  int indexCalls = 0;
  int fundCalls = 0;

  @override
  Future<List<Quote>> fetchQuotes(List<String> thscodes) async {
    quoteCalls++;
    return [for (final code in thscodes) Quote(thscode: code, lastPrice: 10)];
  }

  @override
  Future<List<Quote>> fetchIndexQuotes(List<String> thscodes) async {
    indexCalls++;
    return [for (final code in thscodes) Quote(thscode: code, lastPrice: 4000)];
  }

  @override
  Future<List<Quote>> fetchFundSnapshots(
    List<String> thscodes, {
    int chunkSize = 100,
  }) async {
    fundCalls++;
    return [for (final code in thscodes) Quote(thscode: code, lastPrice: 4.2)];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(sqfliteFfiInit);

  late AppDatabase database;
  late _FakeClient client;
  late WatchlistRepository repository;

  setUp(() {
    database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    client = _FakeClient();
    repository = WatchlistRepository(
      database: database,
      client: client,
      instruments: InstrumentRepository(client: client, database: database),
    );
  });

  tearDown(() => database.close());

  test('加入基金自动建「基金」分组并切换，行情走基金快照', () async {
    await repository.add('600519.SH', name: '贵州茅台');
    expect((await repository.listWatchlists()).lists.single.name, 'A 股');

    await repository.add(
      '510300.SH',
      name: '沪深300ETF',
      category: AssetType.fund,
    );

    final snapshot = await repository.listWatchlists();
    expect(snapshot.lists.map((l) => l.name), <String>['A 股', '基金']);
    expect(snapshot.lists.last.category, AssetType.fund);
    expect(snapshot.activeId, snapshot.lists.last.id);
    expect(await repository.listCodes(), <String>['510300.SH']);

    final entries = await repository.loadEntries();
    expect(entries.single.quote?.lastPrice, 4.2);
    expect(entries.single.category, AssetType.fund);
    expect(client.fundCalls, 1);
    expect(client.quoteCalls, 0);
  });

  test('再加入 A 股会切回原分组，不重复建组', () async {
    await repository.add('600519.SH');
    await repository.add('510300.SH', category: AssetType.fund);
    await repository.add('000001.SZ', name: '平安银行');

    final snapshot = await repository.listWatchlists();
    expect(snapshot.lists, hasLength(2));
    expect(await repository.listCodes(), <String>['600519.SH', '000001.SZ']);
    expect(client.quoteCalls, 0);
  });

  test('指数分组行情走指数快照端点', () async {
    await repository.add(
      '000300.SH',
      name: '沪深300',
      category: AssetType.marketIndex,
    );

    final entries = await repository.loadEntries();
    expect(entries.single.quote?.lastPrice, 4000);
    expect(client.indexCalls, 1);
    expect(client.fundCalls, 0);
  });

  test('分类在 listWatchlists 中回传', () async {
    await repository.add('600519.SH');
    await repository.createList('赛道', category: AssetType.fund);
    final snapshot = await repository.listWatchlists();
    expect(snapshot.lists.map((l) => l.category).toList(), <AssetType>[
      AssetType.stock,
      AssetType.fund,
    ]);
  });
}
