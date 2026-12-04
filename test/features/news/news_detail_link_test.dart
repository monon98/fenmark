import 'package:fin_pulse/features/news/presentation/news_detail_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('正文链接：新版密文 id 可解析', () {
    expect(
      NewsDetailPage.encodedSeqOf(
        'https://news.10jqka.com.cn/20261204/d99f04512552460424c.shtml',
      ),
      'd99f04512552460424c',
    );
  });

  test('正文链接：旧版数字 id 视为不可展开', () {
    expect(
      NewsDetailPage.encodedSeqOf(
        'https://news.10jqka.com.cn/20261204/c682566591.shtml',
      ),
      isNull,
    );
  });

  test('正文链接：deep-topic 专题页视为不可展开', () {
    expect(
      NewsDetailPage.encodedSeqOf(
        'https://news.10jqka.com.cn/deep-topic/topic/dt_01M8ZEZ1BCKWZC1E2J1N5SVA1J',
      ),
      isNull,
    );
  });
}
