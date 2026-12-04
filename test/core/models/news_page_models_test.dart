import 'package:fin_pulse/core/models/news_article.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('NewsFeedPage：解析 items / next_cursor / has_more', () {
    final page = NewsFeedPage.fromJson({
      'items': [
        {'id': 'a', 'title': '标题', 'url': 'https://x/1.shtml'},
      ],
      'next_cursor': 'c2',
      'has_more': true,
    });
    expect(page.articles.single.title, '标题');
    expect(page.nextCursor, 'c2');
    expect(page.hasMore, isTrue);
  });

  test('正文 HTML：块级标签拆段、去标签、解实体、压空行', () {
    final paragraphs = NewsArticleDetail.plainTextParagraphs(
      '<p>第一段&nbsp;文字</p><p>第二段 <a data-code="600519">贵州茅台</a>'
      ' &amp; 引用</p><br/><div></div><p>   </p><p>第三段 &quot;引号&quot;</p>',
    );
    expect(paragraphs, ['第一段 文字', '第二段 贵州茅台 & 引用', '第三段 "引号"']);
  });

  test('正文 HTML：空串得到空列表', () {
    expect(NewsArticleDetail.plainTextParagraphs(''), isEmpty);
  });

  test('FlashItem：解析 tags 名称与编码链接', () {
    final item = FlashItem.fromJson({
      'id': 'f1',
      'seq': '9001',
      'title': '快讯标题',
      'content': '正文',
      'encoded_url': 'https://x/dabc.shtml',
      'create_time_ms': 1760000000000,
      'tags': [
        {'name': '市场'},
        {'id': '1'},
      ],
    });
    expect(item.seq, '9001');
    expect(item.url, 'https://x/dabc.shtml');
    expect(item.tags, ['市场']);
  });

  test('StockTimelinePage：解析 has_more/offset 与条目', () {
    final page = StockTimelinePage.fromJson({
      'items': [
        {
          'id': 'n1',
          'title': '行业新闻',
          'author': '记者',
          'summary': '摘要',
          'jump_url': 'https://x/c123.shtml',
          'publish_time_ms': 1760000000000,
        },
      ],
      'has_more': true,
      'offset': '2',
    });
    expect(page.items.single.title, '行业新闻');
    expect(page.nextOffset, '2');
    expect(page.hasMore, isTrue);
  });
}
