import 'package:fin_pulse/core/config/market_indices.dart';
import 'package:fin_pulse/core/di/providers.dart';
import 'package:fin_pulse/core/storage/app_database.dart';
import 'package:fin_pulse/features/market/data/market_index_prefs.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  late AppDatabase database;
  late MarketIndexPrefs prefs;

  setUp(() {
    database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    prefs = MarketIndexPrefs(database: database);
  });

  tearDown(() => database.close());

  test('未设置时返回默认指数；每行默认 2 个', () async {
    expect(await prefs.load(), kDefaultMarketIndexCodes);
    expect(await prefs.loadColumns(), 2);
  });

  test('保存顺序生效，未知代码与重复代码被过滤', () async {
    await prefs.save(const ['399001.SZ', 'UNKNOWN', '000001.SH', '399001.SZ']);
    expect(await prefs.load(), const ['399001.SZ', '000001.SH']);
  });

  test('脏数据（非 JSON / 非数组 / 空）回退默认', () async {
    final db = await database.database;
    Future<void> write(String value) => db.insert(DbTables.appSettings, {
      'key': MarketIndexPrefs.settingsKey,
      'value': value,
      'updated_at': 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    await write('not-json');
    expect(await prefs.load(), kDefaultMarketIndexCodes);
    await write('{"a":1}');
    expect(await prefs.load(), kDefaultMarketIndexCodes);
    await write('');
    expect(await prefs.load(), kDefaultMarketIndexCodes);
  });

  test('每行只允许 2 或 3；非法值落库为 2', () async {
    await prefs.saveColumns(3);
    expect(await prefs.loadColumns(), 3);
    await prefs.saveColumns(4);
    expect(await prefs.loadColumns(), 2);
  });

  test('列数控制器读写 app_settings', () async {
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(database)],
    );
    addTearDown(container.dispose);

    expect(await container.read(marketIndexColumnsProvider.future), 2);
    await container.read(marketIndexColumnsProvider.notifier).set(3);
    expect(container.read(marketIndexColumnsProvider).valueOrNull, 3);
    expect(await prefs.loadColumns(), 3);
  });
}
