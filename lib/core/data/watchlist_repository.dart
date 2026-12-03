import 'package:sqflite/sqflite.dart';

import '../config/app_config.dart';
import '../config/market_clock.dart';
import '../error/app_error.dart';
import '../models/instrument.dart';
import '../models/quote.dart';
import '../network/hithink_client.dart';
import '../storage/app_database.dart';
import 'instrument_repository.dart';
import 'quote_repository.dart';

/// 一条自选股视图数据：本地排序 + 行情 + 名称。
///
/// 行情拉取失败时 [quote] 为 `null`（不阻断列表展示），名称解析失败时
/// [name] 为空串，UI 回退展示 [thscode]。
class WatchlistEntry {
  const WatchlistEntry({
    required this.thscode,
    required this.name,
    this.quote,
    this.sortOrder = 0,
    this.pinned = false,
  });

  final String thscode;
  final String name;
  final Quote? quote;
  final int sortOrder;

  /// 是否置顶（置顶项排在列表最前；拖拽只改相对顺序，不改置顶状态）。
  final bool pinned;

  WatchlistEntry copyWith({bool? pinned}) => WatchlistEntry(
    thscode: thscode,
    name: name,
    quote: quote,
    sortOrder: sortOrder,
    pinned: pinned ?? this.pinned,
  );

  /// 展示名（缺名称时回退为代码）。
  String get label => name.trim().isEmpty ? thscode : name;
}

/// 自选股仓库（`docs/data-model-and-storage.md` §2.2 / §2.3）。
///
/// - 单用户单默认列表：首次写入时自动创建 `name='自选'` 的列表，
///   所有条目挂在 [defaultListName] 对应的列表下。
/// - 所有 SQL 一律参数化，禁止字符串拼接用户输入。
/// - 时间戳统一 `DateTime.now().millisecondsSinceEpoch`。
class WatchlistRepository {
  WatchlistRepository({
    required AppDatabase database,
    required HithinkFinanceClient client,
    required InstrumentRepository instruments,
  }) : _database = database,
       _quoteRepository = QuoteRepository(client: client, database: database),
       _instruments = instruments;

  final AppDatabase _database;
  final QuoteRepository _quoteRepository;
  final InstrumentRepository _instruments;

  /// 默认自选列表名称。
  static const String defaultListName = '自选';

  // ---------------------------------------------------------------------------
  // 读
  // ---------------------------------------------------------------------------

  /// 按 `sort_order` 返回自选代码；没有列表时返回空列表。
  Future<List<String>> listCodes() async {
    final db = await _database.database;
    final listId = await _defaultListId(db);
    if (listId == null) {
      return const <String>[];
    }
    final rows = await db.query(
      DbTables.watchlistItems,
      columns: <String>['thscode'],
      where: 'watchlist_id = ?',
      whereArgs: <Object?>[listId],
      orderBy: 'pinned DESC, sort_order ASC, added_at ASC',
    );
    return rows.map((row) => row['thscode']! as String).toList(growable: false);
  }

