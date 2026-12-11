import 'package:fin_pulse/core/models/kline.dart';
import 'package:fin_pulse/features/stock_detail/application/stock_detail_provider.dart';
import 'package:fin_pulse/features/stock_detail/presentation/widgets/kline_chart.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('区间从短到长排列，标签与窗口匹配', () {
    expect(KlineRange.values.map((r) => r.label), [
      '近1月',
      '近3月',
      '近半年',
      '近1年',
      '近3年',
      '近5年',
      '近10年',
    ]);
    for (var i = 1; i < KlineRange.values.length; i++) {
      expect(
        KlineRange.values[i].days,
        greaterThan(KlineRange.values[i - 1].days),
      );
    }
    expect(KlineRange.oneMonth.days, 31);
    expect(KlineRange.threeYears.days, 1096);
    expect(KlineRange.fiveYears.days, 1826);
    expect(KlineRange.tenYears.days, 3650);
  });

  test('默认查询是日 K · 前复权，首次加载按周期取最大预设窗口', () {
    expect(defaultKlineQuery.interval, KlineInterval.day);
    expect(defaultKlineQuery.adjust, AdjustType.forward);
    expect(loadedWindowDays(KlineInterval.day), 366);
    expect(loadedWindowDays(KlineInterval.week), 1826);
    expect(loadedWindowDays(KlineInterval.month), 3650);
  });

  test('每个周期有各自的预设区间，且都在首次加载窗口内', () {
    for (final interval in KlineInterval.values) {
      final presets = klinePresetsFor(interval);
      expect(presets, isNotEmpty);
      expect(presets, contains(klineDefaultPreset(interval)));
      for (final preset in presets) {
        expect(preset.days, lessThanOrEqualTo(loadedWindowDays(interval)));
      }
    }
    expect(klinePresetsFor(KlineInterval.day).last, KlineRange.oneYear);
    expect(klinePresetsFor(KlineInterval.week).first, KlineRange.sixMonths);
    expect(klinePresetsFor(KlineInterval.month).last, KlineRange.tenYears);
  });
}
