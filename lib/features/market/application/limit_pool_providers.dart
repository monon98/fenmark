import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/calendar/trading_calendar_provider.dart';
import '../../../core/config/market_clock.dart';
import '../../../core/di/providers.dart';
import '../../../core/models/special_market.dart';
import 'special_trade_date_provider.dart';

/// 三个股票池共用的缓存时长：5 分钟后允许重新拉取（页面仍可手动刷新）。
const Duration _poolTtl = Duration(minutes: 5);

void _keepAlive(Ref ref) {
  final link = ref.keepAlive();
  final timer = Timer(_poolTtl, link.close);
  ref.onDispose(timer.cancel);
}

/// 股票池接口必须带 `date_ms`：默认取数日见 [MarketClock.tradeDate]，
/// 用户用 [TradeDatePicker] 选定交易日后三个池与统计一起切换。
Future<int> _tradingDateMs(Ref ref) async {
  // 先等交易日历就绪，节假日才能正确回退到上一交易日。
  await ref.watch(tradingCalendarProvider.future);
  final day = ref.watch(specialTradeDateProvider) ?? MarketClock.tradeDate();
  return DateTime(day.year, day.month, day.day).millisecondsSinceEpoch;
}

/// 涨停股票池（按页）。
final limitUpPoolProvider = FutureProvider.autoDispose
    .family<MarketPoolPage<LimitUpPoolItem>, int>((ref, page) async {
      _keepAlive(ref);
      final dateMs = await _tradingDateMs(ref);
      return ref
          .watch(hithinkClientProvider)
          .fetchLimitUpPool(dateMs: dateMs, page: page);
    });

/// 跌停股票池（按页）。
final limitDownPoolProvider = FutureProvider.autoDispose
    .family<MarketPoolPage<LimitDownPoolItem>, int>((ref, page) async {
      _keepAlive(ref);
      final dateMs = await _tradingDateMs(ref);
      return ref
          .watch(hithinkClientProvider)
          .fetchLimitDownPool(dateMs: dateMs, page: page);
    });

/// 炸板股票池（按页）。
final limitBreakPoolProvider = FutureProvider.autoDispose
    .family<MarketPoolPage<LimitBreakPoolItem>, int>((ref, page) async {
      _keepAlive(ref);
      final dateMs = await _tradingDateMs(ref);
      return ref
          .watch(hithinkClientProvider)
          .fetchLimitBreakPool(dateMs: dateMs, page: page);
    });
