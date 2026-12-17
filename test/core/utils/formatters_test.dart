import 'package:fenmark/core/utils/formatters.dart';
import 'package:fenmark/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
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

    test('交易所代码中文化', () {
      expect(Fmt.exchange('SH'), '上交所');
      expect(Fmt.exchange('sz'), '深交所');
      expect(Fmt.exchange('BJ'), '北交所');
      expect(Fmt.exchange('HK'), 'HK');
      expect(Fmt.exchange(null), '--');
      expect(Fmt.exchange(''), '--');
    });

    test('成交量按万/亿缩写', () {
      expect(Fmt.compact(1234), '1,234');
      expect(Fmt.compact(15000), '1.50万');
      expect(Fmt.compact(250000000), '2.50亿');
    });

    test('日期时间按语言本地化', () {
      final at = DateTime(2026, 12, 3, 15, 0, 5);
      addTearDown(() => L10n.use(const Locale('zh')));
      expect(Fmt.date(at), '2026-12-03');
      expect(Fmt.dateTime(at), '12-03 15:00');
      expect(Fmt.fullDateTime(at), '2026-12-03 15:00:05');
      L10n.use(const Locale('en'));
      expect(Fmt.date(at), 'Dec 3, 2026');
      expect(Fmt.dateTime(at), 'Dec 3, 15:00');
      expect(Fmt.fullDateTime(at), 'Dec 3, 2026 15:00:05');
      expect(Fmt.msDateTime(at.millisecondsSinceEpoch), 'Dec 3, 15:00');
    });
  });
}
