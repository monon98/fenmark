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

  test('NewsArticle：解析封面/来源/置顶与重要标记', () {
    final article = NewsArticle.fromJson({
      'id': 'n1',
      'title': '标题',
      'url': 'https://x/1.shtml',
      'cover': '//u.thsi.cn/a.png',
      'source': '同花顺',
      'important_flag': 1,
      'pinned_flag': 1,
      'pin_label': '置顶',
      'source_created_at': '2026-12-05 10:00:00',
    });
    expect(article.cover, 'https://u.thsi.cn/a.png');
    expect(article.source, '同花顺');
    expect(article.important, isTrue);
    expect(article.pinned, isTrue);
    expect(article.pinLabel, '置顶');
  });

  test('FlashItem：解析摘要/类型/配图/重要标记', () {
    final item = FlashItem.fromJson({
      'id': 'f2',
      'seq': '9002',
      'title': '快讯',
      'summary': '服务端摘要',
      'type': 1,
      'pic_url': '//u.thsi.cn/b.png',
      'important_flag': 1,
    });
    expect(item.summary, '服务端摘要');
    expect(item.displaySummary, '服务端摘要');
    expect(item.type, 1);
    expect(item.picUrl, 'https://u.thsi.cn/b.png');
    expect(item.important, isTrue);
  });

  test('newsEncodedSeqOf：新密文可取、旧 c 前缀与专题页返回 null', () {
    expect(
      newsEncodedSeqOf(
        'https://news.10jqka.com.cn/20261205/98b28579147340182ad.shtml',
      ),
      '98b28579147340182ad',
    );
    expect(
      newsEncodedSeqOf('https://news.10jqka.com.cn/20240101/c682566591.shtml'),
      isNull,
    );
    expect(
      newsEncodedSeqOf('https://news.10jqka.com.cn/deep-topic/topic/dt_1'),
      isNull,
    );
  });

  test('NewsNoticeDetail：解析要点与解读发现', () {
    final detail = NewsNoticeDetail.fromJson({
      'seq': '1224738',
      'title': '贵州茅台：2026 半年度业绩预告',
      'report_period': '2026H1',
      'summary': {
        'notice_type': '业绩预告',
        'items': [
          {'title': '净利润', 'content': '<p>同比增长 15%</p>'},
        ],
      },
      'monthly_report_interpretation': {
        'notice_type': '业绩预告',
        'has_findings': true,
        'findings': [
          {
            'title': '业绩驱动',
            'blocks': [
              {'sub_title': '量价', 'content_html': '<p>销量提升</p>'},
            ],
          },
        ],
        'summary_html': '<p>小结</p>',
      },
    });
    expect(detail.noticeType, '业绩预告');
    expect(detail.items.single.title, '净利润');
    expect(detail.items.single.paragraphs, ['同比增长 15%']);
    expect(detail.findings.single.blocks.single.subTitle, '量价');
    expect(detail.findings.single.blocks.single.paragraphs, ['销量提升']);
    expect(detail.summaryParagraphs, ['小结']);
    expect(detail.reportPeriod, '2026H1');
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
