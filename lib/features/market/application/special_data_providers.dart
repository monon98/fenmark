import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/calendar/trading_calendar_provider.dart';
import '../../../core/config/market_clock.dart';
import '../../../core/di/keep_alive.dart';
import '../../../core/di/providers.dart';
import '../../../core/models/special_market.dart';
import '../../../core/network/hithink_client.dart';
import '../../../l10n/l10n.dart';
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

/// 同花顺热股榜（日榜/小时榜，最多 100 条）。
final hotStockListProvider = FutureProvider.autoDispose
    .family<List<HotStock>, HotListPeriod>(
      (ref, period) => ref
          .watch(hithinkClientProvider)
          .fetchHotStocks(period: period, limit: 100),
    );

/// 同花顺飙升榜（日榜/小时榜，最多 100 条）。
final skyrocketListProvider = FutureProvider.autoDispose
    .family<List<HotStock>, HotListPeriod>(
      (ref, period) => ref
          .watch(hithinkClientProvider)
          .fetchSkyrocketList(period: period, limit: 100),
    );

/// 历史热股排行（按自然日查询，返回该日榜单）。
final hotStockHistoryProvider = FutureProvider.autoDispose
    .family<HotStockHistory, DateTime>(
      (ref, date) =>
          ref.watch(hithinkClientProvider).fetchHotStockHistory(date: date),
    );

/// 个股排名走势的时间窗口（接口窗口上限一年）。
enum HotRankWindow {
  month(30),
  year(365);

  const HotRankWindow(this.days);

  final int days;

  /// 展示标签（随语言切换）。
  String get label => switch (this) {
    HotRankWindow.month => L10n.current.marketRange30Days,
    HotRankWindow.year => L10n.current.marketRange1Year,
  };
}

typedef HotRankTrendQuery = ({String thscode, HotRankWindow window});

/// 个股热榜排名走势：`30 天` 或 `1 年`。
///
/// 窗口在 provider 内计算，family 键只保留代码与窗口，避免页面重建时
/// 因「今天」变化而整棵子树重新请求。
final hotStockRankTrendProvider = FutureProvider.autoDispose
    .family<HotStockRankTrend, HotRankTrendQuery>((ref, query) {
      keepAliveFor(ref);
      final now = DateTime.now();
      final end = DateTime(now.year, now.month, now.day);
      final start = end.subtract(Duration(days: query.window.days - 1));
      return ref
          .watch(hithinkClientProvider)
          .fetchHotStockRankTrend(query.thscode, start: start, end: end);
    });

/// 异动监控页数据：保留已加载条目与翻页状态，切换范围时重新首屏加载。
class AbnormalMonitorView {
  const AbnormalMonitorView({
    this.state = AbnMonitorState.current,
    this.items = const [],
    this.page = 1,
    this.total,
    this.hasNext = false,
    this.loadingMore = false,
  });

  final AbnMonitorState state;
  final List<AbnormalMonitor> items;
  final int page;
  final int? total;
  final bool hasNext;
  final bool loadingMore;

  AbnormalMonitorView copyWith({
    List<AbnormalMonitor>? items,
    int? page,
    int? total,
    bool? hasNext,
    bool? loadingMore,
  }) => AbnormalMonitorView(
    state: state,
    items: items ?? this.items,
    page: page ?? this.page,
    total: total ?? this.total,
    hasNext: hasNext ?? this.hasNext,
    loadingMore: loadingMore ?? this.loadingMore,
  );
}

class AbnormalMonitorController
    extends AutoDisposeAsyncNotifier<AbnormalMonitorView> {
  @override
  Future<AbnormalMonitorView> build() => _fetch(AbnMonitorState.current, 1);

  Future<AbnormalMonitorView> _fetch(AbnMonitorState next, int page) async {
    final data = await ref
        .watch(hithinkClientProvider)
        .fetchAbnormalMonitor(state: next, page: page);
    return AbnormalMonitorView(
      state: next,
      items: data.items,
      page: data.page,
      total: data.total,
      hasNext: data.hasNext,
    );
  }

  /// 切换「当前 / 历史」范围，丢弃旧列表重新加载第一页。
  Future<void> switchState(AbnMonitorState next) async {
    if (state.valueOrNull?.state == next) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetch(next, 1));
  }

  /// 触底加载下一页，失败时保留已加载数据。
  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.loadingMore || !current.hasNext) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final next = await _fetch(current.state, current.page + 1);
      state = AsyncData(
        next.copyWith(items: [...current.items, ...next.items]),
      );
    } catch (_) {
      state = AsyncData(current.copyWith(loadingMore: false));
    }
  }
}

final abnormalMonitorControllerProvider =
    AsyncNotifierProvider.autoDispose<
      AbnormalMonitorController,
      AbnormalMonitorView
    >(AbnormalMonitorController.new);

/// 新股日历：`market` ∈ sh_sz/bj，`status` ∈ upcoming/subscribable/awaiting_listing。
typedef IpoCalendarQuery = ({String market, String status});

final ipoCalendarProvider = FutureProvider.autoDispose
    .family<List<IpoCalendarItem>, IpoCalendarQuery>(
      (ref, query) => ref
          .watch(hithinkClientProvider)
          .fetchIpoCalendar(market: query.market, status: query.status),
    );

/// 集合竞价快照查询键：代码串 + 阶段（`live`/`final`）。
typedef AuctionSnapshotQuery = ({String codes, String stage});

/// 解析逗号分隔的股票代码串。
List<String> _auctionCodes(String codes) => [
  for (final code in codes.split(','))
    if (code.trim().isNotEmpty) code.trim(),
];

