import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/calendar/trading_calendar_provider.dart';
import '../../../core/config/market_clock.dart';
import '../../../core/di/providers.dart';
import '../../../core/models/special_market.dart';
import 'special_trade_date_provider.dart';

/// 特色数据（涨跌停专题 / 龙虎榜 / 热股 / 异动 / 新股 / 竞价）。
///
/// 都是「当日快照型」数据，不需要落库；页面离开即释放，下拉刷新/重试时
/// 由页面 `ref.invalidate` 重新请求。

final limitUpStatisticsProvider = FutureProvider.autoDispose<LimitUpStatistics>(
  (ref) async {
    // 先等交易日历就绪，节假日也能正确回退到上一交易日（缓存命中时无延迟）。
    final client = ref.watch(hithinkClientProvider);
    await ref.watch(tradingCalendarProvider.future);
    // 用户选定交易日后跟随选择；默认 09:00 前/休市取上一交易日。
    final date = ref.watch(specialTradeDateProvider) ?? MarketClock.tradeDate();
    return client.fetchLimitUpStatistics(date: date);
  },
);

final limitUpLadderProvider = FutureProvider.autoDispose<LimitUpLadder>((
  ref,
) async {
  final ladder = await ref.watch(hithinkClientProvider).fetchLimitUpLadder();
  return trimPendingLadderDay(ladder, DateTime.now());
});

/// 09:00 前服务端会把「今天」放进天梯窗口，但当天梯队为空；
/// 裁掉这个空白首日，避免天梯顶部出现一个没有内容的日期。
LimitUpLadder trimPendingLadderDay(LimitUpLadder ladder, DateTime now) {
  if (!MarketClock.isBeforeDataStart(now)) {
    return ladder;
  }
  final today = _dateKey(now);
  final days = [
    for (final day in ladder.days)
      if (_dateKeyOf(day.date) != today || day.nonEmptyBoards.isNotEmpty) day,
  ];
  if (days.length == ladder.days.length) {
    return ladder;
  }
  return LimitUpLadder(
    dates: [
      for (final date in ladder.dates)
        if (_dateKeyOf(date) != today) date,
    ],
    days: days,
  );
}

String _dateKey(DateTime value) {
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '${value.year}$month$day';
}

/// 兼容 `20261207` / `2026-12-07` 两种日期写法。
String _dateKeyOf(String value) {
  final digits = value.replaceAll(RegExp(r'\D'), '');
  return digits.length >= 8 ? digits.substring(0, 8) : digits;
}

/// 龙虎榜：`all` 全部 / `org` 机构榜 / `hot_money` 游资榜。
///
/// 显式按 [MarketClock.tradeDate] 传交易日；龙虎榜是 T 日盘后发布，
/// 交易日白天查当天会为空，此时回退到上一交易日，避免整页空白。
/// 页面展示服务端返回的 `trade_date`（实际数据日期）。
final dragonTigerListProvider = FutureProvider.autoDispose
    .family<DragonTigerList, String>((ref, boardType) async {
      final client = ref.watch(hithinkClientProvider);
      final requested = MarketClock.dragonTigerDate();
      final list = await client.fetchDragonTigerList(
        boardType: boardType,
        date: requested,
      );
      if (!list.isEmpty) {
        return list;
      }
      final now = DateTime.now();
      final isToday =
          requested.year == now.year &&
          requested.month == now.month &&
          requested.day == now.day;
      if (!isToday) {
        return list;
      }
      return client.fetchDragonTigerList(
        boardType: boardType,
        date: MarketClock.previousTradingDay(requested),
      );
    });

/// 同花顺热股榜（日榜/小时榜）。
final hotStockListProvider = FutureProvider.autoDispose
    .family<List<HotStock>, HotListPeriod>(
      (ref, period) =>
          ref.watch(hithinkClientProvider).fetchHotStocks(period: period),
    );

/// 同花顺飙升榜（日榜/小时榜）。
final skyrocketListProvider = FutureProvider.autoDispose
    .family<List<HotStock>, HotListPeriod>(
      (ref, period) =>
          ref.watch(hithinkClientProvider).fetchSkyrocketList(period: period),
    );

/// 历史热股排行（按自然日查询，返回该日榜单）。
final hotStockHistoryProvider = FutureProvider.autoDispose
    .family<HotStockHistory, DateTime>(
      (ref, date) =>
          ref.watch(hithinkClientProvider).fetchHotStockHistory(date: date),
    );

/// 个股热榜排名走势：默认近 30 个自然日（接口窗口上限一年）。
///
/// 窗口在 provider 内计算，family 键只保留 `thscode`，避免页面重建时
/// 因「今天」变化而整棵子树重新请求。
final hotStockRankTrendProvider = FutureProvider.autoDispose
    .family<HotStockRankTrend, String>((ref, thscode) {
      final now = DateTime.now();
      final end = DateTime(now.year, now.month, now.day);
      final start = end.subtract(const Duration(days: 29));
      return ref
          .watch(hithinkClientProvider)
          .fetchHotStockRankTrend(thscode, start: start, end: end);
    });

final abnormalMonitorProvider =
    FutureProvider.autoDispose<List<AbnormalMonitor>>(
      (ref) => ref.watch(hithinkClientProvider).fetchAbnormalMonitor(),
    );

/// 新股日历：`market` ∈ sh_sz/bj，`status` ∈ upcoming/subscribable/awaiting_listing。
typedef IpoCalendarQuery = ({String market, String status});

final ipoCalendarProvider = FutureProvider.autoDispose
    .family<List<IpoCalendarItem>, IpoCalendarQuery>(
      (ref, query) => ref
          .watch(hithinkClientProvider)
          .fetchIpoCalendar(market: query.market, status: query.status),
    );

/// 集合竞价快照；key 是逗号拼接的 thscode 串（family 用字符串保证相等性）。
final auctionSnapshotProvider = FutureProvider.autoDispose
    .family<List<AuctionQuote>, String>((ref, codes) {
      final list = [
        for (final code in codes.split(','))
          if (code.trim().isNotEmpty) code.trim(),
      ];
      return ref.watch(hithinkClientProvider).fetchAuctionSnapshots(list);
    });

/// 个股异动解读（按股票批量查询）；key 是逗号拼接的 thscode 串，
/// 详情页传单只、自选页传整页，family 用字符串保证相等性。
final anomalyAnalysisStockProvider = FutureProvider.autoDispose
    .family<List<AnomalyItem>, String>((ref, codes) {
      final list = [
        for (final code in codes.split(','))
          if (code.trim().isNotEmpty) code.trim(),
      ];
      return ref.watch(hithinkClientProvider).fetchAnomalyAnalysisStock(list);
    });

/// 港股认购与待上市日历；`status` ∈ subscribable / awaiting_listing。
final hkIpoCalendarProvider = FutureProvider.autoDispose
    .family<List<HkIpoCalendarItem>, String>(
      (ref, status) =>
          ref.watch(hithinkClientProvider).fetchHkIpoCalendar(status),
    );

/// 港股递表记录（每页 50 条，按页码取）。
final hkIpoApplicationProvider = FutureProvider.autoDispose
    .family<HkIpoApplicationPage, int>(
      (ref, page) =>
          ref.watch(hithinkClientProvider).fetchHkIpoApplications(page: page),
    );

/// 港股新股发行详情（招股区间 / 每手 / 入场费）。
final hkIpoIssueDetailProvider = FutureProvider.autoDispose
    .family<HkIpoIssueDetail, String>(
      (ref, issueCode) =>
          ref.watch(hithinkClientProvider).fetchHkIpoIssueDetail(issueCode),
    );
