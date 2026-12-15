import 'package:dio/dio.dart';
import 'package:fenmark/core/config/app_config.dart';
import 'package:fenmark/core/data/instrument_repository.dart';
import 'package:fenmark/core/data/watchlist_repository.dart';
import 'package:fenmark/core/models/instrument.dart';
import 'package:fenmark/core/models/fund_extra.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/core/network/hithink_client.dart';
import 'package:fenmark/core/storage/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(sqfliteFfiInit);

  late AppDatabase database;
  late WatchlistRepository repository;

  setUp(() {
    database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    final client = HithinkFinanceClient(dio: Dio());
    repository = WatchlistRepository(
      database: database,
      client: client,
      instruments: InstrumentRepository(client: client, database: database),
    );
  });

  tearDown(() => database.close());

  test('置顶排在最前，取消置顶后回到原位', () async {
    await repository.add('600519.SH');
    await repository.add('000001.SZ');
    await repository.add('300750.SZ');
    expect(await repository.listCodes(), <String>[
      '600519.SH',
      '000001.SZ',
      '300750.SZ',
    ]);

    await repository.setPinned('300750.SZ', true);
    expect(await repository.listCodes(), <String>[
      '300750.SZ',
      '600519.SH',
      '000001.SZ',
    ]);

    final db = await database.database;
    final rows = await db.query(
      DbTables.watchlistItems,
      columns: <String>['thscode', 'pinned'],
      orderBy: 'pinned DESC, sort_order ASC',
    );
    expect(rows.first['thscode'], '300750.SZ');
    expect(rows.first['pinned'], 1);

    await repository.setPinned('300750.SZ', false);
    expect(await repository.listCodes(), <String>[
      '600519.SH',
      '000001.SZ',
      '300750.SZ',
    ]);
  });

  test('多列表：新建即切换、计数独立、删除激活列表回退', () async {
    await repository.add('600519.SH');
    final tech = await repository.createList('科技');
    await repository.add('300750.SZ');

    var snapshot = await repository.listWatchlists();
    expect(snapshot.activeId, tech);
    expect(snapshot.lists.map((list) => list.name), <String>['A 股', '科技']);
    expect(snapshot.lists.first.count, 1);
    expect(snapshot.lists.last.count, 1);

    final firstId = snapshot.lists.first.id;
    await repository.activateList(firstId);
    snapshot = await repository.listWatchlists();
    expect(snapshot.activeId, firstId);
    expect(await repository.listCodes(), <String>['600519.SH']);

    await repository.deleteList(firstId);
    snapshot = await repository.listWatchlists();
    expect(snapshot.lists.single.name, '科技');
    expect(snapshot.activeId, tech);
    expect(await repository.listCodes(), <String>['300750.SZ']);
  });

  test('重复加入不产生第二行，置顶幂等', () async {
    await repository.add('600519.SH');
    await repository.add('600519.SH');
    expect(await repository.count(), 1);

    await repository.setPinned('600519.SH', true);
    await repository.setPinned('600519.SH', true);
    final db = await database.database;
    final rows = await db.query(
      DbTables.watchlistItems,
      columns: <String>['pinned'],
    );
    expect(rows.single['pinned'], 1);
  });

  test('createList 幂等：同类别同名分组复用同一条，不重复创建', () async {
    final first = await repository.createList('科技');
    final again = await repository.createList('科技');
    expect(again, first);

    // 空名称走默认名，同样按「类别 + 名称」去重。
    final defaultName = await repository.createList('');
    final sameDefault = await repository.createList('');
    expect(sameDefault, defaultName);

    final snapshot = await repository.listWatchlists();
    expect(snapshot.lists.where((list) => list.name == '科技').length, 1);
  });

  test('分组排序：按给定顺序重写 sort_order 并持久化', () async {
    final first = await repository.createList('第一');
    final second = await repository.createList('第二');
    final third = await repository.createList('第三');

    await repository.reorderLists(<int>[third, first, second]);

    final snapshot = await repository.listWatchlists();
    expect(snapshot.lists.map((list) => list.name), <String>['第三', '第一', '第二']);
    expect(snapshot.lists.map((list) => list.id), <int>[third, first, second]);

    // 再排一次，确保 sort_order 被完整重写而不是叠加。
    await repository.reorderLists(<int>[second, third, first]);
    final reordered = await repository.listWatchlists();
    expect(reordered.lists.map((list) => list.name), <String>[
      '第二',
      '第三',
      '第一',
    ]);
  });

  test('首次启动播种「指数」分组：三条指数、设为激活、写入名称', () async {
    await repository.seedDefaultsIfNeeded();

    final lists = await repository.listWatchlists();
    expect(lists.lists, hasLength(1));
    expect(lists.lists.single.name, '指数');
    expect(lists.lists.single.category, AssetType.marketIndex);
    expect(lists.activeId, lists.lists.single.id);

    final db = await database.database;
    final rows = await db.query(
      DbTables.watchlistItems,
      columns: <String>['thscode'],
      orderBy: 'sort_order ASC',
    );
    expect(rows.map((row) => row['thscode']).toList(), <String>[
      '000001.SH',
      '399001.SZ',
      '399006.SZ',
    ]);
    final names = await db.query(
      DbTables.instruments,
      columns: <String>['thscode', 'name'],
      where: 'thscode = ?',
      whereArgs: <Object?>['000001.SH'],
    );
    expect(names.single['name'], '上证指数');
  });

  test('已有分组时不播种，重复调用无副作用', () async {
    await repository.createList('我的自选');
    await repository.seedDefaultsIfNeeded();
    await repository.seedDefaultsIfNeeded();

    final lists = await repository.listWatchlists();
    expect(lists.lists, hasLength(1));
    expect(lists.lists.single.name, '我的自选');
  });

  test('撤销删除保留分组、类别、置顶与顺序', () async {
    await repository.add('600519.SH', name: '贵州茅台');
    await repository.add('000001.SZ', name: '平安银行');
    await repository.setPinned('000001.SZ', true);

    final before = await repository.loadEntries();
    final pinned = before.firstWhere((entry) => entry.thscode == '000001.SZ');
    expect(before.first.thscode, '000001.SZ');

    await repository.remove('000001.SZ');
    expect(await repository.listCodes(), <String>['600519.SH']);

    final snapshot = await repository.listWatchlists();
    final restoredId = await repository.restoreEntry(
      pinned,
      listId: snapshot.activeId,
    );
    expect(restoredId, snapshot.activeId);
    expect(await repository.listCodes(), <String>['000001.SZ', '600519.SH']);
    final after = (await repository.loadEntries()).first;
    expect(after.pinned, isTrue);
    expect(after.name, '平安银行');
    expect(after.category, AssetType.stock);
  });

  test('撤销删除恢复基金类别与原分组', () async {
    await repository.add('600519.SH');
    final fundList = await repository.createList(
      '基金',
      category: AssetType.fund,
    );
    await repository.add(
      '510300.SH',
      name: '沪深300ETF',
      category: AssetType.fund,
    );

    final entry = (await repository.loadEntries()).single;
    await repository.remove('510300.SH');
    final aShareId = (await repository.listWatchlists()).lists.first.id;
    await repository.activateList(aShareId);

    final restoredId = await repository.restoreEntry(entry, listId: fundList);
    expect(restoredId, fundList);
    expect((await repository.listWatchlists()).lists.last.count, 1);

    await repository.activateList(fundList);
    final entries = await repository.loadEntries();
    expect(entries.single.category, AssetType.fund);
    expect(entries.single.name, '沪深300ETF');
  });

  test('自动刷新只请求有行情的类型，跳过债券/期货/期权/外汇且保留旧值', () async {
    final client = _RecordingClient();
    final repo = WatchlistRepository(
      database: database,
      client: client,
      instruments: InstrumentRepository(client: client, database: database),
    );
    final groups = <WatchlistGroup>[
      WatchlistGroup(
        id: 1,
        name: '混合',
        category: AssetType.stock,
        entries: const <WatchlistEntry>[
          WatchlistEntry(
            thscode: '600519.SH',
            name: '贵州茅台',
            category: AssetType.stock,
            quote: Quote(thscode: '600519.SH', lastPrice: 1),
          ),
          WatchlistEntry(
            thscode: '000001.SH',
            name: '上证指数',
            category: AssetType.marketIndex,
            quote: Quote(thscode: '000001.SH', lastPrice: 1),
          ),
          WatchlistEntry(
            thscode: '510300.SH',
            name: '沪深300ETF',
            category: AssetType.fund,
            quote: Quote(thscode: '510300.SH', lastPrice: 1),
          ),
          WatchlistEntry(
            thscode: '000001.OF',
            name: '场外基金',
            category: AssetType.fund,
          ),
          WatchlistEntry(
            thscode: 'T2603',
            name: '期货',
            category: AssetType.futures,
            quote: Quote(thscode: 'T2603', lastPrice: 7),
          ),
          WatchlistEntry(
            thscode: '10000001',
            name: '期权',
            category: AssetType.option,
          ),
          WatchlistEntry(
            thscode: 'USDCNY',
            name: '外汇',
            category: AssetType.forex,
          ),
          WatchlistEntry(
            thscode: '113050.SH',
            name: '转债',
            category: AssetType.bond,
          ),
        ],
      ),
    ];

    final updated = await repo.refreshGroupQuotes(groups);
    expect(client.stockCodes, <String>['600519.SH']);
    expect(client.indexCodes, <String>['000001.SH']);
    expect(client.fundCodes, <String>['510300.SH']);
    expect(client.navCodes, <String>['000001.OF']);
    final entries = updated.single.entries;
    expect(entries[0].quote?.lastPrice, 10);
    expect(entries[1].quote?.lastPrice, 11);
    expect(entries[2].quote?.lastPrice, 12);
    expect(entries[3].navSnapshot?.unitNav, 2);
    // 不支持的类别不请求、保留旧值（没有旧的仍为空）。
    expect(entries[4].quote?.lastPrice, 7);
    expect(entries[5].quote, isNull);
  });
}

