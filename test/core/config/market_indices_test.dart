import 'package:fin_pulse/core/config/market_indices.dart';
import 'package:flutter_test/flutter_test.dart';

/// 首页大盘卡片与详情页共用同一份指数清单，避免两处漂移。
void main() {
  test('首页指数清单固定 11 个且都能识别为指数', () {
    expect(kMarketIndices, hasLength(11));
    expect(kMarketIndices.map((item) => item.name).toSet(), hasLength(11));
    for (final item in kMarketIndices) {
      expect(isMarketIndexCode(item.code), isTrue, reason: item.name);
    }
  });

  test('指数代码判断忽略大小写，个股返回 false', () {
    expect(isMarketIndexCode('000001.sh'), isTrue);
    expect(isMarketIndexCode('600519.SH'), isFalse);
    expect(isMarketIndexCode(''), isFalse);
  });
}
