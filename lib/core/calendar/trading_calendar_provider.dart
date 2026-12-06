import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../di/providers.dart';
import '../config/market_clock.dart';
import 'trading_calendar.dart';

/// 交易日历缓存读写（`app_settings.trading_days_cache`）。
final tradingCalendarStoreProvider = Provider<TradingCalendarStore>(
  (ref) => TradingCalendarStore(ref.watch(appDatabaseProvider)),
);

final tradingCalendarServiceProvider = Provider<TradingCalendarService>(
  (ref) => TradingCalendarService(
    client: ref.watch(hithinkClientProvider),
    store: ref.watch(tradingCalendarStoreProvider),
  ),
);

/// 当前交易日历：加载成功后同步给 [MarketClock]，行情 TTL 与「是否收盘」
/// 判定都立即生效。页面 `watch` 它可在日历到达后自动重绘状态文案。
class TradingCalendarController extends AsyncNotifier<TradingCalendar> {
  @override
  Future<TradingCalendar> build() async {
    final calendar = await ref.watch(tradingCalendarServiceProvider).load();
    MarketClock.calendar = calendar;
    return calendar;
  }

  /// 手动刷新（设置页“刷新交易日历”或跨天回到前台时调用）。
  Future<void> refresh() async {
    state = const AsyncValue<TradingCalendar>.loading();
    state = await AsyncValue.guard(() async {
      final calendar = await ref
          .read(tradingCalendarServiceProvider)
          .load(forceRefresh: true);
      MarketClock.calendar = calendar;
      return calendar;
    });
  }
}

final tradingCalendarProvider =
    AsyncNotifierProvider<TradingCalendarController, TradingCalendar>(
      TradingCalendarController.new,
    );
