import 'package:sqflite/sqflite.dart';

import '../config/app_config.dart';
import '../config/market_clock.dart';
import '../config/market_indices.dart';
import '../error/app_error.dart';
import '../models/fund_extra.dart';
import '../models/instrument.dart';
import '../models/quote.dart';
import '../network/hithink_client.dart';
import '../storage/app_database.dart';
import '../../l10n/l10n.dart';
import 'instrument_repository.dart';
import 'quote_repository.dart';

/// 分组名的展示文案：内置默认名不随语言写死在数据库里，
/// 只在展示时按当前语言映射；用户自定义名称原样返回。
String watchlistGroupDisplayName(String name) => switch (name) {
  '自选' => L10n.current.watchTitle,
  '指数' => L10n.current.watchCategoryIndex,
  '基金' => L10n.current.watchCategoryFund,
  'A 股' => L10n.current.watchCategoryStock,
  _ => name,
};

/// 一条自选股视图数据：本地排序 + 行情 + 名称。
///
/// 行情拉取失败时 [quote] 为 `null`（不阻断列表展示），名称解析失败时
/// [name] 为空串，UI 回退展示 [thscode]。
class WatchlistEntry {
  const WatchlistEntry({
    required this.thscode,
    required this.name,
    this.quote,
    this.navSnapshot,
    this.sortOrder = 0,
    this.pinned = false,
    this.category = AssetType.stock,
  });

  final String thscode;
  final String name;
  final Quote? quote;

  /// 场外基金最新净值（`nav-snapshot`）；场内基金为 `null`，走 [quote]。
  final FundNavSnapshot? navSnapshot;

  final int sortOrder;

  /// 所属分组类别（由列表决定，用于详情页路由与行情来源）。
  final AssetType category;

  /// 是否置顶（置顶项排在列表最前；拖拽只改相对顺序，不改置顶状态）。
  final bool pinned;

  WatchlistEntry copyWith({
    bool? pinned,
    int? sortOrder,
    Quote? quote,
    FundNavSnapshot? navSnapshot,
  }) => WatchlistEntry(
    thscode: thscode,
    name: name,
    quote: quote ?? this.quote,
    navSnapshot: navSnapshot ?? this.navSnapshot,
    sortOrder: sortOrder ?? this.sortOrder,
    pinned: pinned ?? this.pinned,
    category: category,
  );

  /// 展示名（缺名称时回退为代码）。
  String get label => name.trim().isEmpty ? thscode : name;
}

/// 一个自选列表的摘要（列表选择器用）。
class WatchlistSummary {
  const WatchlistSummary({
    required this.id,
    required this.name,
    required this.count,
    this.category = AssetType.stock,
  });

  final int id;
  final String name;
  final int count;

  /// 分组类别（A 股 / 指数 / 基金），决定可加入的标的类型。
  final AssetType category;

  String get displayName => watchlistGroupDisplayName(name);
}

/// 一个自选分组的完整视图：分组信息 + 组内条目（已按置顶 / 排序排好）。
class WatchlistGroup {
  const WatchlistGroup({
    required this.id,
    required this.name,
    required this.category,
    required this.entries,
  });

  final int id;
  final String name;
  final AssetType category;
  final List<WatchlistEntry> entries;

  int get count => entries.length;

  String get displayName => watchlistGroupDisplayName(name);

  WatchlistGroup copyWith({List<WatchlistEntry>? entries}) => WatchlistGroup(
    id: id,
    name: name,
    category: category,
    entries: entries ?? this.entries,
  );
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
       _client = client,
       _quoteRepository = QuoteRepository(client: client, database: database),
       _instruments = instruments;

  final AppDatabase _database;
  final HithinkFinanceClient _client;
  final QuoteRepository _quoteRepository;
  final InstrumentRepository _instruments;

  /// 默认自选列表名称（旧版单列表；分类后按类别命名）。
  static const String defaultListName = '自选';

  /// 各类别的默认分组名。
  static String defaultNameFor(AssetType category) => switch (category) {
    AssetType.marketIndex => '指数',
    AssetType.fund => '基金',
    _ => 'A 股',
  };

