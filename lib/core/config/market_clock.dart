import '../calendar/trading_calendar.dart';
import '../../l10n/l10n.dart';

/// 交易状态三态，用于界面文案（`交易中 / 已收盘 / 休市`）。
enum MarketStatus {
  trading,
  closed,
  holiday;

  String get label => switch (this) {
    MarketStatus.trading => L10n.current.coreInfraMarketStatusTrading,
    MarketStatus.closed => L10n.current.coreInfraMarketStatusClosed,
    MarketStatus.holiday => L10n.current.coreInfraMarketStatusHoliday,
  };
}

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

  /// 上游「日期字段」毫秒（按 UTC+8 零点提交）→ 该日期的 UTC 零点。
  ///
  /// 只展示日期时用它格式化，避免设备时区非中国时区（如 CI 的 UTC）时
  /// 整体偏移一天。
  static DateTime dateOnlyFromMs(int millisecondsSinceEpoch) =>
      DateTime.fromMillisecondsSinceEpoch(
        millisecondsSinceEpoch,
        isUtc: true,
      ).add(const Duration(hours: 8));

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

  /// 取数日界：交易日 09:00 之后才按「当天」取 A 股数据。
  ///
  /// 集合竞价 09:15、连续竞价 09:30 才开始，09:00 前查当天会拿到空数据；
  /// 带交易日参数的接口统一回退到上一交易日（见 [tradeDate]）。
  static const int _dataDayCutoff = 9 * 60;

  /// 是否早于当日取数边界（09:00）。纯时间判断，不区分是否交易日。
  static bool isBeforeDataStart([DateTime? at]) =>
      _minutesOfDay(at ?? DateTime.now()) < _dataDayCutoff;

  /// 集合竞价实时窗口：交易日 09:15–09:30（不含 09:30）。
  static bool isAuctionLive([DateTime? at]) {
    final now = at ?? DateTime.now();
    if (!isTradingDay(now)) {
      return false;
    }
    final minutes = _minutesOfDay(now);
    return minutes >= _amOpen && minutes < _amOpen + 15;
  }

  /// 集合竞价查询阶段：实时窗口内 `live`（盘中快照），否则 `final`（终态）。
  static String auctionStage([DateTime? at]) =>
      isAuctionLive(at) ? 'live' : 'final';

  /// 是否早于当日集合竞价（09:15）。
  static bool isBeforeOpen([DateTime? at]) =>
      _minutesOfDay(at ?? DateTime.now()) < _amOpen;

  /// 上一个交易日（本地零点）；最多回溯 15 天，找不到时返回回溯到的日期。
  static DateTime previousTradingDay([DateTime? at]) {
    var day = (at ?? DateTime.now()).subtract(const Duration(days: 1));
    for (var i = 0; i < 15; i++) {
      if (isTradingDay(day)) {
        break;
      }
      day = day.subtract(const Duration(days: 1));
    }
    return DateTime(day.year, day.month, day.day);
  }

  /// 带交易日参数的数据接口统一使用的默认交易日。
  ///
  /// 规则（A 股）：交易日 09:00 起用当天；09:00 前或休市日用上一交易日。
  /// 服务端省略 `date` 时按「当天或最近交易日」处理，凌晨会返回当天的
  /// 空数据，因此调用方必须显式带上本函数的结果。
  static DateTime tradeDate([DateTime? at]) {
    final now = at ?? DateTime.now();
    if (!isTradingDay(now) || isBeforeDataStart(now)) {
      return previousTradingDay(now);
    }
    return DateTime(now.year, now.month, now.day);
  }

  /// 日期是否早于 [months] 个月前的今天（自然月回退，目标月天数不足时取月末）。
  ///
  /// 用于「最新净值超过三个月」这类按日粒度的过时判定：净值恰好落在
  /// 三个月前的同一天不算过时，再早一天才算。
  static bool isOlderThanMonths(DateTime date, int months, [DateTime? at]) {
    final now = at ?? DateTime.now();
    final day = DateTime(date.year, date.month, date.day);
    final today = DateTime(now.year, now.month, now.day);
    return day.isBefore(_subtractMonths(today, months));
  }

  static DateTime _subtractMonths(DateTime date, int months) {
    final total = date.year * 12 + (date.month - 1) - months;
    final year = total ~/ 12;
    final month = total % 12 + 1;
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, date.day > lastDay ? lastDay : date.day);
  }

  /// 龙虎榜日界：交易日收盘后（15:30）才按「当天」查询。
  ///
  /// T 日榜单盘后发布，盘中传当天只会拿到空数据；调用方仍需对空结果做
  /// 一次上一交易日回退（见 `dragonTigerListProvider`）。
  static const int _dragonTigerCutoff = 15 * 60 + 30;

  /// 龙虎榜查询日：交易日 15:30 后取当天，否则取上一交易日。
  static DateTime dragonTigerDate([DateTime? at]) {
    final now = at ?? DateTime.now();
    if (!isTradingDay(now) || _minutesOfDay(now) < _dragonTigerCutoff) {
      return previousTradingDay(now);
    }
    return DateTime(now.year, now.month, now.day);
  }

  /// 三态：交易中 / 已收盘 / 休市。
  ///
  /// 节假日与周末（非开市日）显示「休市」；开市日盘中显示「交易中」，
  /// 盘前与收盘后显示「已收盘」。
  static MarketStatus status([DateTime? at]) {
    final now = at ?? DateTime.now();
    if (!isTradingDay(now)) {
      return MarketStatus.holiday;
    }
    return isTrading(now) ? MarketStatus.trading : MarketStatus.closed;
  }
}
