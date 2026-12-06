import 'package:fin_pulse/core/calendar/trading_calendar.dart';
import 'package:fin_pulse/core/config/market_clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => MarketClock.calendar = null);

  test('未加载日历时回退到工作日近似', () {
    MarketClock.calendar = null;
    // 2026-12-05 周六、2026-12-07 周一。
    expect(MarketClock.isTradingDay(DateTime(2026, 12, 5, 10)), isFalse);
    expect(MarketClock.isTradingDay(DateTime(2026, 12, 7, 10)), isTrue);
  });

  test('日历覆盖到节假日时以日历为准', () {
    MarketClock.calendar = TradingCalendar(
      days: {20261009, 20261012},
      start: DateTime(2026, 10, 1),
      end: DateTime(2026, 10, 31),
      fetchedAt: DateTime(2026, 10, 1),
    );
    // 2026-10-01 国庆：日历覆盖但不在交易日集合 → 休市，即使它是周四。
    expect(MarketClock.isTradingDay(DateTime(2026, 10, 1, 10)), isFalse);
    expect(MarketClock.isTrading(DateTime(2026, 10, 1, 10)), isFalse);
    expect(MarketClock.isAfterClose(DateTime(2026, 10, 1, 10)), isTrue);
    // 2026-10-09 在日历里 → 交易日。
    expect(MarketClock.isTradingDay(DateTime(2026, 10, 9, 10)), isTrue);
  });

  test('日历未覆盖的日期仍回退工作日判断', () {
    MarketClock.calendar = TradingCalendar(
      days: {20261201},
      start: DateTime(2026, 12, 1),
      end: DateTime(2026, 12, 1),
      fetchedAt: DateTime(2026, 12, 1),
    );
    // 2026-12-07 在覆盖范围外，周一 → 视为交易日。
    expect(MarketClock.isTradingDay(DateTime(2026, 12, 7, 10)), isTrue);
  });

  test('竞价时段与收盘判定', () {
    MarketClock.calendar = null;
    expect(MarketClock.isTrading(DateTime(2026, 12, 7, 9, 14)), isFalse);
    expect(MarketClock.isTrading(DateTime(2026, 12, 7, 9, 15)), isTrue);
    expect(MarketClock.isTrading(DateTime(2026, 12, 7, 11, 31)), isFalse);
    expect(MarketClock.isTrading(DateTime(2026, 12, 7, 14, 59)), isTrue);
    expect(MarketClock.isTrading(DateTime(2026, 12, 7, 15, 6)), isFalse);
    expect(MarketClock.isAfterClose(DateTime(2026, 12, 7, 15, 6)), isTrue);
    expect(MarketClock.isAfterClose(DateTime(2026, 12, 7, 10)), isFalse);
  });
}
