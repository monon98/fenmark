import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../network/hithink_client.dart';
import '../storage/app_database.dart';

/// 交易日历：只保存「交易日」，据此判定某一天是否开市。
///
/// 覆盖范围由 [start]/[end] 表示：范围内的日期可以给出确定结论
/// （不在 [days] 里就是休市日）；范围外的日期视为「未知」，由调用方
/// 回退到「周一至周五」的近似判断（`MarketClock`）。
@immutable
class TradingCalendar {
  const TradingCalendar({
    required this.days,
    required this.start,
    required this.end,
    required this.fetchedAt,
  });

  /// 空日历：首次启动且网络不可用时使用，所有日期都「未知」。
  const TradingCalendar.empty()
    : days = const <int>{},
      start = null,
      end = null,
      fetchedAt = null;

  /// 交易日，元素为 `yyyyMMdd` 整数（便于 set 查找与 JSON 存取）。
  final Set<int> days;
  final DateTime? start;
  final DateTime? end;
  final DateTime? fetchedAt;

  /// `DateTime` → `yyyyMMdd`。统一用「本地日」比较，避免 UTC 漂移。
  static int keyOf(DateTime date) =>
      date.year * 10000 + date.month * 100 + date.day;

  bool get isEmpty => days.isEmpty;

  bool covers(DateTime date) {
    final from = start;
    final to = end;
    if (from == null || to == null) {
      return false;
    }
    final key = keyOf(date);
    return key >= keyOf(from) && key <= keyOf(to);
  }

  /// 是否交易日；`null` 表示该日期不在缓存覆盖范围内（未知）。
  bool? isTradingDay(DateTime date) =>
      covers(date) ? days.contains(keyOf(date)) : null;

  /// 缓存是否过期：超过 [maxAge]、或已覆盖不到「今天 + 7 天」。
  bool isStale(DateTime now, {Duration maxAge = const Duration(days: 3)}) {
    final fetched = fetchedAt;
    if (fetched == null || isEmpty) {
      return true;
    }
    if (now.difference(fetched) > maxAge) {
      return true;
    }
    return !covers(now.add(const Duration(days: 7)));
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'days': days.toList()..sort(),
    'start': start == null ? null : keyOf(start!),
    'end': end == null ? null : keyOf(end!),
    'fetched_at': fetchedAt?.millisecondsSinceEpoch,
  };

  factory TradingCalendar.fromJson(Map<String, Object?> json) {
    final rawDays = json['days'];
    final days = <int>{
      if (rawDays is List)
        for (final value in rawDays)
          if (value is int) value,
    };
    DateTime? parseDate(Object? raw) {
      final key = raw is int ? raw : int.tryParse('$raw');
      if (key == null || key < 19000101) {
        return null;
      }
      return DateTime(key ~/ 10000, (key % 10000) ~/ 100, key % 100);
    }

    final fetchedMs = json['fetched_at'];
    return TradingCalendar(
      days: days,
      start: parseDate(json['start']),
      end: parseDate(json['end']),
      fetchedAt: fetchedMs is int
          ? DateTime.fromMillisecondsSinceEpoch(fetchedMs)
          : null,
    );
  }
}

/// 交易日历的本地缓存（`app_settings.trading_days_cache`，JSON）。
///
/// 放在 core 而不是 settings feature：行情 TTL 判定在 Repository 层
/// 就要用到，UI 层不应成为前置条件。
class TradingCalendarStore {
  TradingCalendarStore(this._database);

  static const String cacheKey = 'trading_days_cache';

  final AppDatabase _database;

  Future<TradingCalendar?> load() async {
    final db = await _database.database;
    final rows = await db.query(
      DbTables.appSettings,
      columns: const <String>['value'],
      where: 'key = ?',
      whereArgs: const <Object?>[cacheKey],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    final raw = rows.first['value'];
    if (raw is! String || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) {
        return null;
      }
      final calendar = TradingCalendar.fromJson(decoded);
      return calendar.isEmpty ? null : calendar;
    } on FormatException {
      // 脏数据当作没有缓存：下次请求会覆盖。
      return null;
    }
  }

  Future<void> save(TradingCalendar calendar) async {
    final db = await _database.database;
    await db.insert(DbTables.appSettings, <String, Object?>{
      'key': cacheKey,
      'value': jsonEncode(calendar.toJson()),
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}

/// 拉取 + 缓存交易日历。
///
/// 网络失败时退回旧缓存；连旧缓存也没有则返回空日历（调用方回退到
/// 「周一至周五」近似）。
class TradingCalendarService {
  TradingCalendarService({required this.client, required this.store});

  /// 前后各多取一年：`isStale` 要求覆盖今天 +7 天，跨年时也够用。
  static const int _pastDays = 400;
  static const int _futureDays = 400;

  final HithinkFinanceClient client;
  final TradingCalendarStore store;

  Future<TradingCalendar> load({
    bool forceRefresh = false,
    DateTime? now,
  }) async {
    final today = now ?? DateTime.now();
    final cached = await store.load();
    if (!forceRefresh && cached != null && !cached.isStale(today)) {
      return cached;
    }
    try {
      final start = today.subtract(const Duration(days: _pastDays));
      final end = today.add(const Duration(days: _futureDays));
      final days = await client.fetchTradingDays(start: start, end: end);
      if (days.isEmpty) {
        return cached ?? const TradingCalendar.empty();
      }
      final calendar = TradingCalendar(
        days: days.map(TradingCalendar.keyOf).toSet(),
        start: days.first,
        end: days.last,
        fetchedAt: today,
      );
      await store.save(calendar);
      return calendar;
    } on Object catch (error) {
      debugPrint('[calendar] 交易日历拉取失败，使用缓存：$error');
      return cached ?? const TradingCalendar.empty();
    }
  }
}
