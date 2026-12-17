import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../config/app_config.dart';
import '../../l10n/l10n.dart';

/// 数据库备份导入校验失败：message 可直接展示给用户。
class DatabaseImportException implements Exception {
  const DatabaseImportException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 表名常量（`docs/data-model-and-storage.md` §2）。
abstract final class DbTables {
  static const String instruments = 'instruments';
  static const String watchlist = 'watchlist';
  static const String watchlistItems = 'watchlist_items';
  static const String quoteSnapshots = 'quote_snapshots';
  static const String klines = 'klines';
  static const String cacheMeta = 'cache_meta';
  static const String appSettings = 'app_settings';
  static const String indexConstituents = 'index_constituents';
}

/// 本地 SQLite 封装。
///
/// - 单例 `Database`，所有访问经由 Repository（`docs/data-model-and-storage.md` §5）。
/// - Schema 版本化：[AppConfig.dbVersion]，升级走 [_onUpgrade]，禁止直接改表。
/// - 测试注入：`AppDatabase(factory: databaseFactoryFfi, path: inMemoryDatabasePath)`。
class AppDatabase {
  AppDatabase({DatabaseFactory? factory, String? path})
    : _factory = factory ?? databaseFactory,
      _path = path;

  final DatabaseFactory _factory;

  /// 显式路径（测试用内存库）；默认取应用文档目录。
  final String? _path;

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final path =
        _path ?? p.join(await _factory.getDatabasesPath(), 'fenmark.db');
    return _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: AppConfig.dbVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  /// 把当前库完整导出成一个 SQLite 文件（`VACUUM INTO`，SQLite ≥ 3.27）。
  ///
  /// 先写 `.tmp` 再改名，导出中断不会留下半个库；返回导出文件的绝对路径。
  Future<String> exportTo(String directory) async {
    final db = await database;
    await Directory(directory).create(recursive: true);
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final stamp =
        '${now.year}${two(now.month)}${two(now.day)}_'
        '${two(now.hour)}${two(now.minute)}';
    final target = p.join(directory, 'fenmark_$stamp.db');
    final temp = '$target.tmp';
    final escaped = temp.replaceAll("'", "''");
    await db.execute("VACUUM INTO '$escaped'");
    await File(temp).rename(target);
    return target;
  }

  /// 用备份文件替换当前整库。
  ///
  /// 先只读校验备份（SQLite 头、完整性、外键、版本与核心表），再关闭当前连接、
  /// 原子替换文件并重新打开；任何一步失败都恢复原库。成功返回后调用方应
  /// invalidate 依赖数据库的 provider 以刷新内存状态。
  Future<void> importFrom(String sourcePath) async {
    await _validateImportSource(sourcePath);
    final targetPath =
        _path ?? p.join(await _factory.getDatabasesPath(), 'fenmark.db');
    final targetDir = Directory(p.dirname(targetPath));
    await targetDir.create(recursive: true);
    final tempPath = '$targetPath.importing';
    final backupPath = '$targetPath.import_backup';
    final tempFile = File(tempPath);
    final backupFile = File(backupPath);
    final targetFile = File(targetPath);
    await File(sourcePath).copy(tempPath);

    await close();
    for (final suffix in const <String>['-wal', '-shm', '-journal']) {
      final sidecar = File('$targetPath$suffix');
      if (await sidecar.exists()) {
        await sidecar.delete();
      }
    }
    if (await backupFile.exists()) {
      await backupFile.delete();
    }
    final hadTarget = await targetFile.exists();
    if (hadTarget) {
      await targetFile.rename(backupPath);
    }
    await tempFile.rename(targetPath);
    try {
      _db = await _open();
    } catch (error) {
      await _db?.close().catchError((_) {});
      _db = null;
      if (await targetFile.exists()) {
        await targetFile.delete();
      }
      if (hadTarget && await backupFile.exists()) {
        await backupFile.rename(targetPath);
      }
      throw DatabaseImportException(
        L10n.current.coreInfraDbImportOpenFailed('$error'),
      );
    }
    if (await backupFile.exists()) {
      await backupFile.delete();
    }
  }

