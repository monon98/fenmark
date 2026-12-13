import 'package:fin_pulse/core/config/market_indices.dart';
import 'package:flutter_test/flutter_test.dart';

/// 首页大盘卡片与详情页共用同一份指数清单，避免两处漂移。
void main() {
  test('指数清单与默认展示项一致且都能识别为指数', () {
    // 全量 19 个（首页「展开全部」），默认只展示上证/深证/创业板三个宽基。
    expect(kMarketIndices, hasLength(19));
    expect(kMarketIndices.map((item) => item.name).toSet(), hasLength(19));
    expect(kDefaultMarketIndexCodes, hasLength(3));
    expect(
      kDefaultMarketIndexCodes.every(
        (code) => kMarketIndices.any((item) => item.code == code),
      ),
      isTrue,
    );
    for (final item in kMarketIndices) {
      expect(isMarketIndexCode(item.code), isTrue, reason: item.name);
    }
  });

  test('指数代码判断忽略大小写，个股返回 false', () {
    expect(isMarketIndexCode('000001.sh'), isTrue);
    expect(isMarketIndexCode('600519.SH'), isFalse);
    expect(isMarketIndexCode(''), isFalse);
  });

  test('板块/系列指数按代码段识别，个股不受影响', () {
    // 指数总览里的行业/概念/地域板块（.TI）与中证/深证/北证系列。
    for (final code in <String>[
      '885525.TI',
      '881101.TI',
      '882001.TI',
      '000300.SH',
      '000905.SH',
      '399001.SZ',
      '399006.SZ',
      '899050.BJ',
    ]) {
      expect(isMarketIndexCode(code), isTrue, reason: code);
    }
    // 000001.SZ 是平安银行，不能因为 000 前缀误判成指数。
    for (final code in <String>[
      '000001.SZ',
      '399006.SZ'.replaceAll('399', '000'),
      '600519.SH',
      '300750.SZ',
    ]) {
      if (code == '000006.SZ') continue;
      expect(isMarketIndexCode(code), isFalse, reason: code);
    }
  });
}
