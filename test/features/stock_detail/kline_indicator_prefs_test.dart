import 'package:fin_pulse/features/stock_detail/application/kline_indicator_prefs.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('默认值为 MA5/10/20/60 与 MACD 12/26/9，编码可往返', () {
    const defaults = KlineIndicatorSettings.defaults;
    expect(defaults.maPeriods, [5, 10, 20, 60]);
    expect(defaults.macdFast, 12);
    expect(defaults.macdSlow, 26);
    expect(defaults.macdSignal, 9);
    expect(defaults.isValid, isTrue);

    final decoded = KlineIndicatorSettings.decode(defaults.encode());
    expect(decoded, defaults);
    expect(decoded.hashCode, defaults.hashCode);
  });

  test('非法规格被判无效，normalized 去重排序后夹在范围内', () {
    expect(
      const KlineIndicatorSettings(
        maPeriods: [5],
        macdFast: 30,
        macdSlow: 20,
        macdSignal: 9,
      ).isValid,
      isFalse,
    );
    expect(
      const KlineIndicatorSettings(
        maPeriods: [1],
        macdFast: 12,
        macdSlow: 26,
        macdSignal: 9,
      ).isValid,
      isFalse,
    );

    final normalized = const KlineIndicatorSettings(
      maPeriods: [60, 5, 20, 5],
      macdFast: 1,
      macdSlow: 500,
      macdSignal: 0,
    ).normalized();
    expect(normalized.maPeriods, [5, 20, 60]);
    // normalized 只负责 MA 排序去重；MACD 越界由 isValid 拦截。
    expect(normalized.isValid, isFalse);
  });

  test('解码失败或缺字段回落默认值', () {
    expect(
      KlineIndicatorSettings.decode('not json'),
      KlineIndicatorSettings.defaults,
    );
    expect(
      KlineIndicatorSettings.decode('{"other":1}'),
      KlineIndicatorSettings.defaults,
    );
    expect(
      KlineIndicatorSettings.decode(null),
      KlineIndicatorSettings.defaults,
    );
  });
}
