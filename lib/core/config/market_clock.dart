import '../calendar/trading_calendar.dart';

/// A 股交易时段判定。
///
/// 开市日优先用接口交易日历（[calendar]，由 `TradingCalendarController`
/// 启动时注入并缓存）：日历覆盖到的日期能区分「周末/节假日」；覆盖不到
/// （首次启动离线、跨年未刷新）时回退到「周一至周五」近似，并只影响
/// TTL 的长短，不影响数据正确性（`docs/data-model-and-storage.md` §4）。
abstract final class MarketClock {
  /// 上午开盘（含集合竞价）。
  static const int _amOpen = 9 * 60 + 15;

  /// 上午收盘。
  static const int amClose = 11 * 60 + 30;

  /// 下午开盘。
  static const int pmOpen = 13 * 60;

  /// 下午收盘（留 5 分钟给收盘数据落库）。
  static const int _pmClose = 15 * 60 + 5;

  /// 交易日历；`null` 表示尚未加载。
  static TradingCalendar? calendar;

  static int _minutesOfDay(DateTime now) => now.hour * 60 + now.minute;

  /// 是否开市日（交易日）。
  ///
  /// 日历已覆盖该日期时以日历为准（含法定节假日）；否则回退到工作日近似。
  static bool isTradingDay([DateTime? at]) {
    final now = at ?? DateTime.now();
    final known = calendar?.isTradingDay(now);
    if (known != null) {
      return known;
    }
    return now.weekday != DateTime.saturday && now.weekday != DateTime.sunday;
  }

  /// 是否处于连续竞价时段（交易日 09:15–11:30 / 13:00–15:05）。
  static bool isTrading([DateTime? at]) {
    final now = at ?? DateTime.now();
    if (!isTradingDay(now)) {
      return false;
    }
    final minutes = _minutesOfDay(now);
    return (minutes >= _amOpen && minutes <= amClose) ||
        (minutes >= pmOpen && minutes <= _pmClose);
  }

  /// 是否处于「已收盘 / 休市」状态（用于「今日已收盘」提示）。
  static bool isAfterClose([DateTime? at]) {
    final now = at ?? DateTime.now();
    if (!isTradingDay(now)) {
      return true;
    }
    return _minutesOfDay(now) > _pmClose;
  }
}