/// 集合竞价快照：阶段 + 代码串。
///
/// 自动刷新走 [refresh]，强制重新请求且失败保留旧值（不整块闪错误态）；
/// 下拉刷新仍由页面 `ref.invalidate` 驱动。
class AuctionSnapshotController
    extends
        AutoDisposeFamilyAsyncNotifier<AuctionSnapshot, AuctionSnapshotQuery> {
  @override
  Future<AuctionSnapshot> build(AuctionSnapshotQuery query) {
    keepAliveFor(ref);
    return _fetch(ref.watch(hithinkClientProvider), query);
  }

  /// 自动刷新：强制重新请求；失败保留旧数据。
  Future<void> refresh() async {
    try {
      final next = await _fetch(ref.read(hithinkClientProvider), arg);
      state = AsyncValue.data(next);
    } catch (_) {
      // 静默保留旧值，等待下一轮或手动刷新。
    }
  }

  Future<AuctionSnapshot> _fetch(
    HithinkFinanceClient client,
    AuctionSnapshotQuery query,
  ) {
    return client.fetchAuctionSnapshots(
      _auctionCodes(query.codes),
      stage: query.stage,
    );
  }
}

/// 集合竞价快照；key 是代码串与阶段，family 用记录类型保证结构相等。
final auctionSnapshotProvider = AsyncNotifierProvider.autoDispose
    .family<AuctionSnapshotController, AuctionSnapshot, AuctionSnapshotQuery>(
      AuctionSnapshotController.new,
    );

/// 短线风向标竞价基准：key 为查询交易日。
class AuctionBenchmarkController
    extends AutoDisposeFamilyAsyncNotifier<AuctionBenchmark, DateTime> {
  @override
  Future<AuctionBenchmark> build(DateTime date) {
    return ref.watch(hithinkClientProvider).fetchShortTermBenchmark(date: date);
  }

  /// 自动刷新：强制重新请求；失败保留旧数据。
  Future<void> refresh() async {
    try {
      final next = await ref
          .read(hithinkClientProvider)
          .fetchShortTermBenchmark(date: arg);
      state = AsyncValue.data(next);
    } catch (_) {
      // 静默保留旧值。
    }
  }
}

/// 短线风向标竞价基准；key 为查询交易日。
final auctionBenchmarkProvider = AsyncNotifierProvider.autoDispose
    .family<AuctionBenchmarkController, AuctionBenchmark, DateTime>(
      AuctionBenchmarkController.new,
    );

/// 集合竞价页共用交易日；`null` 表示自动（基准取最近交易日、机会取最新可用日）。
final auctionTradeDateProvider = StateProvider<DateTime?>((ref) => null);

/// 集合竞价可选日期（升序 + `latest_date`）；接口每天只变一次，跨 Tab 缓存复用。
final auctionOpportunityDatesProvider = FutureProvider<AuctionOpportunityDates>(
  (ref) => ref.watch(hithinkClientProvider).fetchAuctionOpportunityDates(),
);

/// 集合竞价机会查询条件；列表页按条件分页拉取。
class AuctionOpportunityQuery {
  const AuctionOpportunityQuery({
    this.date,
    this.warnTypes = const [],
    this.market = 'a_share',
    this.excludeSt = false,
    this.page = 1,
  });

  final DateTime? date;
  final List<String> warnTypes;
  final String market;
  final bool excludeSt;
  final int page;

  AuctionOpportunityQuery copyWith({int? page}) => AuctionOpportunityQuery(
    date: date,
    warnTypes: warnTypes,
    market: market,
    excludeSt: excludeSt,
    page: page ?? this.page,
  );

  @override
  bool operator ==(Object other) =>
      other is AuctionOpportunityQuery &&
      other.date == date &&
      other.warnTypes.join(',') == warnTypes.join(',') &&
      other.market == market &&
      other.excludeSt == excludeSt &&
      other.page == page;

  @override
  int get hashCode =>
      Object.hash(date, warnTypes.join(','), market, excludeSt, page);
}

/// 集合竞价机会分页数据。
final auctionOpportunityProvider = FutureProvider.autoDispose
    .family<AuctionOpportunityList, AuctionOpportunityQuery>((ref, query) {
      return ref
          .watch(hithinkClientProvider)
          .fetchAuctionOpportunities(
            date: query.date,
            warnTypes: query.warnTypes,
            market: query.market,
            excludeSt: query.excludeSt,
            page: query.page,
          );
    });

/// 个股异动解读（按股票批量查询）；key 是逗号拼接的 thscode 串，
/// 详情页传单只、自选页传整页，family 用字符串保证相等性。
final anomalyAnalysisStockProvider = FutureProvider.autoDispose
    .family<List<AnomalyItem>, String>((ref, codes) {
      keepAliveFor(ref);
      final list = [
        for (final code in codes.split(','))
          if (code.trim().isNotEmpty) code.trim(),
      ];
      return ref.watch(hithinkClientProvider).fetchAnomalyAnalysisStock(list);
    });

/// 当日全市场异动原因；`tagCodes` 为空表示不按标签过滤。
final anomalyAnalysisListProvider = FutureProvider.autoDispose
    .family<AnomalyAnalysis, String>((ref, tagCodes) {
      final tags = [
        for (final code in tagCodes.split(','))
          if (code.trim().isNotEmpty) code.trim(),
      ];
      return ref
          .watch(hithinkClientProvider)
          .fetchAnomalyAnalysisList(tagCodes: tags);
    });

/// 日期区间异动解读查询键。
typedef AnomalyNewsQuery = ({DateTime begin, DateTime end});

final anomalyNewsProvider = FutureProvider.autoDispose
    .family<AnomalyNewsPage, AnomalyNewsQuery>(
      (ref, query) => ref
          .watch(hithinkClientProvider)
          .fetchAnomalyNews(begin: query.begin, end: query.end),
    );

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
