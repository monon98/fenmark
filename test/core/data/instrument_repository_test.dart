import 'package:dio/dio.dart';
import 'package:fin_pulse/core/data/instrument_repository.dart';
import 'package:fin_pulse/core/error/app_error.dart';
import 'package:fin_pulse/core/models/instrument.dart';
import 'package:fin_pulse/core/network/hithink_client.dart';
import 'package:fin_pulse/core/storage/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// 可编排的搜索客户端：记录查询的关键词，可切换为抛错。
class _SearchClient extends HithinkFinanceClient {
  _SearchClient(this.hits) : super(dio: Dio());

  List<Instrument> hits;
  bool shouldThrow = false;
  final List<String> queries = <String>[];
  List<String>? lastAssetTypes;
  String? lastExchange;

  @override
  Future<List<Instrument>> searchTickers(
    String keyword, {
    int limit = 10,
    List<String>? assetTypes,
    String? exchange,
  }) async {
    queries.add(keyword);
    lastAssetTypes = assetTypes;
    lastExchange = exchange;
    if (shouldThrow) {
      throw const AppException(NetworkError());
    }
    return hits;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(sqfliteFfiInit);

  late AppDatabase database;
  late _SearchClient client;
  late InstrumentRepository repository;

  setUp(() {
    database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    client = _SearchClient(<Instrument>[]);
    repository = InstrumentRepository(client: client, database: database);
  });

  tearDown(() => database.close());

  const maotai = Instrument(
    thscode: '600519.SH',
    name: '贵州茅台',
    ticker: '600519',
    exchange: 'SH',
  );

  test('搜索命中远端时写库，之后可离线按名称模糊匹配', () async {
    client.hits = <Instrument>[maotai];

    final hits = await repository.search('茅台');

    expect(hits.single.name, '贵州茅台');
    expect(client.queries, <String>['茅台']);

    final local = await repository.searchLocal('茅台');
    expect(local.single.thscode, '600519.SH');
    final byCode = await repository.searchLocal('600519');
    expect(byCode.single.name, '贵州茅台');
  });

  test('远端返回空时回退本地，不吞已有缓存', () async {
    await repository.upsertAll(<Instrument>[maotai]);

    final hits = await repository.search('茅台');

    expect(hits.single.thscode, '600519.SH');
  });

  test('远端请求失败时用本地兜底；本地也没有则原样抛出', () async {
    await repository.upsertAll(<Instrument>[maotai]);
    client.shouldThrow = true;

    expect((await repository.search('茅台')).single.name, '贵州茅台');

    final other = _SearchClient(<Instrument>[])..shouldThrow = true;
    final empty = InstrumentRepository(client: other, database: database);
    await expectLater(empty.search('平安'), throwsA(isA<AppException>()));
  });

  test('搜索把交易所与类型过滤透传给远端', () async {
    client.hits = <Instrument>[maotai];

    await repository.search(
      '茅台',
      exchange: 'SH',
      assetTypes: const ['a-share'],
    );

    expect(client.lastExchange, 'SH');
    expect(client.lastAssetTypes, const ['a-share']);
  });

  test('本地搜索支持交易所与类型过滤', () async {
    await repository.upsertAll(<Instrument>[
      maotai,
      const Instrument(
        thscode: '159915.SZ',
        name: '创业板ETF',
        ticker: '159915',
        exchange: 'SZ',
        assetType: AssetType.fund,
        sourceAssetType: 'fund-etf',
      ),
      const Instrument(
        thscode: '430047.BJ',
        name: '诺思兰德',
        ticker: '430047',
        exchange: 'BJ',
        sourceAssetType: 'a-share',
      ),
    ]);

    final byExchange = await repository.searchLocal('ETF', exchange: 'SZ');
    expect(byExchange.single.thscode, '159915.SZ');

    final byType = await repository.searchLocal(
      '诺',
      assetTypes: const ['a-share'],
    );
    expect(byType.single.thscode, '430047.BJ');

    final both = await repository.searchLocal(
      'ETF',
      exchange: 'SZ',
      assetTypes: const ['fund-etf'],
    );
    expect(both.single.thscode, '159915.SZ');

    final filteredOut = await repository.searchLocal('ETF', exchange: 'SH');
    expect(filteredOut, isEmpty);
  });

  test('空关键词直接返回空列表，不触发请求', () async {
    expect(await repository.search('   '), isEmpty);
    expect(client.queries, isEmpty);
  });

  test('resolve 优先走本地缓存，命中时不请求远端', () async {
    await repository.upsertAll(<Instrument>[maotai]);

    final result = await repository.resolve(<String>['600519.SH']);

    expect(result['600519.SH']!.name, '贵州茅台');
    expect(client.queries, isEmpty);
  });

  test('resolve 缺失代码时按纯代码检索并回填缓存', () async {
    client.hits = <Instrument>[
      const Instrument(thscode: '000001.SZ', name: '平安银行', ticker: '000001'),
    ];

    final result = await repository.resolve(<String>['000001.SZ']);

    expect(client.queries, <String>['000001']);
    expect(result['000001.SZ']!.name, '平安银行');

    await repository.resolve(<String>['000001.SZ']);
    expect(client.queries, <String>['000001'], reason: '第二次应命中缓存');
  });

  test('resolve 单个代码失败不影响其它代码', () async {
    await repository.upsertAll(<Instrument>[maotai]);
    client.shouldThrow = true;

    final result = await repository.resolve(<String>['600519.SH', '000001.SZ']);

    expect(result.keys, <String>['600519.SH']);
  });

  test('resolve 空输入不发请求', () async {
    expect(await repository.resolve(<String>[]), isEmpty);
    expect(client.queries, isEmpty);
  });

  test('upsertAll 空列表直接返回', () async {
    await repository.upsertAll(<Instrument>[]);
    final db = await database.database;
    expect(await db.query(DbTables.instruments), isEmpty);
  });
}
