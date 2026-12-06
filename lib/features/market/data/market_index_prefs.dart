import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/config/market_indices.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/di/providers.dart';

/// 首页「大盘指数」展示哪些：`app_settings.key = 'market_index_codes'`。
///
/// 只影响首页网格，不改变详情页/对比图的指数识别；「展开全部」永远展示
/// [kMarketIndices] 全量。值格式：JSON 字符串数组，顺序即展示顺序。
class MarketIndexPrefs {
  MarketIndexPrefs({required AppDatabase database}) : _database = database;

  final AppDatabase _database;

  static const String settingsKey = 'market_index_codes';
  static const String columnsKey = 'market_index_columns';

  /// 首页指数卡片每行几个：只允许 2 或 3。
  Future<int> loadColumns() async {
    final db = await _database.database;
    final rows = await db.query(
      DbTables.appSettings,
      columns: <String>['value'],
      where: 'key = ?',
      whereArgs: <Object?>[columnsKey],
      limit: 1,
    );
    final raw = rows.isEmpty ? null : rows.first['value'] as String?;
    return int.tryParse(raw ?? '') == 3 ? 3 : 2;
  }

  Future<void> saveColumns(int columns) async {
    final db = await _database.database;
    await db.insert(DbTables.appSettings, <String, Object?>{
      'key': columnsKey,
      'value': '${columns == 3 ? 3 : 2}',
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<String>> load() async {
    final db = await _database.database;
    final rows = await db.query(
      DbTables.appSettings,
      columns: <String>['value'],
      where: 'key = ?',
      whereArgs: <Object?>[settingsKey],
      limit: 1,
    );
    final raw = rows.isEmpty ? null : rows.first['value'] as String?;
    final codes = _parse(raw);
    return codes.isEmpty ? kDefaultMarketIndexCodes : codes;
  }

  Future<void> save(List<String> codes) async {
    final db = await _database.database;
    await db.insert(DbTables.appSettings, <String, Object?>{
      'key': settingsKey,
      'value': jsonEncode(codes),
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// 只保留已知代码并去重；脏数据（非 JSON / 非字符串数组）视为未设置。
  List<String> _parse(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return const <String>[];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return const <String>[];
      }
      final known = <String>{for (final index in kMarketIndices) index.code};
      final result = <String>[];
      for (final item in decoded.whereType<String>()) {
        final code = item.trim();
        if (known.contains(code) && !result.contains(code)) {
          result.add(code);
        }
      }
      return result;
    } on FormatException {
      return const <String>[];
    }
  }
}

final marketIndexPrefsProvider = Provider<MarketIndexPrefs>((ref) {
  return MarketIndexPrefs(database: ref.watch(appDatabaseProvider));
});

/// 首页指数卡片每行 2/3 个（`app_settings.market_index_columns`）。
final marketIndexColumnsProvider =
    AsyncNotifierProvider<MarketIndexColumns, int>(MarketIndexColumns.new);

class MarketIndexColumns extends AsyncNotifier<int> {
  @override
  Future<int> build() {
    return ref.watch(marketIndexPrefsProvider).loadColumns();
  }

  Future<void> set(int columns) async {
    final next = columns == 3 ? 3 : 2;
    state = AsyncData(next);
    await ref.read(marketIndexPrefsProvider).saveColumns(next);
  }
}

/// 首页展示的指数代码（保持勾选顺序）；至少保留 1 个，最后一个不可取消。
final marketIndexSelectionProvider =
    AsyncNotifierProvider<MarketIndexSelection, List<String>>(
      MarketIndexSelection.new,
    );

class MarketIndexSelection extends AsyncNotifier<List<String>> {
  @override
  Future<List<String>> build() {
    return ref.watch(marketIndexPrefsProvider).load();
  }

  /// 勾选/取消一个代码；返回 `false` 表示被拒绝（例如只剩这一个）。
  Future<bool> toggle(String code) async {
    final current = await future;
    final next = [...current];
    if (next.contains(code)) {
      if (next.length <= 1) {
        return false;
      }
      next.remove(code);
    } else {
      next.add(code);
    }
    state = AsyncData(next);
    await ref.read(marketIndexPrefsProvider).save(next);
    return true;
  }

  /// 整批覆盖（编辑弹窗确认时用）；至少 1 个，否则忽略。
  Future<void> setCodes(List<String> codes) async {
    final seen = <String>{};
    final next = [
      for (final code in codes)
        if (seen.add(code)) code,
    ];
    if (next.isEmpty) {
      return;
    }
    state = AsyncData(next);
    await ref.read(marketIndexPrefsProvider).save(next);
  }

  Future<void> reset() async {
    const next = kDefaultMarketIndexCodes;
    state = const AsyncData(next);
    await ref.read(marketIndexPrefsProvider).save(next);
  }
}
