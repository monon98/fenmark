import 'package:fin_pulse/core/models/kline.dart';
import 'package:fin_pulse/features/stock_detail/application/stock_detail_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('区间从短到长排列，标签与窗口匹配', () {
    expect(KlineRange.values.map((r) => r.label), [
      '近1月',
      '近3月',
      '近半年',
      '近1年',
      '近3年',
    ]);
    for (var i = 1; i < KlineRange.values.length; i++) {
      expect(
        KlineRange.values[i].days,
        greaterThan(KlineRange.values[i - 1].days),
      );
    }
    expect(KlineRange.oneMonth.days, 31);
    expect(KlineRange.threeYears.days, 1096);
  });

  test('默认查询是日 K · 前复权 · 近 1 月', () {
    expect(defaultKlineQuery.interval, KlineInterval.day);
    expect(defaultKlineQuery.adjust, AdjustType.forward);
    expect(defaultKlineQuery.range, KlineRange.oneMonth);
  });
}
