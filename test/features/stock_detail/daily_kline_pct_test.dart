import 'package:fin_pulse/core/models/quote.dart';
import 'package:fin_pulse/features/stock_detail/presentation/daily_klines_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Quote bar({double? last, double? prev, double? ratio}) => Quote(
    thscode: '600519.SH',
    lastPrice: last,
    prevPrice: prev,
    priceChangeRatioPct: ratio,
  );

  test('优先用列表里更早一根的收盘补算涨跌', () {
    expect(dailyChangePct(bar(last: 110), prevClose: 100), closeTo(10, 1e-9));
  });

  test('没有相邻收盘时退回 prevPrice', () {
    expect(dailyChangePct(bar(last: 99, prev: 100)), closeTo(-1, 1e-9));
  });

  test('两者都缺才退回接口涨跌幅；都没有就是 null', () {
    expect(dailyChangePct(bar(last: 10, ratio: 2.5)), 2.5);
    expect(dailyChangePct(bar(last: 10)), isNull);
  });

  test('prevClose 为 0 不会除零', () {
    expect(dailyChangePct(bar(last: 10, ratio: 1.2), prevClose: 0), 1.2);
  });
}
