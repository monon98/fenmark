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
    this.tabId = 0,
    this.sourceCreatedAt = '',
  });

  factory NewsArticle.fromJson(Map<String, Object?> json, {int tabId = 0}) =>
      NewsArticle(
        id: asString(json['id']) ?? '',
        title: asString(json['title']) ?? '',
        url: asString(json['url']) ?? '',
        type: asString(json['type']) ?? '',
        propagationChain: asString(json['propagation_chain']),
        pinLabel: asString(json['pin_label']),
        important: (asInt(json['important_flag']) ?? 0) != 0,
        tabId: tabId,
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

  /// 来源标签页（1–9，`hot-list` 的 `tab_id`）；合并多标签时用于本地筛选。
  final int tabId;

  /// 服务端原样时间 `yyyy-MM-dd HH:mm:ss`。
  final String sourceCreatedAt;
}

/// 资讯列表的一页（`GET /api/news/topic/hot-list`，cursor 分页）。
class NewsFeedPage {
  const NewsFeedPage({
    required this.articles,
    this.nextCursor,
    required this.hasMore,
  });

  factory NewsFeedPage.fromJson(Map<String, Object?> json, {int tabId = 0}) =>
      NewsFeedPage(
        articles: [
          for (final item in asMapList(json['items']))
            NewsArticle.fromJson(item, tabId: tabId),
        ],
        nextCursor: asString(json['next_cursor']),
        hasMore: asBool(json['has_more']),
      );

  final List<NewsArticle> articles;

  /// 下一页游标；`hasMore=false` 时为 null。
  final String? nextCursor;
  final bool hasMore;
}

/// 资讯正文（`GET /api/news/article/detail`）。
class NewsArticleDetail {
  const NewsArticleDetail({
    required this.title,
    this.author = '',
    this.summary = '',
    this.contentHtml = '',
    this.source = '',
    this.publishTimeMs,
    this.isKuaixun = false,
  });

  factory NewsArticleDetail.fromJson(Map<String, Object?> json) =>
      NewsArticleDetail(
        title: asString(json['title']) ?? '',
        author: asString(json['author']) ?? '',
        summary: asString(json['summary']) ?? '',
        contentHtml: asString(json['content']) ?? '',
        source: asString(json['source']) ?? '',
        publishTimeMs: asInt(json['publish_time_ms']),
        isKuaixun: asBool(json['is_kuaixun']),
      );

  final String title;
  final String author;
  final String summary;

  /// 原始 HTML；页面用 [paragraphs] 渲染纯文本。
  final String contentHtml;
  final String source;
  final int? publishTimeMs;
  final bool isKuaixun;

  /// 把正文 HTML 拆成段落：块级标签转换行，去标签、解实体、压空行。
  List<String> get paragraphs => plainTextParagraphs(contentHtml);

  /// HTML → 纯文本段落（供阅读页与单测复用）。
  static List<String> plainTextParagraphs(String html) {
    var text = html
        .replaceAll(_blockTag, '\n')
        .replaceAll(RegExp(r'<[^>\n]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('\r\n', '\n')
        .replaceAll(RegExp(r'[ \t]+'), ' ');
    return [
      for (final line in text.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
  }
}

final RegExp _blockTag = RegExp(
  r'</?(?:p|div|br|li|ul|ol|h[1-6]|tr|table|section|blockquote)\b[^>]*>',
  caseSensitive: false,
);

/// 快讯条目（`GET /api/news/flash/list`）。
class FlashItem {
  const FlashItem({
    required this.id,
    required this.seq,
    required this.title,
    this.content = '',
    this.url = '',
    this.source = '',
    this.createdAtMs,
    this.tags = const [],
  });

  factory FlashItem.fromJson(Map<String, Object?> json) => FlashItem(
    id: asString(json['id']) ?? '',
    seq: asString(json['seq']) ?? '',
    title: asString(json['title']) ?? '',
    content: asString(json['content']) ?? '',
    url: asString(json['encoded_url']) ?? asString(json['url']) ?? '',
    source: asString(json['source']) ?? '',
    createdAtMs: asInt(json['create_time_ms']),
    tags: [
      for (final tag in asMapList(json['tags']))
        if ((asString(tag['name']) ?? '').isNotEmpty) asString(tag['name'])!,
    ],
  );

  final String id;
  final String seq;
  final String title;
  final String content;
  final String url;
  final String source;
  final int? createdAtMs;
  final List<String> tags;
}

/// 个股新闻条目（`GET /api/news/stock/timeline-list`）。
class StockNewsItem {
  const StockNewsItem({
    required this.id,
    required this.title,
    this.author = '',
    this.source = '',
    this.summary = '',
    this.url = '',
    this.publishTimeMs,
  });

  factory StockNewsItem.fromJson(Map<String, Object?> json) => StockNewsItem(
    id: asString(json['id']) ?? '',
    title: asString(json['title']) ?? '',
    author: asString(json['author']) ?? '',
    source: asString(json['source']) ?? '',
    summary: asString(json['summary']) ?? '',
    url: asString(json['jump_url']) ?? '',
    publishTimeMs: asInt(json['publish_time_ms']),
  );

  final String id;
  final String title;
  final String author;
  final String source;
  final String summary;

  /// 普遍是数字 id（`/c682566591.shtml`），不能直接喂 article/detail。
  final String url;
  final int? publishTimeMs;
}

/// 个股新闻的一页。
class StockTimelinePage {
  const StockTimelinePage({
    required this.items,
    required this.hasMore,
    this.nextOffset,
  });

  factory StockTimelinePage.fromJson(Map<String, Object?> json) =>
      StockTimelinePage(
        items: [
          for (final item in asMapList(json['items']))
            StockNewsItem.fromJson(item),
        ],
        hasMore: asBool(json['has_more']),
        nextOffset: asString(json['offset']),
      );

  final List<StockNewsItem> items;
  final bool hasMore;
  final String? nextOffset;
}
