import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/special_market.dart';

/// 特色数据（市场情绪 / 龙虎榜 / 热股 / 异动 / 新股 / 竞价）。
///
/// 都是「当日快照型」数据，不需要落库；页面离开即释放，下拉刷新/重试时
/// 由页面 `ref.invalidate` 重新请求。

final limitUpStatisticsProvider = FutureProvider.autoDispose<LimitUpStatistics>(
  (ref) => ref.watch(hithinkClientProvider).fetchLimitUpStatistics(),
);

final limitUpLadderProvider = FutureProvider.autoDispose<LimitUpLadder>(
  (ref) => ref.watch(hithinkClientProvider).fetchLimitUpLadder(),
);

final dragonTigerListProvider = FutureProvider.autoDispose<DragonTigerList>(
  (ref) => ref.watch(hithinkClientProvider).fetchDragonTigerList(),
);

final hotStockListProvider = FutureProvider.autoDispose<List<HotStock>>(
  (ref) => ref.watch(hithinkClientProvider).fetchHotStocks(),
);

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