  /// 当前激活列表 id 的设置键（`app_settings`）。
  static const String activeListKey = 'active_watchlist_id';

  /// 折叠分组 id 的设置键（逗号分隔）。
  static const String collapsedListsKey = 'watchlist_collapsed_ids';

  // ---------------------------------------------------------------------------
  // 读
  // ---------------------------------------------------------------------------

  /// 按 `sort_order` 返回自选代码；没有列表时返回空列表。
  Future<List<String>> listCodes() async {
    final db = await _database.database;
    final listId = await _activeListId(db);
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
    final listId = await _activeListId(db);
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
    // 星标语义：在任意分组里都算已加，避免「加到分组 B 后星标仍显示未加」。
    final rows = await db.query(
      DbTables.watchlistItems,
      columns: <String>['thscode'],
      where: 'thscode = ?',
      whereArgs: <Object?>[thscode],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// 读取完整自选列表：代码 → 行情（失败降级为 `null`）→ 名称。
  Future<List<WatchlistEntry>> loadEntries() async {
    final db = await _database.database;
    final listId = await _activeListId(db);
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

    final data = await _loadMarketData(codes);
    return <WatchlistEntry>[
      for (var i = 0; i < codes.length; i++)
        WatchlistEntry(
          thscode: codes[i],
          name: data.instruments[codes[i]]?.name ?? '',
          quote: data.quotes[codes[i]],
          navSnapshot: data.navSnapshots[codes[i]],
          sortOrder: i,
          pinned: pinnedByCode[codes[i]] ?? false,
          category:
              data.instruments[codes[i]]?.assetType ??
              _fallbackCategory(codes[i]),
        ),
    ];
  }

  /// 读取全部分组及其条目与行情（自选页长列表用）。
  ///
  /// 行情按代码去重后一次取数；同一代码出现在多个分组时各组的行情共用。
  Future<List<WatchlistGroup>> loadGroups() async {
    final db = await _database.database;
    final listRows = await db.query(
      DbTables.watchlist,
      columns: const <String>['id', 'name', 'category'],
      orderBy: 'sort_order ASC, id ASC',
    );
    if (listRows.isEmpty) {
      return const <WatchlistGroup>[];
    }
    final itemRows = await db.query(
      DbTables.watchlistItems,
      columns: const <String>['watchlist_id', 'thscode', 'pinned'],
      orderBy: 'pinned DESC, sort_order ASC, added_at ASC',
    );
    final codes = <String>[];
    final seen = <String>{};
    for (final row in itemRows) {
      final code = row['thscode']! as String;
      if (seen.add(code)) {
        codes.add(code);
      }
    }
    final data = codes.isEmpty
        ? (
            instruments: const <String, Instrument>{},
            quotes: const <String, Quote>{},
            navSnapshots: const <String, FundNavSnapshot>{},
          )
        : await _loadMarketData(codes);
    final entriesByList = <int, List<WatchlistEntry>>{
      for (final row in listRows) row['id']! as int: <WatchlistEntry>[],
    };
    for (final row in itemRows) {
      final listId = row['watchlist_id']! as int;
      final entries = entriesByList[listId];
      if (entries == null) {
        continue;
      }
      final code = row['thscode']! as String;
      entries.add(
        WatchlistEntry(
          thscode: code,
          name: data.instruments[code]?.name ?? '',
          quote: data.quotes[code],
          navSnapshot: data.navSnapshots[code],
          sortOrder: entries.length,
          pinned: ((row['pinned'] as int?) ?? 0) == 1,
          category:
              data.instruments[code]?.assetType ?? _fallbackCategory(code),
        ),
      );
    }
    return <WatchlistGroup>[
      for (final row in listRows)
        WatchlistGroup(
          id: row['id']! as int,
          name: (row['name'] as String?) ?? defaultListName,
          category: AssetType.fromWire((row['category'] as String?) ?? ''),
          entries: List<WatchlistEntry>.unmodifiable(
            entriesByList[row['id']! as int]!,
          ),
        ),
    ];
  }

  /// 名称 / 类型解析 + 三类行情批量取数（失败降级为空，不阻断展示）。
  Future<
    ({
      Map<String, Instrument> instruments,
      Map<String, Quote> quotes,
      Map<String, FundNavSnapshot> navSnapshots,
    })
  >
  _loadMarketData(List<String> codes) async {
    // 名称与类型先解析：行情要按代码真实类型分组取数。
    final instruments = <String, Instrument>{};
    try {
      instruments.addAll(await _instruments.resolve(codes));
    } on AppException {
      // 名称解析失败降级为展示代码，不影响行情。
    }
    final types = <String, AssetType>{
      for (final code in codes)
        code: instruments[code]?.assetType ?? _fallbackCategory(code),
    };
    final data = await _fetchMarketData(codes, types);
    return (
      instruments: instruments,
      quotes: data.quotes,
      navSnapshots: data.navSnapshots,
    );
  }

  /// 只取行情 / 净值（按代码类型分组，失败的分支静默降级保留空 map）。
  ///
  /// 只请求有快照行情的类型：A 股快照、指数快照、场内基金快照、场外基金净值；
  /// 债券 / 期货 / 期权 / 外汇等没有快照行情的类型直接跳过，不混入批量请求
  /// 以免整批失败。
  Future<
    ({Map<String, Quote> quotes, Map<String, FundNavSnapshot> navSnapshots})
  >
  _fetchMarketData(
    List<String> codes,
    Map<String, AssetType> types, {
    bool forceRefresh = false,
  }) async {
    final stockCodes = <String>[];
    final indexCodes = <String>[];
    final fundCodes = <String>[];
    for (final code in codes) {
      final type = types[code];
      if (type == AssetType.marketIndex) {
        indexCodes.add(code);
      } else if (type == AssetType.fund) {
        fundCodes.add(code);
      } else if (type == AssetType.stock && _aShareCode.hasMatch(code)) {
        stockCodes.add(code);
      }
    }

    final quotes = <String, Quote>{};
    void merge(List<Quote> fetched) {
      for (final quote in fetched) {
        quotes[quote.thscode] = quote;
      }
    }

    if (stockCodes.isNotEmpty) {
      try {
        merge(
          (await _quoteRepository.loadQuotes(
            stockCodes,
            ttl: _quoteTtl(),
            forceRefresh: forceRefresh,
          )).quotes,
        );
      } on AppException {
        // 行情失败不抛错：列表仍然展示名称与占位「--」。
      }
    }
    if (indexCodes.isNotEmpty) {
      try {
        merge(
          (await _quoteRepository.loadQuotes(
            indexCodes,
            isIndex: true,
            ttl: _quoteTtl(),
            forceRefresh: forceRefresh,
          )).quotes,
        );
      } on AppException {
        // 同上。
      }
    }
    // 场内基金才有快照（`/api/fund/market/snapshot`）；场外 `.OF` 无行情，
    // 若混进批量请求会让整批失败，这里显式剔除。
    final tradableFunds = <String>[
      for (final code in fundCodes)
        if (code.endsWith('.SH') || code.endsWith('.SZ')) code,
    ];
    if (tradableFunds.isNotEmpty) {
      try {
        merge(await _client.fetchFundSnapshots(tradableFunds));
      } on AppException {
        // 同上。
      }
    }
    // 场外基金没有行情快照，改取最新净值（单批 ≤20）。
    final navSnapshots = <String, FundNavSnapshot>{};
    final otcFunds = <String>[
      for (final code in fundCodes)
        if (code.endsWith('.OF')) code,
    ];
    if (otcFunds.isNotEmpty) {
      try {
        navSnapshots.addAll(await _client.fetchFundNavSnapshots(otcFunds));
      } on AppException {
        // 同上：净值失败时列表仍展示名称。
      }
    }

    return (quotes: quotes, navSnapshots: navSnapshots);
  }

  static final RegExp _aShareCode = RegExp(
    r'^\d{6}\.(SH|SZ|BJ)$',
    caseSensitive: false,
  );

  /// 自选条目的行情类型：只返回有快照 / 净值接口的类别，其余返回 `null` 跳过。
  static AssetType? _quoteTypeOf(WatchlistEntry entry) {
    final code = entry.thscode.toUpperCase();
    switch (entry.category) {
      case AssetType.marketIndex:
        return AssetType.marketIndex;
      case AssetType.fund:
        if (code.endsWith('.OF') ||
            code.endsWith('.SH') ||
            code.endsWith('.SZ')) {
          return AssetType.fund;
        }
        return null;
      case AssetType.stock:
        return _aShareCode.hasMatch(code) ? AssetType.stock : null;
      case AssetType.bond:
      case AssetType.futures:
      case AssetType.option:
      case AssetType.forex:
      case AssetType.unknown:
        return null;
    }
  }

  /// 自动刷新用：只按现有条目类别重取行情 / 净值，不重查数据库与名称。
  ///
  /// - 只刷新有行情接口的类型，债券 / 期货 / 期权 / 外汇等直接跳过；
  /// - 取数成功的代码替换为新值，失败或未返回的代码保留旧值；
  /// - 行情按代码去重，同一代码出现在多个分组时共用结果。
  Future<List<WatchlistGroup>> refreshGroupQuotes(
    List<WatchlistGroup> groups,
  ) async {
    final codes = <String>[];
    final types = <String, AssetType>{};
    for (final group in groups) {
      for (final entry in group.entries) {
        if (types.containsKey(entry.thscode)) {
          continue;
        }
        final type = _quoteTypeOf(entry);
        if (type == null) {
          continue;
        }
        types[entry.thscode] = type;
        codes.add(entry.thscode);
      }
    }
    if (codes.isEmpty) {
      return groups;
    }
    final data = await _fetchMarketData(codes, types, forceRefresh: true);
    if (data.quotes.isEmpty && data.navSnapshots.isEmpty) {
      return groups;
    }
    return <WatchlistGroup>[
      for (final group in groups)
        group.copyWith(
          entries: List<WatchlistEntry>.unmodifiable(<WatchlistEntry>[
            for (final entry in group.entries)
              entry.copyWith(
                quote: data.quotes[entry.thscode],
                navSnapshot: data.navSnapshots[entry.thscode],
              ),
          ]),
        ),
    ];
  }

  /// 代码类型兜底：解析不到 instrument 时按后缀判断，供列表行显示类别。
  static AssetType _fallbackCategory(String code) {
    if (isMarketIndexCode(code)) {
      return AssetType.marketIndex;
    }
    if (code.endsWith('.OF')) {
      return AssetType.fund;
    }
    return AssetType.stock;
  }

  // ---------------------------------------------------------------------------
  // 写
  // ---------------------------------------------------------------------------

  /// 加入自选（幂等）。
  ///
  /// [name] 仅作为名称兜底：本地 instruments 表没有该代码时写入一条占位，
  /// 真正的名称 / 资产类型仍以检索接口回填为准。
  /// 所有分组内的自选条目（仅代码/名称/类别，不含行情），供跨分组选择器使用。
  ///
  /// 同一代码出现在多个分组时去重，类别取任一所属分组。
  Future<List<WatchlistEntry>> loadAllEntries() async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      'SELECT i.thscode AS thscode, MAX(i.pinned) AS pinned, '
      'MIN(i.sort_order) AS sort_order, MAX(w.category) AS category '
      'FROM ${DbTables.watchlistItems} i '
      'JOIN ${DbTables.watchlist} w ON w.id = i.watchlist_id '
      'GROUP BY i.thscode '
      'ORDER BY pinned DESC, sort_order ASC, i.thscode ASC',
    );
    if (rows.isEmpty) {
      return const <WatchlistEntry>[];
    }
    final codes = <String>[for (final row in rows) row['thscode']! as String];
    final byCode = <String, Map<String, Object?>>{
      for (final row in rows) row['thscode']! as String: row,
    };
    final instruments = <String, Instrument>{};
    try {
      instruments.addAll(await _instruments.resolve(codes));
    } on AppException {
      // 名称解析失败降级为展示代码，不影响选择。
    }
    return [
      for (final code in codes)
        WatchlistEntry(
          thscode: code,
          name: instruments[code]?.name ?? code,
          category: AssetType.fromWire(
            (byCode[code]!['category'] as String?) ?? '',
          ),
          pinned: ((byCode[code]!['pinned'] as int?) ?? 0) == 1,
          sortOrder: (byCode[code]!['sort_order'] as int?) ?? 0,
        ),
    ];
  }

