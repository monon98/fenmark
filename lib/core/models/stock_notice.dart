import 'json_utils.dart';

/// 公告分类（`types[]`），`value` 原样回传给 `classify`。
class StockNoticeType {
  const StockNoticeType({
    required this.name,
    required this.value,
    required this.stat,
  });

  factory StockNoticeType.fromJson(Map<String, Object?> json) {
    return StockNoticeType(
      name: asString(json['name']) ?? '',
      value: asString(json['value']) ?? '',
      stat: asInt(json['stat']) ?? 0,
    );
  }

  final String name;
  final String value;
  final int stat;
}

/// 个股公告列表条目；`seq` 原样传给 `/api/news/notice/detail`。
class StockNotice {
  const StockNotice({
    required this.seq,
    required this.title,
    required this.date,
    this.guid,
    this.pcUrl,
    this.noteType,
  });

  factory StockNotice.fromJson(Map<String, Object?> json) {
    return StockNotice(
      seq: asString(json['seq']) ?? '',
      title: asString(json['title']) ?? '',
      date: asString(json['date']) ?? '',
      guid: asString(json['guid']),
      pcUrl: asString(json['pc_url']),
      noteType: asString(json['note_type']),
    );
  }

  final String seq;
  final String title;
  final String date;
  final String? guid;
  final String? pcUrl;
  final String? noteType;
}

/// 个股公告分页；`nextCtime` 回传入参 `ctime`，为空表示没有更多。
class StockNoticePage {
  const StockNoticePage({
    required this.items,
    required this.types,
    required this.total,
    required this.nextCtime,
  });

  factory StockNoticePage.fromJson(Map<String, Object?> json) {
    return StockNoticePage(
      items: [
        for (final item in asMapList(json['items'])) StockNotice.fromJson(item),
      ],
      types: [
        for (final item in asMapList(json['types']))
          StockNoticeType.fromJson(item),
      ],
      total: asInt(json['total']) ?? 0,
      nextCtime: asString(json['next_ctime']) ?? '',
    );
  }

  final List<StockNotice> items;
  final List<StockNoticeType> types;
  final int total;
  final String nextCtime;

  bool get hasMore => nextCtime.isNotEmpty;
}
