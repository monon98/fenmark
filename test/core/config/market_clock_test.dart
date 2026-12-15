import 'package:fenmark/core/calendar/trading_calendar.dart';
import 'package:fenmark/core/config/market_clock.dart';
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

  test('三态：交易中 / 已收盘 / 休市', () {
    MarketClock.calendar = null;
    // 交易日盘中。
    expect(MarketClock.status(DateTime(2026, 12, 7, 10)), MarketStatus.trading);
    expect(MarketClock.status(DateTime(2026, 12, 7, 10)).label, '交易中');
    // 交易日盘前、收盘后。
    expect(
      MarketClock.status(DateTime(2026, 12, 7, 8, 30)),
      MarketStatus.closed,
    );
    expect(
      MarketClock.status(DateTime(2026, 12, 7, 15, 30)),
      MarketStatus.closed,
    );
    expect(MarketClock.status(DateTime(2026, 12, 7, 15, 30)).label, '已收盘');
    // 周末（非开市日）→ 休市。
    expect(MarketClock.status(DateTime(2026, 12, 5, 10)), MarketStatus.holiday);
    expect(MarketClock.status(DateTime(2026, 12, 5, 10)).label, '休市');
  });

  test('三态：日历覆盖的节假日显示休市', () {
    MarketClock.calendar = TradingCalendar(
      days: {20261009},
      start: DateTime(2026, 10, 1),
      end: DateTime(2026, 10, 31),
      fetchedAt: DateTime(2026, 10, 1),
    );
    expect(MarketClock.status(DateTime(2026, 10, 1, 10)), MarketStatus.holiday);
    expect(MarketClock.status(DateTime(2026, 10, 9, 10)), MarketStatus.trading);
  });

  test('取数交易日：09:00 前/休市取上一交易日，09:00 起取当天', () {
    MarketClock.calendar = TradingCalendar(
      days: {20261204, 20261207},
      start: DateTime(2026, 12, 1),
      end: DateTime(2026, 12, 31),
      fetchedAt: DateTime(2026, 12, 1),
    );

    // 周一 00:25：未开盘 → 上周五。
    expect(
      MarketClock.tradeDate(DateTime(2026, 12, 7, 0, 25)),
      DateTime(2026, 12, 4),
    );
    // 08:59 仍是盘前。
    expect(
      MarketClock.tradeDate(DateTime(2026, 12, 7, 8, 59)),
      DateTime(2026, 12, 4),
    );
    // 09:00 起取当天（早于集合竞价 09:15 也算当天）。
    expect(
      MarketClock.tradeDate(DateTime(2026, 12, 7, 9)),
      DateTime(2026, 12, 7),
    );
    expect(
      MarketClock.tradeDate(DateTime(2026, 12, 7, 9, 14)),
      DateTime(2026, 12, 7),
    );
    // 收盘后仍是当天。
    expect(
      MarketClock.tradeDate(DateTime(2026, 12, 7, 16)),
      DateTime(2026, 12, 7),
    );
    // 周六 → 周五。
    expect(
      MarketClock.tradeDate(DateTime(2026, 12, 5, 10)),
      DateTime(2026, 12, 4),
    );
    expect(MarketClock.isBeforeDataStart(DateTime(2026, 12, 7, 8, 59)), isTrue);
    expect(MarketClock.isBeforeDataStart(DateTime(2026, 12, 7, 9)), isFalse);
    expect(MarketClock.isBeforeOpen(DateTime(2026, 12, 7, 9, 14)), isTrue);
    expect(MarketClock.isBeforeOpen(DateTime(2026, 12, 7, 9, 15)), isFalse);
  });

  test('上一交易日跨长假回溯到节前最后交易日', () {
    MarketClock.calendar = TradingCalendar(
      days: {20260930, 20261009},
      start: DateTime(2026, 9, 1),
      end: DateTime(2026, 10, 31),
      fetchedAt: DateTime(2026, 9, 30),
    );
    // 10-09 是节后首个交易日，08:00 取数应回退到 09-30。
    expect(
      MarketClock.tradeDate(DateTime(2026, 10, 9, 8, 0)),
      DateTime(2026, 9, 30),
    );
    expect(
      MarketClock.previousTradingDay(DateTime(2026, 10, 9, 10)),
      DateTime(2026, 9, 30),
    );
  });

  test('龙虎榜在 15:30 后才按当天查询', () {
    // 2026-12-07 周一，12-04 周五。
    expect(
      MarketClock.dragonTigerDate(DateTime(2026, 12, 7, 10)),
      DateTime(2026, 12, 4),
    );
    expect(
      MarketClock.dragonTigerDate(DateTime(2026, 12, 7, 15, 29)),
      DateTime(2026, 12, 4),
    );
    expect(
      MarketClock.dragonTigerDate(DateTime(2026, 12, 7, 15, 30)),
      DateTime(2026, 12, 7),
    );
    expect(
      MarketClock.dragonTigerDate(DateTime(2026, 12, 7, 19)),
      DateTime(2026, 12, 7),
    );
    // 周六仍取周五。
    expect(
      MarketClock.dragonTigerDate(DateTime(2026, 12, 5, 20)),
      DateTime(2026, 12, 4),
    );
  });

  test('日期字段毫秒按 UTC+8 取日期，不随设备时区漂移', () {
    // 2025-10-15 00:00（UTC+8）
    final date = MarketClock.dateOnlyFromMs(1760457600000);
    expect(date.year, 2025);
    expect(date.month, 10);
    expect(date.day, 15);
  });

  test('净值过时：超过 3 个自然月才算过时，月末按当月最后一天钳制', () {
    final at = DateTime(2026, 12, 16);
    expect(
      MarketClock.isOlderThanMonths(DateTime(2026, 9, 16), 3, at),
      isFalse,
    );
    expect(MarketClock.isOlderThanMonths(DateTime(2026, 9, 15), 3, at), isTrue);

    // 2026-05-31 往前推 3 个月为 2026-02-28（2 月最后一天）。
    final endOfMonth = DateTime(2026, 5, 31);
    expect(
      MarketClock.isOlderThanMonths(DateTime(2026, 2, 28), 3, endOfMonth),
      isFalse,
    );
    expect(
      MarketClock.isOlderThanMonths(DateTime(2026, 2, 27), 3, endOfMonth),
      isTrue,
    );
  });
}