  /// 只读校验待导入备份，不修改当前库。
  Future<void> _validateImportSource(String sourcePath) async {
    final file = File(sourcePath);
    if (!await file.exists()) {
      throw DatabaseImportException(L10n.current.coreInfraDbImportFileNotFound);
    }
    final reader = await file.open();
    try {
      final header = await reader.read(16);
      if (header.length < 16 ||
          String.fromCharCodes(header) != 'SQLite format 3\u0000') {
        throw DatabaseImportException(L10n.current.coreInfraDbImportNotSqlite);
      }
    } finally {
      await reader.close();
    }
    Database? probe;
    try {
      probe = await _factory.openDatabase(
        sourcePath,
        options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
      );
      final integrity = await probe.rawQuery('PRAGMA integrity_check');
      if (integrity.isEmpty || integrity.first.values.first != 'ok') {
        throw DatabaseImportException(L10n.current.coreInfraDbImportCorrupt);
      }
      final foreignKeys = await probe.rawQuery('PRAGMA foreign_key_check');
      if (foreignKeys.isNotEmpty) {
        throw DatabaseImportException(
          L10n.current.coreInfraDbImportInvalidRelations,
        );
      }
      final versionRows = await probe.rawQuery('PRAGMA user_version');
      final version = (versionRows.first.values.first as int?) ?? 0;
      if (version < 1) {
        throw DatabaseImportException(L10n.current.coreInfraDbImportNotFenmark);
      }
      if (version > AppConfig.dbVersion) {
        throw DatabaseImportException(
          L10n.current.coreInfraDbImportVersionTooNew,
        );
      }
      final tableRows = await probe.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      final names = <String>{
        for (final row in tableRows)
          if (row['name'] is String) row['name']! as String,
      };
      const required = <String>{
        DbTables.instruments,
        DbTables.watchlist,
        DbTables.watchlistItems,
        DbTables.quoteSnapshots,
        DbTables.klines,
        DbTables.cacheMeta,
        DbTables.appSettings,
      };
      if (!required.every(names.contains)) {
        throw DatabaseImportException(L10n.current.coreInfraDbImportNotFenmark);
      }
      if (version >= 4 && !names.contains(DbTables.indexConstituents)) {
        throw DatabaseImportException(
          L10n.current.coreInfraDbImportMissingTables,
        );
      }
    } on DatabaseImportException {
      rethrow;
    } catch (error) {
      throw DatabaseImportException(
        L10n.current.coreInfraDbImportReadFailed('$error'),
      );
    } finally {
      await probe?.close();
    }
  }

  /// 数据库文件占用字节数；内存库或文件不存在时返回 0。
  Future<int> fileSizeBytes() async {
    final path =
        _path ?? p.join(await _factory.getDatabasesPath(), 'fenmark.db');
    if (path == inMemoryDatabasePath) {
      return 0;
    }
    final file = File(path);
    if (!await file.exists()) {
      return 0;
    }
    return file.length();
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();
    for (final statement in _schemaV1) {
      batch.execute(statement);
    }
    for (final statement in _indexConstituentsSchema) {
      batch.execute(statement);
    }
    await batch.commit(noResult: true);
  }

  Future<void> _onUpgrade(Database db, int from, int to) async {
    // 迁移脚本按 from→to 顺序执行，禁止跳版本。
    // v1 → v2：自选条目增加置顶标记（默认不置顶，老数据无需回填）。
    // v2 → v3：自选列表增加类别（A 股/指数/基金），老数据默认 A 股。
    if (from < 3) {
      await db.execute(
        'ALTER TABLE ${DbTables.watchlist} '
        "ADD COLUMN category TEXT NOT NULL DEFAULT 'stock'",
      );
    }
    if (from < 2) {
      await db.execute(
        'ALTER TABLE ${DbTables.watchlistItems} '
        'ADD COLUMN pinned INTEGER NOT NULL DEFAULT 0',
      );
    }
    // v4 → v5：标的表记录服务端原始类型（ETF/LOF/场外基金…），供展示细分标签。
    if (from < 5) {
      await db.execute(
        'ALTER TABLE ${DbTables.instruments} ADD COLUMN source_asset_type TEXT',
      );
    }
    // v3 → v4：指数成分股缓存（半年调仓，7 天 TTL）。
    if (from < 4) {
      for (final statement in _indexConstituentsSchema) {
        await db.execute(statement);
      }
    }
  }

