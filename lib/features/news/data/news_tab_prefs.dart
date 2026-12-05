import 'package:sqflite/sqflite.dart';

import '../../../core/storage/app_database.dart';

/// 资讯页「当前频道」偏好（`app_settings.key='news_selected_tab'`）。
///
/// 取值：`'flash'` 表示快讯；`'hot'` 表示热门话题（合并 `tab_id` 1–10）。
/// 旧版本存过 `'1'..'9'`（单栏目），读取时统一升级为热门话题。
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
      'value': channel == 0 ? 'flash' : 'hot',
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// 热门话题记忆的栏目 id（`app_settings.key='news_hot_tab'`）。
  static const String hotTabKey = 'news_hot_tab';

  /// 热门栏目默认值（1 = 要闻）。
  static const int defaultHotTab = 1;

  /// 读取上次选择的热门栏目 id；非法值退回 [defaultHotTab]。
  Future<int> readHotTab() async {
    final db = await _database.database;
    final rows = await db.query(
      DbTables.appSettings,
      columns: <String>['value'],
      where: 'key = ?',
      whereArgs: <Object?>[hotTabKey],
      limit: 1,
    );
    if (rows.isEmpty) {
      return defaultHotTab;
    }
    return parseHotTab(rows.first['value'] as String?);
  }

  /// 写入热门栏目 id，下次进入热门话题时沿用。
  Future<void> writeHotTab(int tab) async {
    final db = await _database.database;
    await db.insert(DbTables.appSettings, <String, Object?>{
      'key': hotTabKey,
      'value': '$tab',
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// 把存储值解析成频道号；`'flash'` → 0，`'hot'` 与旧版 `'1'..'9'` → 1，其余 → 0。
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
    final parsed = int.tryParse(value);
    if (parsed != null && parsed >= 1 && parsed <= 9) {
      return 1;
    }
    return defaultChannel;
  }

  /// 热门栏目存储值解析：1–10 合法，其余退回默认栏目。
  static int parseHotTab(String? raw) {
    final parsed = int.tryParse(raw?.trim() ?? '');
    if (parsed != null && parsed >= 1 && parsed <= 10) {
      return parsed;
    }
    return defaultHotTab;
  }
}
