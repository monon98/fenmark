import 'dart:io';

import 'package:fenmark/core/storage/app_database.dart';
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
    final dir = await Directory.systemTemp.createTemp('fenmark_export');
    addTearDown(() => dir.delete(recursive: true));

    final path = await db.exportTo(dir.path);
    final file = File(path);
    expect(await file.exists(), isTrue);
    expect(p.basename(path), startsWith('fenmark_'));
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
    final dir = await Directory.systemTemp.createTemp('fenmark_export');
    addTearDown(() => dir.delete(recursive: true));
    final nested = p.join(dir.path, 'a', 'b');

    final path = await db.exportTo(nested);
    expect(File(path).existsSync(), isTrue);
  });

  group('importFrom', () {
    late Directory dir;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('fenmark_import');
    });

    tearDown(() async {
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    });

    test('导入 exportTo 产物后整库数据被替换并可继续使用', () async {
      final sourcePath = p.join(dir.path, 'source.db');
      final source = AppDatabase(factory: databaseFactoryFfi, path: sourcePath);
      final sourceDb = await source.database;
      await sourceDb.insert(DbTables.appSettings, <String, Object?>{
        'key': 'theme_mode',
        'value': 'dark',
        'updated_at': 1,
      });
      final exported = await source.exportTo(p.join(dir.path, 'backup'));
      await source.close();

      final targetPath = p.join(dir.path, 'target.db');
      final target = AppDatabase(factory: databaseFactoryFfi, path: targetPath);
      addTearDown(target.close);
      final targetDb = await target.database;
      await targetDb.insert(DbTables.appSettings, <String, Object?>{
        'key': 'theme_mode',
        'value': 'light',
        'updated_at': 2,
      });
      await targetDb.insert(DbTables.appSettings, <String, Object?>{
        'key': 'old_only',
        'value': 'x',
        'updated_at': 2,
      });

      await target.importFrom(exported);

      final rows = await (await target.database).query(
        DbTables.appSettings,
        where: 'key = ?',
        whereArgs: <Object?>['theme_mode'],
      );
      expect(rows.single['value'], 'dark');
      final oldRows = await (await target.database).query(
        DbTables.appSettings,
        where: 'key = ?',
        whereArgs: <Object?>['old_only'],
      );
      expect(oldRows, isEmpty);
      expect(await target.fileSizeBytes(), greaterThan(0));
    });

    test('拒绝非 SQLite 文件并保留原库', () async {
      final targetPath = p.join(dir.path, 'target.db');
      final target = AppDatabase(factory: databaseFactoryFfi, path: targetPath);
      addTearDown(target.close);
      await (await target.database).insert(
        DbTables.appSettings,
        <String, Object?>{
          'key': 'theme_mode',
          'value': 'light',
          'updated_at': 1,
        },
      );
      final bad = File(p.join(dir.path, 'bad.db'))
        ..writeAsStringSync('not a sqlite file');

      await expectLater(
        target.importFrom(bad.path),
        throwsA(isA<DatabaseImportException>()),
      );
      final rows = await (await target.database).query(
        DbTables.appSettings,
        where: 'key = ?',
        whereArgs: <Object?>['theme_mode'],
      );
      expect(rows.single['value'], 'light');
    });

    test('拒绝缺少核心表的数据库', () async {
      final fakePath = p.join(dir.path, 'fake.db');
      final fake = await databaseFactoryFfi.openDatabase(
        fakePath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) async {
            await db.execute('CREATE TABLE foo (id INTEGER)');
          },
        ),
      );
      await fake.close();
      final target = AppDatabase(
        factory: databaseFactoryFfi,
        path: p.join(dir.path, 'target.db'),
      );
      addTearDown(target.close);

      await expectLater(
        target.importFrom(fakePath),
        throwsA(
          isA<DatabaseImportException>().having(
            (error) => error.message,
            'message',
            contains('Fenmark'),
          ),
        ),
      );
    });

    test('拒绝更高版本的数据库备份', () async {
      final futurePath = p.join(dir.path, 'future.db');
      final future = await databaseFactoryFfi.openDatabase(
        futurePath,
        options: OpenDatabaseOptions(
          version: 99,
          onCreate: (db, version) async {
            await db.execute('CREATE TABLE foo (id INTEGER)');
          },
        ),
      );
      await future.close();
      final target = AppDatabase(
        factory: databaseFactoryFfi,
        path: p.join(dir.path, 'target.db'),
      );
      addTearDown(target.close);

      await expectLater(
        target.importFrom(futurePath),
        throwsA(
          isA<DatabaseImportException>().having(
            (error) => error.message,
            'message',
            contains('更新版本'),
          ),
        ),
      );
    });
  });
}
