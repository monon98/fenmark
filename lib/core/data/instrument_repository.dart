import 'package:sqflite/sqflite.dart';

import '../error/app_error.dart';
import '../models/instrument.dart';
import '../network/hithink_client.dart';
import '../storage/app_database.dart';

/// 标的信息仓库：名称解析 + 本地代码表缓存（`docs/data-model-and-storage.md` §3.2）。
///
/// 行情接口不返回中文名，展示前需经此解析；搜索结果同时写库，供离线展示。
class InstrumentRepository {
  InstrumentRepository({
    required HithinkFinanceClient client,
    required AppDatabase database,
  }) : _client = client,
       _database = database;

  final HithinkFinanceClient _client;
  final AppDatabase _database;

  /// 搜索标的（远端优先，失败时回退本地模糊匹配）。
  Future<List<Instrument>> search(
    String keyword, {
    int limit = 20,
    List<String>? assetTypes,
    String? exchange,
  }) async {
    final query = keyword.trim();
    if (query.isEmpty) {
      return const <Instrument>[];
    }
    try {
      final remote = await _client.searchTickers(
        query,
        limit: limit,
        assetTypes: assetTypes,
        exchange: exchange,
      );
      if (remote.isNotEmpty) {
        await upsertAll(remote);
        return remote;
      }
      return await searchLocal(
        query,
        limit: limit,
        assetTypes: assetTypes,
        exchange: exchange,
      );
    } on AppException {
      final local = await searchLocal(
        query,
        limit: limit,
        assetTypes: assetTypes,
        exchange: exchange,
      );
      if (local.isEmpty) {
        rethrow;
      }
      return local;
    }
  }

  /// 本地模糊匹配（名称 / 代码包含关键词）。
  Future<List<Instrument>> searchLocal(
    String keyword, {
    int limit = 20,
    List<String>? assetTypes,
    String? exchange,
  }) async {
    final db = await _database.database;
    final like = '%$keyword%';
    final where = StringBuffer(
      '(name LIKE ? OR ticker LIKE ? OR thscode LIKE ?)',
    );
    final args = <Object?>[like, like, like];
    if (assetTypes != null && assetTypes.isNotEmpty) {
      final placeholders = List<String>.filled(
        assetTypes.length,
        '?',
      ).join(', ');
      where.write(' AND source_asset_type IN ($placeholders)');
      args.addAll(assetTypes);
    }
    if (exchange != null && exchange.isNotEmpty) {
      where.write(' AND exchange = ?');
      args.add(exchange);
    }
    final rows = await db.query(
      DbTables.instruments,
      where: where.toString(),
      whereArgs: args,
      limit: limit,
      // 常量字面量而非占位符：sqflite 会把 orderBy 里的 `?` 也计入绑定参数，
      // 只传 where 参数会报 "Expected 4 parameters, got 3"。
      orderBy:
          "CASE source_asset_type WHEN 'a-share' THEN 0 "
          "WHEN 'a-share-index' THEN 1 WHEN 'fund-etf' THEN 2 "
          "WHEN 'fund-lof' THEN 3 WHEN 'fund-reits' THEN 4 "
          "WHEN 'fund-otc' THEN 6 ELSE 5 END, ticker ASC",
    );
    return rows.map(_fromRow).toList(growable: false);
  }

  /// 批量按 thscode 解析名称（本地缓存 → 远端检索兜底）。
  Future<Map<String, Instrument>> resolve(List<String> thscodes) async {
    if (thscodes.isEmpty) {
      return const <String, Instrument>{};
    }
    final db = await _database.database;
    final placeholders = List.filled(thscodes.length, '?').join(',');
    final rows = await db.query(
      DbTables.instruments,
      where: 'thscode IN ($placeholders)',
      whereArgs: thscodes,
    );
    final result = <String, Instrument>{
      for (final row in rows) (row['thscode']! as String): _fromRow(row),
    };
    final missing = thscodes.where((c) => !result.containsKey(c)).toList();
    for (final code in missing) {
      try {
        final ticker = code.split('.').first;
        var hits = await _client.searchTickers(ticker, limit: 5);
        var match = hits.where((i) => i.thscode == code).firstOrNull;
        if (match == null) {
          // 指数/基金常以「纯代码」检索不到（000300 → 000300.OF 场外基金），
          // 用完整 thscode 再查一次：服务端能按 000300.SH 精确返回指数。
          hits = await _client.searchTickers(code, limit: 5);
          match = hits.where((i) => i.thscode == code).firstOrNull;
        }
        if (match != null) {
          result[code] = match;
          await upsertAll(<Instrument>[match]);
        }
      } on AppException {
        // 单个代码解析失败不阻塞整体展示（UI 回退显示代码）。
        continue;
      }
    }
    return result;
  }

  Future<void> upsertAll(List<Instrument> instruments) async {
    if (instruments.isEmpty) {
      return;
    }
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    // 全量索引一次写入 7 万多行，按 2000 行一批放进同一事务，兼顾速度与内存。
    await db.transaction((txn) async {
      for (var start = 0; start < instruments.length; start += 2000) {
        final end = (start + 2000).clamp(0, instruments.length);
        final batch = txn.batch();
        for (final item in instruments.sublist(start, end)) {
          batch.insert(DbTables.instruments, <String, Object?>{
            'thscode': item.thscode,
            'ticker': item.plainTicker,
            'name': item.name,
            'exchange': item.exchange,
            'asset_type': item.assetType.wire,
            'source_asset_type': item.sourceAssetType,
            'currency': item.currency,
            'list_date': item.listDate,
            'updated_at': item.updatedAt ?? now,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
        await batch.commit(noResult: true);
      }
    });
  }

  /// 本地标的表行数（全量索引构建进度/是否建好）。
  Future<int> countLocal() async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM ${DbTables.instruments}',
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  Instrument _fromRow(Map<String, Object?> row) => Instrument(
    thscode: row['thscode']! as String,
    ticker: row['ticker'] as String?,
    name: row['name']! as String,
    exchange: row['exchange'] as String?,
    assetType: AssetType.fromWire(row['asset_type'] as String?),
    sourceAssetType: row['source_asset_type'] as String?,
    currency: row['currency'] as String? ?? 'CNY',
    listDate: row['list_date'] as String?,
    updatedAt: row['updated_at'] as int?,
  );
}
