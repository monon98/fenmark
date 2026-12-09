import 'package:sqflite/sqflite.dart';

import '../../../core/storage/app_database.dart';

/// 资讯页「当前频道」偏好（`app_settings.key='news_selected_tab'`）。
///
/// 取值：`'flash'` 快讯、`'hot'` 热门话题（单流）。
/// 旧版本存过 `'1'..'9'`（单栏目）、`'fund'`（基金频道）与 `'notice'`（公告频道），
/// 读取时都统一落到热门话题。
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
    _ => 'hot',
  };

  /// 把存储值解析成频道号；`'flash'`→0、`'hot'`→1，
  /// 旧版 `'1'..'9'`、`'fund'`、`'notice'` 统一落到热门话题，其余 → 0。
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
      // 基金频道已迁到单只基金详情页，读回时落到热门话题。
      return 1;
    }
    if (value == 'notice') {
      // 公告频道已迁到个股详情「资讯」Tab，读回时落到热门话题。
      return 1;
    }
    final parsed = int.tryParse(value);
    if (parsed != null && parsed >= 1 && parsed <= 9) {
      return 1;
    }
    return defaultChannel;
  }
}
