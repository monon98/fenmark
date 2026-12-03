import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../config/app_config.dart';
import '../error/app_error.dart';
import '../models/valuation.dart';
import '../models/kline.dart';
import '../models/quote.dart';
import '../network/hithink_client.dart';
import '../storage/app_database.dart';

/// 一次行情读取的结果，带上「来源 / 时效 / 网络错误」，供 UI 展示离线与过期提示。
class QuoteResult {
  const QuoteResult({
    required this.quotes,
    this.asOf,
    this.fromCache = false,
    this.stale = false,
    this.error,
  });

  final List<Quote> quotes;

  /// 数据就绪时间（服务端 timestamp，缺省取缓存时间）。
  final DateTime? asOf;

  /// 是否完全来自本地缓存（未发起网络请求）。
  final bool fromCache;

  /// 网络失败后回退到缓存 → 需要提示「数据可能过时」。
  final bool stale;

  /// 网络错误（`stale == true` 时非空），UI 只做降级提示，不弹错误页。
  final AppError? error;

  bool get isEmpty => quotes.isEmpty;
}

/// 行情仓库：**缓存优先**（`docs/data-model-and-storage.md` §4 缓存策略）。
///
/// 读取顺序：
/// 1. 本地 SQLite 有未过期数据 → 直接返回（`fromCache = true`）。
/// 2. 否则请求远端 → 写库（`stale = 0`）→ 返回。
/// 3. 远端失败但本地有数据 → 返回缓存并标记 `stale = true, error = ...`。
/// 4. 远端失败且本地无数据 → 抛出 [AppException]。
/// 缓存概览：行数 + 最近一次写入时间。
typedef CacheStats = ({int quoteCount, int barCount, DateTime? updatedAt});

/// 过期清理结果：本次删除的行数。
typedef PruneResult = ({int deletedQuotes, int deletedBars});

class QuoteRepository {
  QuoteRepository({
    required HithinkFinanceClient client,
    required AppDatabase database,
  }) : _client = client,
       _database = database;

  final HithinkFinanceClient _client;
  final AppDatabase _database;

  // ---------------------------------------------------------------------------
  // 快照
  // ---------------------------------------------------------------------------

