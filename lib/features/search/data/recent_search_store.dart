import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/storage/app_database.dart';

/// 最近搜索的本地存储（`app_settings` 表，`key='recent_searches'`）。
///
/// 值格式：JSON 字符串数组，最近一次搜索在最前；最多保留 [maxStored] 条，
/// 去重时忽略大小写。读取到脏数据（非 JSON / 非字符串数组）时按空列表处理。
class RecentSearchStore {
  RecentSearchStore({required AppDatabase database}) : _database = database;

  final AppDatabase _database;

  /// `app_settings.key`。
  static const String settingsKey = 'recent_searches';

  /// 最多保留条数。
  static const int maxStored = 20;

  /// 读取全部（按最近优先）。
  Future<List<String>> load() async {
    final db = await _database.database;
    final rows = await db.query(
      DbTables.appSettings,
      columns: <String>['value'],
      where: 'key = ?',
      whereArgs: <Object?>[settingsKey],
      limit: 1,
    );
    if (rows.isEmpty) {
      return const <String>[];
    }
    final raw = rows.first['value'] as String?;
    if (raw == null || raw.trim().isEmpty) {
      return const <String>[];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return const <String>[];
      }
      return decoded
          .whereType<String>()
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .take(maxStored)
          .toList(growable: false);
    } on FormatException {
      return const <String>[];
    }
  }

  /// 记录一次搜索（置顶 + 去重 + 截断），返回更新后的列表。
  Future<List<String>> add(String keyword) async {
    final text = keyword.trim();
    if (text.isEmpty) {
      return load();
    }
    final current = await load();
    final next = <String>[
      text,
      ...current.where((item) => item.toLowerCase() != text.toLowerCase()),
    ];
    final trimmed = next.length > maxStored ? next.sublist(0, maxStored) : next;
    await _write(trimmed);
    return trimmed;
  }

  /// 清空最近搜索记录。
  Future<List<String>> clear() async {
    final db = await _database.database;
    await db.delete(
      DbTables.appSettings,
      where: 'key = ?',
      whereArgs: <Object?>[settingsKey],
    );
    return const <String>[];
  }

  Future<void> _write(List<String> keywords) async {
    final db = await _database.database;
    await db.insert(DbTables.appSettings, <String, Object?>{
      'key': settingsKey,
      'value': jsonEncode(keywords),
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
