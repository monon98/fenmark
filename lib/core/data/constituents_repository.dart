import 'package:sqflite/sqflite.dart';

import '../models/instrument.dart';
import '../network/hithink_client.dart';
import '../storage/app_database.dart';

/// 指数成分股缓存读取结果。
class CachedConstituents {
  const CachedConstituents({required this.items, required this.updatedAt});

  final List<Instrument> items;
  final DateTime updatedAt;

  /// 是否仍在 [ConstituentsRepository.ttl] 内。
  bool isFresh(Duration ttl) => DateTime.now().difference(updatedAt) < ttl;
}

/// 指数成分股本地缓存（`index_constituents` 表）。
///
/// 成分股按指数整批返回、半年才调仓一次，名称极少变化，适合较长 TTL；
/// 实时行情仍走行情接口，不在此缓存。
class ConstituentsRepository {
  ConstituentsRepository({
    required AppDatabase database,
    required HithinkFinanceClient client,
  }) : _database = database,
       _client = client;

  final AppDatabase _database;
  final HithinkFinanceClient _client;

  /// 缓存有效期：7 天。到期后先返回旧数据、后台静默刷新。
  static const Duration ttl = Duration(days: 7);

  /// 读取缓存；没有缓存返回 null。
  Future<CachedConstituents?> read(String indexCode) async {
    final db = await _database.database;
    final rows = await db.query(
      DbTables.indexConstituents,
      columns: const <String>['thscode', 'ticker', 'name', 'updated_at'],
      where: 'index_code = ?',
      whereArgs: <Object?>[indexCode],
      orderBy: 'sort_order ASC',
    );
    if (rows.isEmpty) {
      return null;
    }
    final updatedAt = DateTime.fromMillisecondsSinceEpoch(
      (rows.first['updated_at'] as int?) ?? 0,
    );
    return CachedConstituents(
      items: <Instrument>[
        for (final row in rows)
          Instrument(
            thscode: row['thscode']! as String,
            ticker: row['ticker'] as String?,
            name: (row['name'] as String?) ?? '',
            assetType: AssetType.stock,
          ),
      ],
      updatedAt: updatedAt,
    );
  }

  /// 整表替换某个指数的成分股缓存。
  Future<void> write(String indexCode, List<Instrument> items) async {
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      await txn.delete(
        DbTables.indexConstituents,
        where: 'index_code = ?',
        whereArgs: <Object?>[indexCode],
      );
      final batch = txn.batch();
      for (var index = 0; index < items.length; index++) {
        final item = items[index];
        batch.insert(DbTables.indexConstituents, <String, Object?>{
          'index_code': indexCode,
          'thscode': item.thscode,
          'ticker': item.ticker,
          'name': item.name,
          'sort_order': index,
          'updated_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }

  /// 直接请求接口（后台刷新用）。
  Future<List<Instrument>> fetchRemote(String indexCode) {
    return _client.fetchIndexConstituents(indexCode);
  }

  /// 后台静默刷新：失败只保留旧缓存，不向 UI 抛错。
  Future<void> refreshInBackground(String indexCode) async {
    try {
      final items = await fetchRemote(indexCode);
      if (items.isNotEmpty) {
        await write(indexCode, items);
      }
    } on Object {
      // 拉取失败：下一次进入继续用旧缓存，到期前不阻塞页面。
    }
  }
}
