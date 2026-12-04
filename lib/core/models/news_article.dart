import 'json_utils.dart';

/// 资讯条目（`GET /api/news/topic/hot-list`）。
///
/// 服务端字段：`id / title / url / type / cover / propagation_chain /
/// important_flag / pinned_flag / pin_label / source_created_at / source_updated_at`。
class NewsArticle {
  const NewsArticle({
    required this.id,
    required this.title,
    required this.url,
    this.type = '',
    this.propagationChain,
    this.pinLabel,
    this.important = false,
    this.sourceCreatedAt = '',
  });

  factory NewsArticle.fromJson(Map<String, Object?> json) => NewsArticle(
    id: asString(json['id']) ?? '',
    title: asString(json['title']) ?? '',
    url: asString(json['url']) ?? '',
    type: asString(json['type']) ?? '',
    propagationChain: asString(json['propagation_chain']),
    pinLabel: asString(json['pin_label']),
    important: (asInt(json['important_flag']) ?? 0) != 0,
    sourceCreatedAt: asString(json['source_created_at']) ?? '',
  );

  final String id;
  final String title;
  final String url;
  final String type;

  /// 传播链，如「显存瓶颈->SSD扩容->存储链量升」。
  final String? propagationChain;
  final String? pinLabel;
  final bool important;

  /// 服务端原样时间 `yyyy-MM-dd HH:mm:ss`。
  final String sourceCreatedAt;
}
