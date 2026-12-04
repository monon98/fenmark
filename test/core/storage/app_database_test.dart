import 'dart:io';

import 'package:fin_pulse/core/storage/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('exportTo 生成可打开的 SQLite 副本', () async {
    final db = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(db.close);
    final dir = await Directory.systemTemp.createTemp('fin_pulse_export');
    addTearDown(() => dir.delete(recursive: true));

    final path = await db.exportTo(dir.path);
    final file = File(path);
    expect(await file.exists(), isTrue);
    expect(p.basename(path), startsWith('fin_pulse_'));
    expect(p.basename(path), endsWith('.db'));

    final bytes = await file.openRead(0, 16).expand((chunk) => chunk).toList();
    expect(String.fromCharCodes(bytes), 'SQLite format 3\u0000');

    // 导出的库可被独立打开，且表结构完整。
    final copy = await databaseFactoryFfi.openDatabase(path);
    addTearDown(copy.close);
    final tables = await copy.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name",
    );
    final names = tables.map((row) => row['name'] as String).toSet();
    expect(
      names,
      containsAll(<String>{'watchlist', 'watchlist_items', 'klines'}),
    );
  });

  test('exportTo 会递归创建目标目录', () async {
    final db = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(db.close);
    final dir = await Directory.systemTemp.createTemp('fin_pulse_export');
    addTearDown(() => dir.delete(recursive: true));
    final nested = p.join(dir.path, 'a', 'b');

    final path = await db.exportTo(nested);
    expect(File(path).existsSync(), isTrue);
  });
}