class _RecordingClient extends HithinkFinanceClient {
  _RecordingClient() : super(dio: Dio());

  final List<String> stockCodes = <String>[];
  final List<String> indexCodes = <String>[];
  final List<String> fundCodes = <String>[];
  final List<String> navCodes = <String>[];

  @override
  Future<List<Quote>> fetchQuotes(List<String> thscodes) async {
    stockCodes.addAll(thscodes);
    return <Quote>[
      for (final code in thscodes) Quote(thscode: code, lastPrice: 10),
    ];
  }

  @override
  Future<List<Quote>> fetchIndexQuotes(List<String> thscodes) async {
    indexCodes.addAll(thscodes);
    return <Quote>[
      for (final code in thscodes) Quote(thscode: code, lastPrice: 11),
    ];
  }

  @override
  Future<List<Quote>> fetchFundSnapshots(
    List<String> thscodes, {
    int chunkSize = AppConfig.fundSnapshotBatchLimit,
  }) async {
    fundCodes.addAll(thscodes);
    return <Quote>[
      for (final code in thscodes) Quote(thscode: code, lastPrice: 12),
    ];
  }

  @override
  Future<Map<String, FundNavSnapshot>> fetchFundNavSnapshots(
    List<String> thscodes,
  ) async {
    navCodes.addAll(thscodes);
    return <String, FundNavSnapshot>{
      for (final code in thscodes)
        code: FundNavSnapshot(thscode: code, unitNav: 2),
    };
  }
}
