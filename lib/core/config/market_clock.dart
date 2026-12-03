/// A 股交易时段判定（本地时钟，**不含节假日日历**）。
///
/// 用途：决定行情缓存 TTL（盘中 30s / 盘后 5min，`docs/data-model-and-storage.md` §4）。
/// 节假日会误判为「盘后」，此时 TTL 变长只会更省请求，不影响正确性。
abstract final class MarketClock {
  /// 上午开盘（含集合竞价）。
  static const int _amOpen = 9 * 60 + 15;

  /// 上午收盘。
  static const int amClose = 11 * 60 + 30;

  /// 下午开盘。
  static const int pmOpen = 13 * 60;

  /// 下午收盘（留 5 分钟给收盘数据落库）。
  static const int _pmClose = 15 * 60 + 5;

  static int _minutesOfDay(DateTime now) => now.hour * 60 + now.minute;

  /// 是否处于连续竞价时段（周一至周五 09:15–11:30 / 13:00–15:05）。
  static bool isTrading([DateTime? at]) {
    final now = at ?? DateTime.now();
    if (now.weekday == DateTime.saturday || now.weekday == DateTime.sunday) {
      return false;
    }
    final minutes = _minutesOfDay(now);
    return (minutes >= _amOpen && minutes <= amClose) ||
        (minutes >= pmOpen && minutes <= _pmClose);
  }

  /// 是否处于交易日但已收盘（用于「今日已收盘」提示）。
  static bool isAfterClose([DateTime? at]) {
    final now = at ?? DateTime.now();
    if (now.weekday == DateTime.saturday || now.weekday == DateTime.sunday) {
      return true;
    }
    return _minutesOfDay(now) > _pmClose;
  }
}
