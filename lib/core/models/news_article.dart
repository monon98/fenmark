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
    this.pinned = false,
    this.cover = '',
    this.source = '',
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
        pinned: (asInt(json['pinned_flag']) ?? 0) != 0,
        cover: normalizeImageUrl(asString(json['cover'])),
        source: asString(json['source']) ?? '',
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

  /// 置顶标记（`pinned_flag`）。
  final bool pinned;

  /// 封面图（服务端给的是 `//host/x.jpg` 形式，已补全为 https）。
  final String cover;

  /// 资讯来源（部分条目为空）。
  final String source;

  /// 来源标签页（1–9，`hot-list` 的 `tab_id`）；合并多标签时用于本地筛选。
  final int tabId;

  /// 服务端原样时间 `yyyy-MM-dd HH:mm:ss`。
  final String sourceCreatedAt;
}

/// 从资讯页 URL 提取正文接口需要的密文 id（旧版 `c682566591` 返回 null）。
String? newsEncodedSeqOf(String url) {
  final match = RegExp(r'/([0-9a-zA-Z]{6,})\.shtml').firstMatch(url);
  final token = match?.group(1);
  if (token == null || token.isEmpty) return null;
  if (RegExp(r'^c\d+$').hasMatch(token)) return null;
  return token;
}

/// 图片地址归一化：协议相对地址补 https、去首尾空白。
String normalizeImageUrl(String? raw) {
  final value = raw?.trim() ?? '';
  if (value.isEmpty) return '';
  if (value.startsWith('//')) return 'https:$value';
  return value;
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
    this.summary = '',
    this.url = '',
    this.source = '',
    this.picUrl = '',
    this.type = 0,
    this.createdAtMs,
    this.tags = const [],
    this.important = false,
  });

  factory FlashItem.fromJson(Map<String, Object?> json) => FlashItem(
    id: asString(json['id']) ?? '',
    seq: asString(json['seq']) ?? '',
    title: asString(json['title']) ?? '',
    content: asString(json['content']) ?? '',
    summary: asString(json['summary']) ?? '',
    url: asString(json['encoded_url']) ?? asString(json['url']) ?? '',
    source: asString(json['source']) ?? '',
    picUrl: normalizeImageUrl(asString(json['pic_url'])),
    type: asInt(json['type']) ?? 0,
    createdAtMs: asInt(json['create_time_ms']),
    tags: [
      for (final tag in asMapList(json['tags']))
        if ((asString(tag['name']) ?? '').isNotEmpty) asString(tag['name'])!,
    ],
    important: (asInt(json['important_flag']) ?? 0) != 0,
  );

  final String id;
  final String seq;
  final String title;

  /// 正文摘要（部分条目直接给 content）。
  final String content;

  /// 服务端摘要；content 为空时用于列表展示。
  final String summary;

  /// 原文地址；`encoded_url` 末段密文可直接喂 `article/detail`。
  final String url;
  final String source;

  /// 配图（可能为 null）。
  final String picUrl;

  /// 快讯类型（0 = 普通）。
  final int type;
  final int? createdAtMs;
  final List<String> tags;

  /// `important_flag`（置顶/重要快讯）。
  final bool important;

  /// 列表展示用摘要：优先 content，其次 summary。
  String get displaySummary => content.isNotEmpty ? content : summary;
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

/// 公告解读项（`GET /api/news/notice/detail`，`summary.items[]`）。
class NoticeSummaryItem {
  const NoticeSummaryItem({required this.title, required this.content});

  factory NoticeSummaryItem.fromJson(Map<String, Object?> json) =>
      NoticeSummaryItem(
        title: asString(json['title']) ?? '',
        content: asString(json['content']) ?? '',
      );

  final String title;
  final String content;

  /// 解读内容 HTML → 纯文本段落。
  List<String> get paragraphs => NewsArticleDetail.plainTextParagraphs(content);
}

/// 公告解读发现的内容块（`monthly_report_interpretation.findings[].blocks[]`）。
class NoticeFindingBlock {
  const NoticeFindingBlock({required this.subTitle, required this.contentHtml});

  factory NoticeFindingBlock.fromJson(Map<String, Object?> json) =>
      NoticeFindingBlock(
        subTitle: asString(json['sub_title']) ?? '',
        contentHtml: asString(json['content_html']) ?? '',
      );

  final String subTitle;
  final String contentHtml;

  List<String> get paragraphs =>
      NewsArticleDetail.plainTextParagraphs(contentHtml);
}

/// 公告解读发现（`monthly_report_interpretation.findings[]`）。
class NoticeFinding {
  const NoticeFinding({required this.title, required this.blocks});

  factory NoticeFinding.fromJson(Map<String, Object?> json) => NoticeFinding(
    title: asString(json['title']) ?? '',
    blocks: [
      for (final block in asMapList(json['blocks']))
        NoticeFindingBlock.fromJson(block),
    ],
  );

  final String title;
  final List<NoticeFindingBlock> blocks;
}

/// 公告详情与结构化解读（`GET /api/news/notice/detail`）。
///
/// 接口只接收调用方提供的 `seq`（公告序号）；平台没有公开的公告列表端点，
/// 序号需从公告原文链接或其它入口取得。
class NewsNoticeDetail {
  const NewsNoticeDetail({
    required this.seq,
    required this.title,
    this.guid,
    this.reportPeriod,
    this.noticeType = '',
    this.items = const [],
    this.findings = const [],
    this.summaryHtml = '',
    this.hasFindings = false,
  });

  factory NewsNoticeDetail.fromJson(Map<String, Object?> json) {
    final summary = json['summary'];
    final interpretation = json['monthly_report_interpretation'];
    final summaryMap = summary is Map<String, Object?> ? summary : null;
    final interpretationMap = interpretation is Map<String, Object?>
        ? interpretation
        : null;
    return NewsNoticeDetail(
      seq: asString(json['seq']) ?? '',
      guid: asString(json['guid']),
      title: asString(json['title']) ?? '',
      reportPeriod: asString(json['report_period']),
      noticeType: asString(summaryMap?['notice_type']) ?? '',
      items: [
        for (final item in asMapList(summaryMap?['items']))
          NoticeSummaryItem.fromJson(item),
      ],
      findings: [
        for (final finding in asMapList(interpretationMap?['findings']))
          NoticeFinding.fromJson(finding),
      ],
      summaryHtml: asString(interpretationMap?['summary_html']) ?? '',
      hasFindings: asBool(interpretationMap?['has_findings']),
    );
  }

  final String seq;
  final String? guid;
  final String title;

  /// 报告期，仅财报类公告有值。
  final String? reportPeriod;

  /// 公告类型（如「业绩预告」）。
  final String noticeType;

  /// 公告解读条目。
  final List<NoticeSummaryItem> items;

  /// 月度公告解读发现。
  final List<NoticeFinding> findings;

  /// 解读小结 HTML。
  final String summaryHtml;
  final bool hasFindings;

  List<String> get summaryParagraphs =>
      NewsArticleDetail.plainTextParagraphs(summaryHtml);

  /// 是否有可展示的结构化内容。
  bool get hasContent =>
      items.isNotEmpty || findings.isNotEmpty || summaryParagraphs.isNotEmpty;
}