  /// 自选数量。
  Future<int> count() async {
    final db = await _database.database;
    final listId = await _defaultListId(db);
    if (listId == null) {
      return 0;
    }
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM ${DbTables.watchlistItems} '
      'WHERE watchlist_id = ?',
      <Object?>[listId],
    );
    return (rows.first['total'] as int?) ?? 0;
  }

  /// 是否已在自选中。
  Future<bool> contains(String thscode) async {
    final db = await _database.database;
    final listId = await _defaultListId(db);
    if (listId == null) {
      return false;
    }
    final rows = await db.query(
      DbTables.watchlistItems,
      columns: <String>['thscode'],
      where: 'watchlist_id = ? AND thscode = ?',
      whereArgs: <Object?>[listId, thscode],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// 读取完整自选列表：代码 → 行情（失败降级为 `null`）→ 名称。
  Future<List<WatchlistEntry>> loadEntries() async {
    final db = await _database.database;
    final listId = await _defaultListId(db);
    if (listId == null) {
      return const <WatchlistEntry>[];
    }
    final rows = await db.query(
      DbTables.watchlistItems,
      columns: <String>['thscode', 'pinned'],
      where: 'watchlist_id = ?',
      whereArgs: <Object?>[listId],
      orderBy: 'pinned DESC, sort_order ASC, added_at ASC',
    );
    if (rows.isEmpty) {
      return const <WatchlistEntry>[];
    }
    final codes = rows
        .map((row) => row['thscode']! as String)
        .toList(growable: false);
    final pinnedByCode = <String, bool>{
      for (final row in rows)
        row['thscode']! as String: ((row['pinned'] as int?) ?? 0) == 1,
    };

    final quotes = <String, Quote>{};
    try {
      final result = await _quoteRepository.loadQuotes(codes, ttl: _quoteTtl());
      for (final quote in result.quotes) {
        quotes[quote.thscode] = quote;
      }
    } on AppException {
      // 行情失败不抛错：列表仍然展示名称与占位「--」。
    }

    final instruments = <String, Instrument>{};
    try {
      instruments.addAll(await _instruments.resolve(codes));
    } on AppException {
      // 名称解析失败同样降级为展示代码。
    }

    return <WatchlistEntry>[
      for (var i = 0; i < codes.length; i++)
        WatchlistEntry(
          thscode: codes[i],
          name: instruments[codes[i]]?.name ?? '',
          quote: quotes[codes[i]],
          sortOrder: i,
          pinned: pinnedByCode[codes[i]] ?? false,
        ),
    ];
  }

  // ---------------------------------------------------------------------------
  // 写
  // ---------------------------------------------------------------------------

  /// 加入自选（幂等）。
  ///
  /// [name] 仅作为名称兜底：本地 instruments 表没有该代码时写入一条占位，
  /// 真正的名称 / 资产类型仍以检索接口回填为准。
  Future<void> add(String thscode, {String? name}) async {
    final code = thscode.trim();
    if (code.isEmpty) {
      return;
    }
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      final listId = await _ensureListId(txn, now);
      final maxRows = await txn.rawQuery(
        'SELECT MAX(sort_order) AS max_order FROM ${DbTables.watchlistItems} '
        'WHERE watchlist_id = ?',
        <Object?>[listId],
      );
      final maxOrder = (maxRows.first['max_order'] as int?) ?? -1;
      await txn.insert(DbTables.watchlistItems, <String, Object?>{
        'watchlist_id': listId,
        'thscode': code,
        'sort_order': maxOrder + 1,
        'pinned': 0,
        'added_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      final displayName = name?.trim() ?? '';
      if (displayName.isNotEmpty) {
        await txn.insert(DbTables.instruments, <String, Object?>{
          'thscode': code,
          'ticker': code.split('.').first,
          'name': displayName,
          // 不臆测资产类型，等检索 / 详情接口回填后覆盖。
          'asset_type': AssetType.unknown.wire,
          'currency': 'CNY',
          'updated_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      await txn.update(
        DbTables.watchlist,
        <String, Object?>{'updated_at': now},
        where: 'id = ?',
        whereArgs: <Object?>[listId],
      );
    });
  }

  /// 移出自选（不存在时静默成功）。
  Future<void> remove(String thscode) async {
    final db = await _database.database;
    final listId = await _defaultListId(db);
    if (listId == null) {
      return;
    }
    await db.delete(
      DbTables.watchlistItems,
      where: 'watchlist_id = ? AND thscode = ?',
      whereArgs: <Object?>[listId, thscode],
    );
  }

  /// 置顶 / 取消置顶。置顶项永远排在未置顶项之前，拖拽不会改变置顶状态。
  Future<void> setPinned(String thscode, bool pinned) async {
    final db = await _database.database;
    final listId = await _defaultListId(db);
    if (listId == null) {
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      await txn.update(
        DbTables.watchlistItems,
        <String, Object?>{'pinned': pinned ? 1 : 0},
        where: 'watchlist_id = ? AND thscode = ?',
        whereArgs: <Object?>[listId, thscode],
      );
      await txn.update(
        DbTables.watchlist,
        <String, Object?>{'updated_at': now},
        where: 'id = ?',
        whereArgs: <Object?>[listId],
      );
    });
  }

  /// 按给定顺序重排（供 Wave 2 拖拽排序使用）。
  Future<void> reorder(List<String> orderedCodes) async {
    if (orderedCodes.isEmpty) {
      return;
    }
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    // 去重并保持首次出现顺序。
    final unique = <String>[];
    for (final code in orderedCodes) {
      if (!unique.contains(code)) {
        unique.add(code);
      }
    }
    await db.transaction((txn) async {
      final listId = await _ensureListId(txn, now);
      final batch = txn.batch();
      for (var i = 0; i < unique.length; i++) {
        batch.update(
          DbTables.watchlistItems,
          <String, Object?>{'sort_order': i},
          where: 'watchlist_id = ? AND thscode = ?',
          whereArgs: <Object?>[listId, unique[i]],
        );
      }
      batch.update(
        DbTables.watchlist,
        <String, Object?>{'updated_at': now},
        where: 'id = ?',
        whereArgs: <Object?>[listId],
      );
      await batch.commit(noResult: true);
    });
  }

  /// 清空所有自选与条目（设置页「清除自选」用）。
  Future<void> clearAll() async {
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.delete(DbTables.watchlistItems);
      await txn.delete(DbTables.watchlist);
    });
  }

  // ---------------------------------------------------------------------------
  // 内部
  // ---------------------------------------------------------------------------

  Duration _quoteTtl() => MarketClock.isTrading()
      ? AppConfig.quoteTtlTrading
      : AppConfig.quoteTtlClosed;

  /// 默认列表 id（不存在返回 `null`，读路径不建表）。
  Future<int?> _defaultListId(DatabaseExecutor db) async {
    final rows = await db.query(
      DbTables.watchlist,
      columns: <String>['id'],
      orderBy: 'sort_order ASC, id ASC',
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return rows.first['id'] as int?;
  }

  /// 默认列表 id（不存在则创建）。
  Future<int> _ensureListId(DatabaseExecutor db, int now) async {
    final existing = await _defaultListId(db);
    if (existing != null) {
      return existing;
    }
    return db.insert(DbTables.watchlist, <String, Object?>{
      'name': defaultListName,
      'sort_order': 0,
      'created_at': now,
      'updated_at': now,
    });
  }
}
