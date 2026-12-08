import 'package:sqflite/sqflite.dart';

import '../../../core/storage/app_database.dart';

/// 资讯页「当前频道」偏好（`app_settings.key='news_selected_tab'`）。
///
/// 取值：`'flash'` 快讯、`'hot'` 热门话题（单流）、`'fund'` 基金资讯、
/// `'notice'` 公告。旧版本存过 `'1'..'9'`（单栏目），读取时统一升级为热门话题。
/// 读取到非法值时退回默认频道（快讯）。
class NewsTabPrefs {
  NewsTabPrefs({required AppDatabase database}) : _database = database;

  final AppDatabase _database;

  /// `app_settings.key`。
  static const String settingsKey = 'news_selected_tab';

  /// 默认频道：快讯（0）。
  static const int defaultChannel = 0;

  /// 读取上次选择的频道；未选择或数据异常时返回 [defaultChannel]。
  Future<int> read() async {
    final db = await _database.database;
    final rows = await db.query(
      DbTables.appSettings,
      columns: <String>['value'],
      where: 'key = ?',
      whereArgs: <Object?>[settingsKey],
      limit: 1,
    );
    if (rows.isEmpty) {
      return defaultChannel;
    }
    return parse(rows.first['value'] as String?);
  }

  /// 写入当前频道，下次启动据此初始化。
  Future<void> write(int channel) async {
    final db = await _database.database;
    await db.insert(DbTables.appSettings, <String, Object?>{
      'key': settingsKey,
      'value': _nameOf(channel),
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// 频道号对应的存储值。
  static String _nameOf(int channel) => switch (channel) {
    0 => 'flash',
    1 => 'hot',
    2 => 'fund',
    _ => 'notice',
  };

  /// 把存储值解析成频道号；`'flash'`→0、`'hot'`→1、`'fund'`→2、`'notice'`→3，
  /// 旧版 `'1'..'9'` 统一升级为热门话题，其余 → 0。
  static int parse(String? raw) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) {
      return defaultChannel;
    }
    if (value == 'flash') {
      return 0;
    }
    if (value == 'hot') {
      return 1;
    }
    if (value == 'fund') {
      return 2;
    }
    if (value == 'notice') {
      return 3;
    }
    final parsed = int.tryParse(value);
    if (parsed != null && parsed >= 1 && parsed <= 9) {
      return 1;
    }
    return defaultChannel;
  }
}
