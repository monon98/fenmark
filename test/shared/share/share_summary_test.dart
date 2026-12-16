import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/shared/share/share_summary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('股票摘要包含名称、代码、价格与涨跌', () {
    final text = stockShareSummary(
      name: '贵州茅台',
      code: '600519.SH',
      quote: const Quote(
        thscode: '600519.SH',
        timestamp: 1791957420000,
        lastPrice: 1500.5,
        priceChange: 12.3,
        priceChangeRatioPct: 0.83,
      ),
    );
    expect(text, contains('股票｜贵州茅台（600519.SH）'));
    expect(text, contains('最新 1,500.50'));
    expect(text, contains('+12.30'));
    expect(text, contains('+0.83%'));
    expect(text, contains('数据时间'));
    expect(text, endsWith('来源：Fenmark'));
  });

  test('指数与无行情摘要兜底', () {
    final text = stockShareSummary(
      name: '沪深300',
      code: '000300.SH',
      isIndex: true,
    );
    expect(text, contains('指数｜沪深300（000300.SH）'));
    expect(text, contains('最新 --'));
  });

  test('基金摘要区分场内行情与场外净值', () {
    final etf = fundShareSummary(
      name: '沪深300ETF',
      code: '510300.SH',
      quote: const Quote(
        thscode: '510300.SH',
        lastPrice: 4.08,
        priceChange: 0.01,
        priceChangeRatioPct: 0.25,
        timestamp: 1791957420000,
      ),
    );
    expect(etf, contains('基金｜沪深300ETF（510300.SH）'));
    expect(etf, contains('最新 4.08'));
    expect(etf, contains('数据时间'));

    final otc = fundShareSummary(
      name: '华夏成长混合',
      code: '000001.OF',
      unitNav: 1.234,
      navDate: DateTime(2026, 8, 1),
      navStale: true,
    );
    expect(otc, contains('基金｜华夏成长混合（000001.OF）'));
    expect(otc, contains('单位净值 1.23'));
    expect(otc, contains('净值日期 2026-08-01（超过 3 个月，仅参考）'));

    final empty = fundShareSummary(name: '某基金', code: '000002.OF');
    expect(empty, contains('数据暂不可用'));
  });

  test('资讯摘要包含来源、标题与链接', () {
    final text = newsShareSummary(
      title: '测试标题',
      url: 'https://example.com/a.html',
      source: '同花顺',
    );
    expect(text, contains('同花顺｜测试标题'));
    expect(text, contains('https://example.com/a.html'));
    expect(text, endsWith('来源：Fenmark'));

    final noSource = newsShareSummary(
      title: '无来源标题',
      url: 'https://example.com/b.html',
    );
    expect(noSource.startsWith('无来源标题\n'), isTrue);
  });
}
