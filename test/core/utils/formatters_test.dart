import 'package:fin_pulse/core/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Fmt', () {
    test('价格千分位与空值', () {
      expect(Fmt.price(1234.5), '1,234.50');
      expect(Fmt.price(null), '--');
      expect(Fmt.price(3.14159, highPrecision: true), '3.142');
    });

    test('涨跌额与涨跌幅带符号', () {
      expect(Fmt.change(1.2), '+1.20');
      expect(Fmt.change(-1.2), '-1.20');
      expect(Fmt.percent(1.74), '+1.74%');
      expect(Fmt.percent(-0.32), '-0.32%');
      expect(Fmt.percent(null), '--');
    });

    test('成交量按万/亿缩写', () {
      expect(Fmt.compact(1234), '1,234');
      expect(Fmt.compact(15000), '1.50万');
      expect(Fmt.compact(250000000), '2.50亿');
    });
  });
}
