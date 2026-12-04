import 'package:dio/dio.dart';
import 'package:fin_pulse/core/data/constituents_repository.dart';
import 'package:fin_pulse/core/models/instrument.dart';
import 'package:fin_pulse/core/network/hithink_client.dart';
import 'package:fin_pulse/core/storage/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(sqfliteFfiInit);

  late AppDatabase database;
  late ConstituentsRepository repository;

  setUp(() {
    database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    repository = ConstituentsRepository(
      database: database,
      client: HithinkFinanceClient(dio: Dio()),
    );
  });

  tearDown(() => database.close());

  Instrument item(String code, String name) =>
      Instrument(thscode: code, name: name, ticker: code.split('.').first);

  test('写入后按顺序读回，换指数互不影响', () async {
    await repository.write('000300.SH', [
      item('600519.SH', '贵州茅台'),
      item('000001.SZ', '平安银行'),
    ]);
    await repository.write('000905.SH', [item('000002.SZ', '万科A')]);

    final cached = await repository.read('000300.SH');
    expect(cached, isNotNull);
    expect(cached!.items.map((e) => e.thscode), ['600519.SH', '000001.SZ']);
    expect(cached.items.first.name, '贵州茅台');
    expect((await repository.read('000905.SH'))!.items.single.name, '万科A');
    expect(await repository.read('399006.SZ'), isNull);
  });

  test('同一指数重复写入是整表替换，不残留旧成分', () async {
    await repository.write('000300.SH', [
      item('600519.SH', '贵州茅台'),
      item('000002.SZ', '万科A'),
    ]);
    await repository.write('000300.SH', [item('601318.SH', '中国平安')]);

    final cached = await repository.read('000300.SH');
    expect(cached!.items.map((e) => e.thscode), ['601318.SH']);
  });

  test('TTL：7 天内命中，超过后标记过期', () async {
    await repository.write('000300.SH', [item('600519.SH', '贵州茅台')]);
    var cached = await repository.read('000300.SH');
    expect(cached!.isFresh(ConstituentsRepository.ttl), isTrue);

    final db = await database.database;
    await db.update(
      DbTables.indexConstituents,
      {
        'updated_at': DateTime.now()
            .subtract(const Duration(days: 8))
            .millisecondsSinceEpoch,
      },
      where: 'index_code = ?',
      whereArgs: ['000300.SH'],
    );
    cached = await repository.read('000300.SH');
    expect(cached!.isFresh(ConstituentsRepository.ttl), isFalse);
  });
}
