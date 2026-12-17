import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/storage/app_database.dart';

/// 资讯已读 / 收藏标记（本地持久化，`app_settings` 两张 id 列表）。
///
/// - 已读：点击卡片进入正文/外链时记录，列表中标题淡化并显示「已读」标签；
///   快讯、个股新闻、公告与基金资讯使用带命名空间的 id，热门话题沿用原 id；
/// - 收藏：卡片上的收藏按钮切换，热门列表可切「只看收藏」。
/// - 只保留最近 [maxIds] 条（按写入顺序），避免本地设置无限增长。
///
/// 不同资讯接口的数字 id 可能重复，非热门资讯的已读 id 统一由
/// [scopedNewsMarkId] 加上来源前缀，避免互相串读。
String scopedNewsMarkId(String scope, String id, {String fallback = ''}) {
  final value = id.isNotEmpty ? id : fallback;
  return value.isEmpty ? '' : '$scope:$value';
}

class NewsMarks {
  const NewsMarks({
    this.readIds = const <String>{},
    this.favoriteIds = const <String>{},
  });

  final Set<String> readIds;
  final Set<String> favoriteIds;

  bool isRead(String id) => id.isNotEmpty && readIds.contains(id);

  bool isFavorite(String id) => id.isNotEmpty && favoriteIds.contains(id);

  NewsMarks copyWith({Set<String>? readIds, Set<String>? favoriteIds}) =>
      NewsMarks(
        readIds: readIds ?? this.readIds,
        favoriteIds: favoriteIds ?? this.favoriteIds,
      );
}

class NewsMarksStore {
  NewsMarksStore({required AppDatabase database}) : _database = database;

  final AppDatabase _database;

  /// `app_settings.key`。
  static const String readKey = 'news_read_ids';
  static const String favoriteKey = 'news_favorite_ids';

  /// 单类最多保留条数。
  static const int maxIds = 300;

  /// 读取已读 / 收藏集合；未写入或内容损坏时按空集合处理。
  Future<NewsMarks> read() async {
    final db = await _database.database;
    final rows = await db.query(
      DbTables.appSettings,
      columns: <String>['key', 'value'],
      where: 'key IN (?, ?)',
      whereArgs: <Object?>[readKey, favoriteKey],
    );
    String? readRaw;
    String? favoriteRaw;
    for (final row in rows) {
      final key = row['key'] as String?;
      final value = row['value'] as String?;
      if (key == readKey) readRaw = value;
      if (key == favoriteKey) favoriteRaw = value;
    }
    return NewsMarks(
      readIds: parseIds(readRaw),
      favoriteIds: parseIds(favoriteRaw),
    );
  }

  /// 写入已读与收藏（超过 [maxIds] 时丢弃最早的）。
  Future<void> write(NewsMarks marks) async {
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    Future<void> put(String key, Set<String> ids) async {
      final kept = ids.length > maxIds
          ? ids.toList().sublist(ids.length - maxIds)
          : ids.toList();
      await db.insert(DbTables.appSettings, <String, Object?>{
        'key': key,
        'value': jsonEncode(kept),
        'updated_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }

    await put(readKey, marks.readIds);
    await put(favoriteKey, marks.favoriteIds);
  }

  /// 解析 JSON 字符串数组；非法内容返回空集合。
  static Set<String> parseIds(String? raw) {
    if (raw == null || raw.trim().isEmpty) return <String>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <String>{};
      return <String>{
        for (final item in decoded)
          if (item is String && item.isNotEmpty) item,
      };
    } on FormatException {
      return <String>{};
    }
  }
}
