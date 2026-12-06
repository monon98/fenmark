import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/calendar/trading_calendar_provider.dart';
import '../../../core/di/providers.dart';
import '../../../core/models/special_market.dart';

/// 三个股票池共用的缓存时长：5 分钟后允许重新拉取（页面仍可手动刷新）。
const Duration _poolTtl = Duration(minutes: 5);

void _keepAlive(Ref ref) {
  final link = ref.keepAlive();
  final timer = Timer(_poolTtl, link.close);
  ref.onDispose(timer.cancel);
}

/// 最近一个已收盘交易日（毫秒，零点）；股票池接口必须带 `date_ms`。
Future<int> _latestTradingDateMs(Ref ref) async {
  final calendar = await ref.watch(tradingCalendarProvider.future);
  var day = DateTime.now();
  if (day.hour < 15) {
    // 当天尚未收盘（或非交易日），从昨天开始找。
    day = day.subtract(const Duration(days: 1));
  }
  for (var i = 0; i < 15; i++) {
    // 日历未覆盖时按「工作日」兜底，避免首启无缓存时整页为空。
    if (calendar.isTradingDay(day) ?? (day.weekday <= 5)) {
      return DateTime(day.year, day.month, day.day).millisecondsSinceEpoch;
    }
    day = day.subtract(const Duration(days: 1));
  }
  return DateTime.now().millisecondsSinceEpoch;
}

/// 涨停股票池（按页）。
final limitUpPoolProvider = FutureProvider.autoDispose
    .family<MarketPoolPage<LimitUpPoolItem>, int>((ref, page) async {
      _keepAlive(ref);
      final dateMs = await _latestTradingDateMs(ref);
      return ref
          .watch(hithinkClientProvider)
          .fetchLimitUpPool(dateMs: dateMs, page: page);
    });

/// 跌停股票池（按页）。
final limitDownPoolProvider = FutureProvider.autoDispose
    .family<MarketPoolPage<LimitDownPoolItem>, int>((ref, page) async {
      _keepAlive(ref);
      final dateMs = await _latestTradingDateMs(ref);
      return ref
          .watch(hithinkClientProvider)
          .fetchLimitDownPool(dateMs: dateMs, page: page);
    });

/// 炸板股票池（按页）。
final limitBreakPoolProvider = FutureProvider.autoDispose
    .family<MarketPoolPage<LimitBreakPoolItem>, int>((ref, page) async {
      _keepAlive(ref);
      final dateMs = await _latestTradingDateMs(ref);
      return ref
          .watch(hithinkClientProvider)
          .fetchLimitBreakPool(dateMs: dateMs, page: page);
    });