  Future<void> add(
    String thscode, {
    String? name,
    AssetType category = AssetType.stock,
    int? listId,
  }) async {
    final code = thscode.trim();
    if (code.isEmpty) {
      return;
    }
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      final targetId =
          listId ?? await _ensureListIdForCategory(txn, now, category);
      final maxRows = await txn.rawQuery(
        'SELECT MAX(sort_order) AS max_order FROM ${DbTables.watchlistItems} '
        'WHERE watchlist_id = ?',
        <Object?>[listId],
      );
      final maxOrder = (maxRows.first['max_order'] as int?) ?? -1;
      await txn.insert(DbTables.watchlistItems, <String, Object?>{
        'watchlist_id': targetId,
        'thscode': code,
        'sort_order': maxOrder + 1,
        'pinned': 0,
        'added_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      await _insertPlaceholderInstrument(
        txn,
        code,
        name: name?.trim() ?? '',
        category: category,
        now: now,
      );
      await txn.update(
        DbTables.watchlist,
        <String, Object?>{'updated_at': now},
        where: 'id = ?',
        whereArgs: <Object?>[targetId],
      );
    });
  }

  /// 撤销删除：把 [entry] 放回指定分组（默认当前激活分组），保留置顶状态与
  /// 原始排序位置。返回实际写入的分组 id。
  ///
  /// 顺序由调用方随后按完整列表调用 [reorder] 归一化；删除会跨分组生效，
  /// 撤销只恢复到目标分组（避免把条目复制到所有曾属分组）。
  Future<int> restoreEntry(WatchlistEntry entry, {int? listId}) async {
    final code = entry.thscode.trim();
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (code.isEmpty) {
      return _ensureListIdForCategory(db, now, entry.category);
    }
    return db.transaction((txn) async {
      int? targetId = listId;
      if (targetId != null) {
        final exists = await txn.query(
          DbTables.watchlist,
          columns: const <String>['id'],
          where: 'id = ?',
          whereArgs: <Object?>[targetId],
          limit: 1,
        );
        if (exists.isEmpty) {
          targetId = null;
        }
      }
      targetId ??= await _ensureListIdForCategory(txn, now, entry.category);
      await txn.insert(DbTables.watchlistItems, <String, Object?>{
        'watchlist_id': targetId,
        'thscode': code,
        'sort_order': entry.sortOrder,
        'pinned': entry.pinned ? 1 : 0,
        'added_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      await _insertPlaceholderInstrument(
        txn,
        code,
        name: entry.name.trim(),
        category: entry.category,
        now: now,
      );
      await txn.update(
        DbTables.watchlist,
        <String, Object?>{'updated_at': now},
        where: 'id = ?',
        whereArgs: <Object?>[targetId],
      );
      return targetId;
    });
  }

  /// 写入占位标的（名称/类别兜底），已有记录时不覆盖检索回填的数据。
  Future<void> _insertPlaceholderInstrument(
    DatabaseExecutor txn,
    String code, {
    required String name,
    required AssetType category,
    required int now,
  }) async {
    if (name.isEmpty) {
      return;
    }
    await txn.insert(DbTables.instruments, <String, Object?>{
      'thscode': code,
      'ticker': code.split('.').first,
      'name': name,
      // 调用方已声明类别（加入/撤销入口来自对应类别）。
      'asset_type': category.wire,
      'currency': 'CNY',
      'updated_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  /// 移出自选（不存在时静默成功）。
  ///
  /// 星标语义是「在任意分组里都算已加」，故这里跨全部分组删除。
  Future<void> remove(String thscode) async {
    final db = await _database.database;
    await db.delete(
      DbTables.watchlistItems,
      where: 'thscode = ?',
      whereArgs: <Object?>[thscode],
    );
  }

  /// 从指定分组移出单个条目（不影响同代码在其他分组里的记录）。
  Future<void> removeFromList(int listId, String thscode) async {
    final db = await _database.database;
    await db.delete(
      DbTables.watchlistItems,
      where: 'watchlist_id = ? AND thscode = ?',
      whereArgs: <Object?>[listId, thscode],
    );
  }

  /// 置顶 / 取消置顶。置顶项永远排在未置顶项之前，拖拽不会改变置顶状态。
  Future<void> setPinned(String thscode, bool pinned) async {
    final db = await _database.database;
    final listId = await _activeListId(db);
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

  /// 在指定分组内设置置顶状态。
  Future<void> setPinnedInList(int listId, String thscode, bool pinned) async {
    final db = await _database.database;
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

  /// 在指定分组内按给定顺序重排条目（只影响该分组）。
  Future<void> reorderInList(int listId, List<String> orderedCodes) async {
    if (orderedCodes.isEmpty) {
      return;
    }
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final unique = <String>[];
    for (final code in orderedCodes) {
      if (!unique.contains(code)) {
        unique.add(code);
      }
    }
    await db.transaction((txn) async {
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

  /// 读取折叠的分组 id。
  Future<Set<int>> loadCollapsedListIds() async {
    final db = await _database.database;
    final rows = await db.query(
      DbTables.appSettings,
      columns: const <String>['value'],
      where: 'key = ?',
      whereArgs: const <Object?>[collapsedListsKey],
      limit: 1,
    );
    if (rows.isEmpty) {
      return const <int>{};
    }
    final raw = rows.first['value'];
    if (raw is! String || raw.trim().isEmpty) {
      return const <int>{};
    }
    return <int>{for (final part in raw.split(',')) ?int.tryParse(part.trim())};
  }

  /// 保存折叠的分组 id（空集合时删除设置项）。
  Future<void> saveCollapsedListIds(Set<int> ids) async {
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (ids.isEmpty) {
      await _clearSetting(db, collapsedListsKey);
      return;
    }
    final sorted = ids.toList()..sort();
    await _writeSetting(db, collapsedListsKey, sorted.join(','), now);
  }

  // ---------------------------------------------------------------------------
  // 多列表（分组）
  // ---------------------------------------------------------------------------

  /// 所有自选列表 + 当前激活 id（无列表时 activeId 为 `null`）。
  Future<({List<WatchlistSummary> lists, int? activeId})>
  listWatchlists() async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      'SELECT w.id AS id, w.name AS name, w.category AS category, '
      'COUNT(i.thscode) AS cnt '
      'FROM ${DbTables.watchlist} w '
      'LEFT JOIN ${DbTables.watchlistItems} i ON i.watchlist_id = w.id '
      'GROUP BY w.id, w.name, w.category, w.sort_order '
      'ORDER BY w.sort_order ASC, w.id ASC',
    );
    final lists = <WatchlistSummary>[
      for (final row in rows)
        WatchlistSummary(
          id: row['id']! as int,
          name: (row['name'] as String?) ?? defaultListName,
          count: (row['cnt'] as int?) ?? 0,
          category: AssetType.fromWire((row['category'] as String?) ?? ''),
        ),
    ];
    return (lists: lists, activeId: await _activeListId(db));
  }

  /// 首次启动（本地一个分组都没有）时播种默认「指数」分组。
  ///
  /// 只在分组表为空时写入：用户已有任何分组就完全不动，重复调用无副作用。
  Future<void> seedDefaultsIfNeeded() async {
    final db = await _database.database;
    final existing = await db.query(
      DbTables.watchlist,
      columns: const <String>['id'],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      final again = await txn.query(
        DbTables.watchlist,
        columns: const <String>['id'],
        limit: 1,
      );
      if (again.isNotEmpty) {
        return;
      }
      final id = await txn.insert(DbTables.watchlist, <String, Object?>{
        'name': '指数',
        'category': AssetType.marketIndex.wire,
        'sort_order': 0,
        'created_at': now,
        'updated_at': now,
      });
      await _writeSetting(txn, activeListKey, '$id', now);
      final seeds = kMarketIndices.take(3).toList();
      for (var index = 0; index < seeds.length; index++) {
        final def = seeds[index];
        await txn.insert(DbTables.watchlistItems, <String, Object?>{
          'watchlist_id': id,
          'thscode': def.code,
          'sort_order': index,
          'pinned': 0,
          'added_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
        await txn.insert(DbTables.instruments, <String, Object?>{
          'thscode': def.code,
          'ticker': def.code.split('.').first,
          'name': def.name,
          'asset_type': AssetType.marketIndex.wire,
          'currency': 'CNY',
          'updated_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    });
  }

  /// 新建列表（排在最后）并切换过去；[category] 决定该分组接受的标的类别。
  Future<int> createList(
    String name, {
    AssetType category = AssetType.stock,
  }) async {
    final trimmed = name.trim();
    final effectiveName = trimmed.isEmpty ? defaultNameFor(category) : trimmed;
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    return db.transaction((txn) async {
      // 幂等：同类别下同名分组直接复用，避免快速连点/并发加入时建出两个「A 股」。
      final same = await txn.query(
        DbTables.watchlist,
        columns: const <String>['id'],
        where: 'category = ? AND name = ?',
        whereArgs: <Object?>[category.wire, effectiveName],
        limit: 1,
      );
      if (same.isNotEmpty) {
        final id = same.first['id']! as int;
        await _writeSetting(txn, activeListKey, '$id', now);
        return id;
      }
      final maxRows = await txn.rawQuery(
        'SELECT MAX(sort_order) AS max_order FROM ${DbTables.watchlist}',
      );
      final maxOrder = (maxRows.first['max_order'] as int?) ?? -1;
      final id = await txn.insert(DbTables.watchlist, <String, Object?>{
        'name': effectiveName,
        'category': category.wire,
        'sort_order': maxOrder + 1,
        'created_at': now,
        'updated_at': now,
      });
      await _writeSetting(txn, activeListKey, '$id', now);
      return id;
    });
  }

  /// 按给定顺序重写分组 `sort_order`（只影响展示顺序，不动条目）。
  Future<void> reorderLists(List<int> orderedIds) async {
    if (orderedIds.isEmpty) {
      return;
    }
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.transaction((txn) async {
      for (var index = 0; index < orderedIds.length; index++) {
        await txn.update(
          DbTables.watchlist,
          <String, Object?>{'sort_order': index, 'updated_at': now},
          where: 'id = ?',
          whereArgs: <Object?>[orderedIds[index]],
        );
      }
    });
  }

  /// 重命名列表。
  Future<void> renameList(int id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return;
    }
    final db = await _database.database;
    await db.update(
      DbTables.watchlist,
      <String, Object?>{
        'name': trimmed,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  /// 切换激活列表（不存在则忽略）。
  Future<void> activateList(int id) async {
    final db = await _database.database;
    final exists = await db.query(
      DbTables.watchlist,
      columns: const <String>['id'],
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (exists.isEmpty) {
      return;
    }
    await _writeSetting(
      db,
      activeListKey,
      '$id',
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// 删除列表及其条目；激活列表被删时回退到剩余列表中的第一个。
  Future<void> deleteList(int id) async {
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.delete(
        DbTables.watchlistItems,
        where: 'watchlist_id = ?',
        whereArgs: <Object?>[id],
      );
      await txn.delete(
        DbTables.watchlist,
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
      final remaining = await txn.query(
        DbTables.watchlist,
        columns: const <String>['id'],
        orderBy: 'sort_order ASC, id ASC',
        limit: 1,
      );
      if (remaining.isEmpty) {
        await _clearSetting(txn, activeListKey);
      } else {
        await _writeSetting(
          txn,
          activeListKey,
          '${remaining.first['id']}',
          DateTime.now().millisecondsSinceEpoch,
        );
      }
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

  /// 读取 `app_settings` 中的激活列表 id；不存在/指向已删列表时回退第一个列表。
  ///
  /// [createIfMissing] 为真时（写路径）没有列表就建默认「自选」，读路径不建表。
  Future<int?> _activeListId(
    DatabaseExecutor db, {
    bool createIfMissing = false,
    int? now,
  }) async {
    final settingRows = await db.query(
      DbTables.appSettings,
      columns: const <String>['value'],
      where: 'key = ?',
      whereArgs: const <Object?>[activeListKey],
      limit: 1,
    );
    final raw = settingRows.isEmpty ? null : settingRows.first['value'];
    final wanted = raw is String ? int.tryParse(raw) : null;
    if (wanted != null) {
      final exists = await db.query(
        DbTables.watchlist,
        columns: const <String>['id'],
        where: 'id = ?',
        whereArgs: <Object?>[wanted],
        limit: 1,
      );
      if (exists.isNotEmpty) {
        return wanted;
      }
    }
    final first = await db.query(
      DbTables.watchlist,
      columns: const <String>['id'],
      orderBy: 'sort_order ASC, id ASC',
      limit: 1,
    );
    if (first.isNotEmpty) {
      return first.first['id'] as int?;
    }
    if (!createIfMissing) {
      return null;
    }
    final ts = now ?? DateTime.now().millisecondsSinceEpoch;
    final id = await db.insert(DbTables.watchlist, <String, Object?>{
      'name': defaultNameFor(AssetType.stock),
      'category': AssetType.stock.wire,
      'sort_order': 0,
      'created_at': ts,
      'updated_at': ts,
    });
    await _writeSetting(db, activeListKey, '$id', ts);
    return id;
  }

  /// 列表类别（缺列/未知一律当 A 股）。
  Future<AssetType> _listCategory(DatabaseExecutor db, int listId) async {
    final rows = await db.query(
      DbTables.watchlist,
      columns: const <String>['category'],
      where: 'id = ?',
      whereArgs: <Object?>[listId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return AssetType.stock;
    }
    return AssetType.fromWire((rows.first['category'] as String?) ?? '');
  }

  /// 取/建指定类别的列表：优先当前激活列表（类别匹配），否则第一个同类列表，
  /// 都不存在才新建并激活。添加自选时调用，避免把基金塞进 A 股分组。
  Future<int> _ensureListIdForCategory(
    DatabaseExecutor db,
    int now,
    AssetType category,
  ) async {
    final active = await _activeListId(db);
    if (active != null && await _listCategory(db, active) == category) {
      return active;
    }
    final same = await db.query(
      DbTables.watchlist,
      columns: const <String>['id'],
      where: 'category = ?',
      whereArgs: <Object?>[category.wire],
      orderBy: 'sort_order ASC, id ASC',
      limit: 1,
    );
    if (same.isNotEmpty) {
      final id = same.first['id']! as int;
      await _writeSetting(db, activeListKey, '$id', now);
      return id;
    }
    final maxRows = await db.rawQuery(
      'SELECT MAX(sort_order) AS max_order FROM ${DbTables.watchlist}',
    );
    final maxOrder = (maxRows.first['max_order'] as int?) ?? -1;
    final id = await db.insert(DbTables.watchlist, <String, Object?>{
      'name': defaultNameFor(category),
      'category': category.wire,
      'sort_order': maxOrder + 1,
      'created_at': now,
      'updated_at': now,
    });
    await _writeSetting(db, activeListKey, '$id', now);
    return id;
  }

  /// 写激活列表 id（不存在则创建）。
  Future<int> _ensureListId(DatabaseExecutor db, int now) async {
    final existing = await _activeListId(db, createIfMissing: true, now: now);
    return existing!;
  }

  Future<void> _writeSetting(
    DatabaseExecutor db,
    String key,
    String value,
    int now,
  ) async {
    await db.insert(DbTables.appSettings, <String, Object?>{
      'key': key,
      'value': value,
      'updated_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> _clearSetting(DatabaseExecutor db, String key) {
    return db.delete(
      DbTables.appSettings,
      where: 'key = ?',
      whereArgs: <Object?>[key],
    );
  }
}