  /// 读取一批标的的最新行情。
  Future<QuoteResult> loadQuotes(
    List<String> thscodes, {
    required Duration ttl,
    bool isIndex = false,
    bool forceRefresh = false,
  }) async {
    if (thscodes.isEmpty) {
      return const QuoteResult(quotes: <Quote>[]);
    }
    final cached = forceRefresh
        ? const <Quote>[]
        : await _readCachedQuotes(thscodes);
    if (!forceRefresh &&
        cached.length == thscodes.length &&
        !_isExpired(cached, ttl)) {
      return QuoteResult(
        quotes: _sortByRequest(cached, thscodes),
        asOf: _asOf(cached),
        fromCache: true,
      );
    }

    try {
      final fresh = isIndex
          ? await _client.fetchIndexQuotes(thscodes)
          : await _client.fetchQuotes(thscodes);
      await _writeQuotes(fresh);
      return QuoteResult(
        quotes: _sortByRequest(fresh, thscodes),
        asOf: _asOf(fresh),
      );
    } on AppException catch (e) {
      if (cached.isNotEmpty) {
        return QuoteResult(
          quotes: _sortByRequest(cached, thscodes),
          asOf: _asOf(cached),
          fromCache: true,
          stale: true,
          error: e.error,
        );
      }
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // K 线
  // ---------------------------------------------------------------------------

  /// 读取单标的 K 线（`docs/api-contract.md` §3.2）。
  Future<QuoteResult> loadHistory(
    String thscode, {
    required DateTime start,
    required DateTime end,
    required Duration ttl,
    AdjustType adjust = AdjustType.forward,
    KlineInterval interval = KlineInterval.day,
    bool forceRefresh = false,
  }) async {
    final cached = forceRefresh
        ? const <Quote>[]
        : await _readCachedBars(thscode, start, end, interval, adjust);
    if (!forceRefresh &&
        cached.isNotEmpty &&
        !_isExpired(cached, ttl) &&
        _coversRange(cached, start, end, interval)) {
      return QuoteResult(quotes: cached, asOf: _asOf(cached), fromCache: true);
    }

    try {
      // 单标的接口只支持日 K（§3.2），周/月必须走批量接口兜底（§3.3）。
      final bars = interval == KlineInterval.day
          ? await _client.fetchHistory(
              thscode,
              start: start,
              end: end,
              adjust: adjust,
            )
          : (await _client.fetchHistoryBatch(
                  [thscode],
                  start: start,
                  end: end,
                  interval: interval,
                  adjust: adjust,
                ))[thscode] ??
                const <Kline>[];
      await _writeBars(bars);
      final quotes = bars.map(_klineToQuote).toList(growable: false);
      return QuoteResult(quotes: quotes, asOf: _asOf(quotes));
    } on AppException catch (e) {
      if (cached.isNotEmpty) {
        return QuoteResult(
          quotes: cached,
          asOf: _asOf(cached),
          fromCache: true,
          stale: true,
          error: e.error,
        );
      }
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // 估值
  // ---------------------------------------------------------------------------

  /// 批量读取估值快照（详情页「估值」区块）。
  ///
  /// 估值不落库：接口没有历史序列、指标随财报与收盘价低频变化，缓存收益低于维护成本。
  /// [forceRefresh] 仅为与 [loadQuotes] / [loadHistory] 的调用方保持一致，当前没有缓存可跳过。
  ///
  /// 失败时返回空 Map 而非抛异常：估值属于增强信息，不应让整页进入错误态。
  Future<Map<String, Valuation>> loadValuations(
    List<String> thscodes, {
    bool forceRefresh = false,
  }) async {
    if (thscodes.isEmpty) {
      return const <String, Valuation>{};
    }
    try {
      return await _client.fetchValuations(thscodes);
    } catch (error) {
      // 技术细节只进日志；UI 侧根据空 Map 隐藏区块，不展示错误。
      debugPrint('loadValuations 失败，详情页隐藏估值区块：$error');
      return const <String, Valuation>{};
    }
  }

  /// 本地缓存概览（设置页「本地缓存」卡片用）。
  ///
  /// 只统计行数，不做体积估算：SQLite 的表级体积需要逐页遍历，
  /// 对「缓存是否该清了」这个决策没有信息增量。
  Future<CacheStats> cacheStats() async {
    final db = await _database.database;
    final quoteRows = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM ${DbTables.quoteSnapshots}',
    );
    final barRows = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM ${DbTables.klines}',
    );
    final latest = await db.rawQuery(
      'SELECT MAX(cached_at) AS t FROM ${DbTables.klines}',
    );
    final quoteLatest = await db.rawQuery(
      'SELECT MAX(cached_at) AS t FROM ${DbTables.quoteSnapshots}',
    );
    final barTs = latest.first['t'] as int?;
    final quoteTs = quoteLatest.first['t'] as int?;
    final newest = [barTs, quoteTs].whereType<int>().fold<int?>(
      null,
      (acc, v) => acc == null || v > acc ? v : acc,
    );
    return (
      quoteCount: (quoteRows.first['n'] as int?) ?? 0,
      barCount: (barRows.first['n'] as int?) ?? 0,
      updatedAt: newest == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(newest),
    );
  }

  /// 删除超过 [AppConfig.cacheRetentionDays] 的缓存（启动时调用一次）。
  ///
  /// 只按 `cached_at` 裁剪、不触碰 `watchlist` / `app_settings`：
  /// 自选和设置是用户数据，缓存是可以重新拉取的派生数据。
  Future<PruneResult> pruneExpired({DateTime? now}) async {
    final cutoff = (now ?? DateTime.now())
        .subtract(const Duration(days: AppConfig.cacheRetentionDays))
        .millisecondsSinceEpoch;
    final db = await _database.database;
    final deletedQuotes = await db.delete(
      DbTables.quoteSnapshots,
      where: 'cached_at < ?',
      whereArgs: [cutoff],
    );
    final deletedBars = await db.delete(
      DbTables.klines,
      where: 'cached_at < ?',
      whereArgs: [cutoff],
    );
    return (deletedQuotes: deletedQuotes, deletedBars: deletedBars);
  }

  /// 仅清行情快照（保留 K 线，适合「价格不动了」的轻量重置）。
  Future<void> clearQuotes() async {
    final db = await _database.database;
    await db.delete(DbTables.quoteSnapshots);
  }

  /// 仅清 K 线缓存。
  Future<void> clearBars() async {
    final db = await _database.database;
    await db.delete(DbTables.klines);
  }

  /// 清空行情缓存（设置页「清除缓存」用）。
  Future<void> clearCache() async {
    final db = await _database.database;
    await db.delete(DbTables.quoteSnapshots);
    await db.delete(DbTables.klines);
    await db.delete(DbTables.cacheMeta);
  }

  // ---------------------------------------------------------------------------
  // 内部：缓存读写
  // ---------------------------------------------------------------------------

  Future<List<Quote>> _readCachedQuotes(List<String> thscodes) async {
    final db = await _database.database;
    final placeholders = List.filled(thscodes.length, '?').join(',');
    final rows = await db.query(
      DbTables.quoteSnapshots,
      where: 'thscode IN ($placeholders)',
      whereArgs: thscodes,
    );
    return rows.map(_quoteFromRow).toList(growable: false);
  }

  Future<void> _writeQuotes(List<Quote> quotes) async {
    final db = await _database.database;
    final batch = db.batch();
    for (final q in quotes) {
      batch.insert(
        DbTables.quoteSnapshots,
        _quoteToRow(q),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<Quote>> _readCachedBars(
    String thscode,
    DateTime start,
    DateTime end,
    KlineInterval interval,
    AdjustType adjust,
  ) async {
    final db = await _database.database;
    final rows = await db.query(
      DbTables.klines,
      where: 'thscode = ? AND interval = ? AND adjust = ? AND date_ms BETWEEN ? AND ?',
      whereArgs: [
        thscode,
        interval.wire,
        adjust.wire,
        start.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
      ],
      orderBy: 'date_ms ASC',
    );
    return rows.map(_barToQuote).toList(growable: false);
  }

  Future<void> _writeBars(List<Kline> bars) async {
    final db = await _database.database;
    final batch = db.batch();
    for (final bar in bars) {
      batch.insert(DbTables.klines, <String, Object?>{
        'thscode': bar.thscode,
        'interval': bar.interval.wire,
        'adjust': bar.adjust.wire,
        'date_ms': bar.dateMs,
        'open_price': bar.openPrice,
        'high_price': bar.highPrice,
        'low_price': bar.lowPrice,
        'close_price': bar.closePrice,
        'volume': bar.volume,
        'turnover': bar.turnover,
        'cached_at': bar.cachedAt ?? DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Map<String, Object?> _quoteToRow(Quote q) => <String, Object?>{
    'thscode': q.thscode,
    'timestamp': q.timestamp,
    'last_price': q.lastPrice,
    'price_change': q.priceChange,
    'price_change_ratio_pct': q.priceChangeRatioPct,
    'open_price': q.openPrice,
    'high_price': q.highPrice,
    'low_price': q.lowPrice,
    'prev_price': q.prevPrice,
    'volume': q.volume,
    'turnover': q.turnover,
    'cached_at': q.cachedAt ?? DateTime.now().millisecondsSinceEpoch,
    'stale': 0,
  };

  Quote _quoteFromRow(Map<String, Object?> row) => Quote(
    thscode: row['thscode']! as String,
    timestamp: row['timestamp'] as int?,
    lastPrice: (row['last_price'] as num?)?.toDouble(),
    priceChange: (row['price_change'] as num?)?.toDouble(),
    priceChangeRatioPct: (row['price_change_ratio_pct'] as num?)?.toDouble(),
    openPrice: (row['open_price'] as num?)?.toDouble(),
    highPrice: (row['high_price'] as num?)?.toDouble(),
    lowPrice: (row['low_price'] as num?)?.toDouble(),
    prevPrice: (row['prev_price'] as num?)?.toDouble(),
    volume: (row['volume'] as num?)?.toDouble(),
    turnover: (row['turnover'] as num?)?.toDouble(),
    cachedAt: row['cached_at'] as int?,
    stale: (row['stale'] as int? ?? 0) == 1,
  );

  /// K 线行 → 轻量 [Quote]（复用同一返回结构，避免引入第二套结果类型）。
  Quote _barToQuote(Map<String, Object?> row) => Quote(
    thscode: row['thscode']! as String,
    timestamp: row['date_ms'] as int?,
    lastPrice: (row['close_price'] as num?)?.toDouble(),
    prevPrice: (row['open_price'] as num?)?.toDouble(),
    highPrice: (row['high_price'] as num?)?.toDouble(),
    lowPrice: (row['low_price'] as num?)?.toDouble(),
    volume: (row['volume'] as num?)?.toDouble(),
    turnover: (row['turnover'] as num?)?.toDouble(),
    cachedAt: row['cached_at'] as int?,
  );

  /// 接口返回的 [Kline] → 轻量 [Quote]（与 [_barToQuote] 相同的字段映射口径）。
  Quote _klineToQuote(Kline bar) => Quote(
    thscode: bar.thscode,
    timestamp: bar.dateMs,
    lastPrice: bar.closePrice,
    prevPrice: bar.openPrice,
    highPrice: bar.highPrice,
    lowPrice: bar.lowPrice,
    volume: bar.volume,
    turnover: bar.turnover,
    cachedAt: bar.cachedAt,
  );

  // ---------------------------------------------------------------------------
  // 内部：判定
  // ---------------------------------------------------------------------------

  bool _isExpired(List<Quote> quotes, Duration ttl) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return quotes.any((q) {
      final cachedAt = q.cachedAt;
      return cachedAt == null || now - cachedAt > ttl.inMilliseconds;
    });
  }

  /// 缓存是否覆盖请求区间（日 K：最新缓存日 >= 请求结束日前一天）。
  bool _coversRange(
    List<Quote> bars,
    DateTime start,
    DateTime end,
    KlineInterval interval,
  ) {
    if (interval != KlineInterval.day) {
      return true;
    }
    final latest = bars
        .map((b) => b.timestamp ?? 0)
        .reduce((a, b) => a > b ? a : b);
    final earliest = bars
        .map((b) => b.timestamp ?? 0)
        .reduce((a, b) => a < b ? a : b);
    return earliest <= start.millisecondsSinceEpoch &&
        latest >= end.subtract(const Duration(days: 3)).millisecondsSinceEpoch;
  }

  DateTime? _asOf(List<Quote> quotes) {
    for (final q in quotes) {
      if (q.timestamp != null) {
        return q.asOf;
      }
    }
    final cachedAt = quotes.isEmpty ? null : quotes.first.cachedAt;
    return cachedAt == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(cachedAt);
  }

  /// 按请求顺序返回（服务端不保证顺序）。
  List<Quote> _sortByRequest(List<Quote> quotes, List<String> order) {
    final index = <String, int>{
      for (var i = 0; i < order.length; i++) order[i]: i,
    };
    final sorted = [...quotes]
      ..sort(
        (a, b) => (index[a.thscode] ?? 1 << 30).compareTo(
          index[b.thscode] ?? 1 << 30,
        ),
      );
    return sorted;
  }
}
