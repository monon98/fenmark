import 'package:sqflite/sqflite.dart';

import '../../../core/storage/app_database.dart';

/// `app_settings` 表的轻量读写。
///
/// 取舍说明：`app_settings` 目前没有现成的 Repository，Wave 1 只有
/// 「API Key 最后校验时间」一个键，因此在设置 feature 内直接复用
/// `appDatabaseProvider` 的单例连接，避免为一个键改动 core/storage。
/// 后续设置项增多时，应下沉为 `core/data/settings_repository.dart`。
class SettingsStore {
  SettingsStore(this._database);

  /// 最后成功校验 API Key 的时间（毫秒时间戳字符串，避免时区歧义）。
  static const String lastTokenCheckAtKey = 'last_token_check_at';

  /// 「仅 Wi-Fi 刷新」开关（存 `'true'` / `'false'`）。
  static const String wifiOnlyRefreshKey = 'wifi_only_refresh';

  /// 「网络节流」开关（存 `'true'` / `'false'`，默认关闭）：
  /// 列表图片不自动加载；开启时不打开 WebView 网页（避免误触大流量）。
  static const String throttleModeKey = 'throttle_mode';

  /// 外观主题（存 `ThemeMode.name`：`system` / `light` / `dark`）。
  static const String themeModeKey = 'theme_mode';
  static const String themeAccentKey = 'theme_accent';

  /// 界面语言（存 `AppLanguage.code`：`system` / `zh` / `en`）。
  static const String languageKey = 'app_language';

  /// 涨跌配色：`true` = 国际惯例（绿涨红跌），默认 A 股（红涨绿跌）。
  static const String riseFallInvertedKey = 'rise_fall_inverted';

  /// 自动检查更新（默认开启）。
  static const String autoUpdateCheckKey = 'auto_update_check';

  /// 最近一次检查更新的时间（毫秒时间戳，无论成功失败都记录）。
  static const String lastUpdateCheckAtKey = 'last_update_check_at';

  /// 用户选择「跳过此版本」的版本号（只影响自动检查）。
  static const String skippedUpdateVersionKey = 'skipped_update_version';

  final AppDatabase _database;

  /// 读取最后校验时间；无记录或数据损坏时返回 `null`（页面展示「暂无记录」）。
  Future<DateTime?> readLastTokenCheckAt() async {
    final db = await _database.database;
    final rows = await db.query(
      DbTables.appSettings,
      columns: const <String>['value'],
      where: 'key = ?',
      whereArgs: const <Object?>[lastTokenCheckAtKey],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    final raw = rows.first['value'];
    if (raw is! String) {
      return null;
    }
    final ms = int.tryParse(raw);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// 读取布尔开关；无记录或数据损坏时返回 `defaultValue`。
  Future<bool> readBool(String key, {bool defaultValue = false}) async {
    final db = await _database.database;
    final rows = await db.query(
      DbTables.appSettings,
      columns: const <String>['value'],
      where: 'key = ?',
      whereArgs: <Object?>[key],
      limit: 1,
    );
    if (rows.isEmpty) {
      return defaultValue;
    }
    final raw = rows.first['value'];
    return raw is String ? bool.tryParse(raw) ?? defaultValue : defaultValue;
  }

  /// 读取字符串值；无记录时返回 `null`。
  Future<String?> readString(String key) async {
    final db = await _database.database;
    final rows = await db.query(
      DbTables.appSettings,
      columns: const <String>['value'],
      where: 'key = ?',
      whereArgs: <Object?>[key],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    final raw = rows.first['value'];
    return raw is String ? raw : null;
  }

  /// 写入字符串值（同键覆盖）。
  Future<void> writeString(String key, String value) async {
    final db = await _database.database;
    await db.insert(DbTables.appSettings, <String, Object?>{
      'key': key,
      'value': value,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// 写入布尔开关（同键覆盖）。
  Future<void> writeBool(String key, bool value) async {
    final db = await _database.database;
    await db.insert(DbTables.appSettings, <String, Object?>{
      'key': key,
      'value': '$value',
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// 读取整数值；无记录或数据损坏时返回 `null`。
  Future<int?> readInt(String key) async {
    final raw = await readString(key);
    return raw == null ? null : int.tryParse(raw);
  }

  /// 写入整数值（同键覆盖）。
  Future<void> writeInt(String key, int value) => writeString(key, '$value');

  /// 写入最后校验时间（同键覆盖）。仅记录校验成功的时刻。
  Future<void> writeLastTokenCheckAt(DateTime at) async {
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.insert(DbTables.appSettings, <String, Object?>{
      'key': lastTokenCheckAtKey,
      'value': '${at.millisecondsSinceEpoch}',
      'updated_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
