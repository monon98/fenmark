import 'package:dio/dio.dart';
import 'package:fin_pulse/core/data/instrument_repository.dart';
import 'package:fin_pulse/core/data/watchlist_repository.dart';
import 'package:fin_pulse/core/network/hithink_client.dart';
import 'package:fin_pulse/core/storage/app_database.dart';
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
}
