import 'dart:io';

import 'package:dio/dio.dart';
import 'package:fenmark/core/data/instrument_repository.dart';
import 'package:fenmark/core/data/watchlist_repository.dart';
import 'package:fenmark/core/network/hithink_client.dart';
import 'package:fenmark/core/storage/app_database.dart';
import 'package:fenmark/features/settings/data/watchlist_csv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeClient extends HithinkFinanceClient {
  _FakeClient() : super(dio: Dio());
}

void main() {
  setUpAll(sqfliteFfiInit);

  test('applyWatchlistCsv 写入当前分组、跳过已存在并保留名称', () async {
    final dir = await Directory.systemTemp.createTemp('fenmark_csv_apply');
    addTearDown(() => dir.delete(recursive: true));
    final db = AppDatabase(
      factory: databaseFactoryFfi,
      path: p.join(dir.path, 'test.db'),
    );
    addTearDown(db.close);
    final client = _FakeClient();
    final repository = WatchlistRepository(
      database: db,
      client: client,
      instruments: InstrumentRepository(client: client, database: db),
    );
    await repository.add('000001.SZ', name: '平安银行');
    final parsed = parseWatchlistCsv(
      '代码,名称\n'
      '000001.SZ,重复代码\n'
      '600519.SH,贵州茅台\n'
      '600519.SH,文件内重复\n',
    );

    final result = await applyWatchlistCsv(
      repository: repository,
      parsed: parsed,
    );

    expect(result.added, 1);
    expect(result.skippedExisting, 1);
    expect(parsed.duplicateRows, 1);
    expect(await repository.listCodes(), ['000001.SZ', '600519.SH']);
    final rows = await (await db.database).query(
      DbTables.instruments,
      where: 'thscode = ?',
      whereArgs: const <Object?>['600519.SH'],
    );
    expect(rows.single['name'], '贵州茅台');
  });
}