  /// 指数成分股缓存表：按指数代码整表替换，`updated_at` 记整批写入时间。
  static const List<String> _indexConstituentsSchema = <String>[
    '''
    CREATE TABLE IF NOT EXISTS ${DbTables.indexConstituents} (
      index_code TEXT NOT NULL,
      thscode TEXT NOT NULL,
      ticker TEXT,
      name TEXT NOT NULL,
      sort_order INTEGER NOT NULL DEFAULT 0,
      updated_at INTEGER NOT NULL,
      PRIMARY KEY (index_code, thscode)
    )
    ''',
    'CREATE INDEX IF NOT EXISTS idx_index_constituents_code '
        'ON ${DbTables.indexConstituents}(index_code)',
  ];

  /// v1 Schema。字段与 `docs/data-model-and-storage.md` §2 一一对应。
  static const List<String> _schemaV1 = <String>[
    '''
    CREATE TABLE ${DbTables.instruments} (
      thscode TEXT PRIMARY KEY,
      ticker TEXT NOT NULL,
      name TEXT NOT NULL,
      exchange TEXT,
      asset_type TEXT NOT NULL,
      source_asset_type TEXT,
      currency TEXT NOT NULL,
      list_date TEXT,
      end_date TEXT,
      last_trade_date TEXT,
      last_delivery_date TEXT,
      updated_at INTEGER NOT NULL
    )
    ''',
    'CREATE INDEX idx_instrument_asset_type ON ${DbTables.instruments}(asset_type)',
    'CREATE INDEX idx_instrument_name ON ${DbTables.instruments}(name)',
    '''
    CREATE TABLE ${DbTables.watchlist} (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      category TEXT NOT NULL DEFAULT 'stock',
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    )
    ''',
    '''
    CREATE TABLE ${DbTables.watchlistItems} (
      watchlist_id INTEGER NOT NULL REFERENCES ${DbTables.watchlist}(id) ON DELETE CASCADE,
      thscode TEXT NOT NULL,
      sort_order INTEGER NOT NULL DEFAULT 0,
      pinned INTEGER NOT NULL DEFAULT 0,
      added_at INTEGER NOT NULL,
      PRIMARY KEY (watchlist_id, thscode)
    )
    ''',
    'CREATE INDEX idx_watchlist_item_thscode ON ${DbTables.watchlistItems}(thscode)',
    '''
    CREATE TABLE ${DbTables.quoteSnapshots} (
      thscode TEXT PRIMARY KEY,
      timestamp INTEGER,
      last_price REAL,
      price_change REAL,
      price_change_ratio_pct REAL,
      open_price REAL,
      high_price REAL,
      low_price REAL,
      prev_price REAL,
      volume REAL,
      turnover REAL,
      cached_at INTEGER NOT NULL,
      stale INTEGER NOT NULL DEFAULT 0
    )
    ''',
    '''
    CREATE TABLE ${DbTables.klines} (
      thscode TEXT NOT NULL,
      interval TEXT NOT NULL,
      adjust TEXT NOT NULL,
      date_ms INTEGER NOT NULL,
      open_price REAL,
      high_price REAL,
      low_price REAL,
      close_price REAL,
      volume REAL,
      turnover REAL,
      cached_at INTEGER NOT NULL,
      PRIMARY KEY (thscode, interval, adjust, date_ms)
    )
    ''',
    'CREATE INDEX idx_kline_thscode_interval ON ${DbTables.klines}(thscode, interval, adjust, date_ms)',
    '''
    CREATE TABLE ${DbTables.cacheMeta} (
      cache_key TEXT PRIMARY KEY,
      last_fetched_at INTEGER,
      expires_at INTEGER,
      etag TEXT,
      status TEXT NOT NULL DEFAULT 'fresh'
    )
    ''',
    '''
    CREATE TABLE ${DbTables.appSettings} (
      key TEXT PRIMARY KEY,
      value TEXT,
      updated_at INTEGER NOT NULL
    )
    ''',
  ];
}
