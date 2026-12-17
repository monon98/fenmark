import 'dart:convert';

import '../../l10n/l10n.dart';
import 'json_utils.dart';

/// 涨停统计（`GET /api/a-share/special-data/limit-up-statistics`）。
class LimitUpStatistics {
  const LimitUpStatistics({
    this.tradeDate = '',
    this.sealRate,
    this.openStockCount = 0,
    this.limitUpStockCount = 0,
    this.touchedLimitUpStockCount = 0,
    this.pageBoards = const [],
    this.exactBoards = const [],
  });

  factory LimitUpStatistics.fromJson(Map<String, Object?> json) {
    return LimitUpStatistics(
      tradeDate: asString(json['trade_date']) ?? '',
      sealRate: asDouble(json['seal_rate']),
      openStockCount: asInt(json['open_stock_count']) ?? 0,
      limitUpStockCount: asInt(json['limit_up_stock_count']) ?? 0,
      touchedLimitUpStockCount:
          asInt(json['touched_limit_up_stock_count']) ?? 0,
      pageBoards: [
        for (final item in asMapList(json['page_boards']))
          BoardLevelStat.fromJson(item),
      ],
      exactBoards: [
        for (final item in asMapList(json['exact_boards']))
          ExactBoardStat.fromJson(item),
      ],
    );
  }

  final String tradeDate;

  /// 封板率（0–1，`null` 表示当日无触板）。
  final double? sealRate;
  final int openStockCount;
  final int limitUpStockCount;
  final int touchedLimitUpStockCount;

  /// 一板/二板/三板/四板/五板及以上（`page_boards`）。
  final List<BoardLevelStat> pageBoards;

  /// 精确连板数分布（`exact_boards`）。
  final List<ExactBoardStat> exactBoards;
}

/// 连板层级的统计（`board_level`：one/two/three/four/five_plus）。
class BoardLevelStat {
  const BoardLevelStat({
    this.boardLevel = '',
    this.stockCount = 0,
    this.promotionRate,
  });

  factory BoardLevelStat.fromJson(Map<String, Object?> json) => BoardLevelStat(
    boardLevel: asString(json['board_level']) ?? '',
    stockCount: asInt(json['stock_count']) ?? 0,
    promotionRate: asDouble(json['promotion_rate']),
  );

  final String boardLevel;
  final int stockCount;

  /// 晋级率（0–1；一板无晋级率，为 `null`）。
  final double? promotionRate;

  String get label => switch (boardLevel) {
    'one' ||
    '1' ||
    'one_board' ||
    'first_board' => L10n.current.coreBoardLevelFirst,
    'two' || '2' || 'two_board' => L10n.current.coreBoardLevelTwo,
    'three' || '3' || 'three_board' => L10n.current.coreBoardLevelThree,
    'four' || '4' || 'four_board' => L10n.current.coreBoardLevelFour,
    'five_plus' ||
    '5' ||
    'five' ||
    'five_board' => L10n.current.coreBoardLevelFivePlus,
    _ => boardLevel,
  };
}

/// 精确连板数分布。
class ExactBoardStat {
  const ExactBoardStat({this.boardNum = 0, this.stockCount = 0});

  factory ExactBoardStat.fromJson(Map<String, Object?> json) => ExactBoardStat(
    boardNum: asInt(json['board_num']) ?? 0,
    stockCount: asInt(json['stock_count']) ?? 0,
  );

  final int boardNum;
  final int stockCount;
}

/// 连板天梯（`GET /api/a-share/special-data/limit-up-ladder`）。
class LimitUpLadder {
  const LimitUpLadder({this.dates = const [], this.days = const []});

  factory LimitUpLadder.fromJson(Map<String, Object?> json) {
    // `window.date_list` 的返回顺序文档未承诺；缺失时退回条目顺序，统一再排序。
    final window = json['window'];
    final windowDates = window is Map ? window['date_list'] : null;
    final dates = <String>[
      if (windowDates is List)
        for (final item in windowDates)
          if ((asString(item) ?? '').isNotEmpty) asString(item)!,
    ];
    if (dates.isEmpty) {
      dates.addAll([
        for (final day in asMapList(json['item']))
          if ((asString(day['date']) ?? '').isNotEmpty) asString(day['date'])!,
      ]);
    }
    // 按 `yyyyMMdd` 字典序倒序兜底，保证默认选中最新交易日。
    dates.sort((a, b) => b.compareTo(a));
    return LimitUpLadder(
      dates: dates,
      days: [
        for (final item in asMapList(json['item'])) LadderDay.fromJson(item),
      ],
    );
  }

  /// 窗口内交易日（新 → 旧）。
  final List<String> dates;
  final List<LadderDay> days;
}

/// 某一天的连板梯队。
class LadderDay {
  const LadderDay({this.date = '', this.boards = const {}});

  factory LadderDay.fromJson(Map<String, Object?> json) {
    final raw = json['boards'];
    final boards = <String, List<LadderStock>>{};
    if (raw is Map) {
      raw.forEach((key, value) {
        boards[key.toString()] = [
          for (final item in asMapList(value)) LadderStock.fromJson(item),
        ];
      });
    }
    return LadderDay(date: asString(json['date']) ?? '', boards: boards);
  }

  final String date;

  /// `two_board` / `three_board` / … / `seven_over` → 股票列表。
  final Map<String, List<LadderStock>> boards;

  /// 按梯队顺序（二板 → 七板以上）展开，只保留有股票的分组。
  List<MapEntry<String, List<LadderStock>>> get nonEmptyBoards {
    const order = [
      'two_board',
      'three_board',
      'four_board',
      'five_board',
      'six_board',
      'seven_over',
    ];
    return [
      for (final key in order)
        if ((boards[key] ?? const []).isNotEmpty) MapEntry(key, boards[key]!),
    ];
  }
}

/// 连板梯队里的一只股票。
class LadderStock {
  const LadderStock({
    this.thscode = '',
    this.name = '',
    this.boardNum = 0,
    this.sealNextday,
  });

  factory LadderStock.fromJson(Map<String, Object?> json) => LadderStock(
    thscode: asString(json['thscode']) ?? '',
    name: asString(json['name']) ?? '',
    boardNum: asInt(json['board_num']) ?? 0,
    sealNextday: asBool(json['seal_nextday']),
  );

  final String thscode;
  final String name;
  final int boardNum;

  /// 次日是否封板（历史日期有值，当日通常为 `null`）。
  final bool? sealNextday;
}

/// 龙虎榜个股（`GET /api/a-share/special-data/dragon-tiger-list`）。
class DragonTigerStock {
  const DragonTigerStock({
    this.thscode = '',
    this.name = '',
    this.change,
    this.concepts = const [],
    this.netValue,
    this.netRate,
    this.hotRank,
    this.buyValue,
    this.sellValue,
    this.limitReason = '',
    this.rangeDays = 1,
    this.hotMoneyNetValue,
    this.hotMoneyItemNetValue,
    this.hotMoneyItemNetRate,
    this.orgNetValue,
    this.orgNetRate,
    this.orgBuyNum,
    this.orgSellNum,
    this.amount,
  });

  factory DragonTigerStock.fromJson(Map<String, Object?> json) {
    return DragonTigerStock(
      thscode: asString(json['thscode']) ?? '',
      name: asString(json['name']) ?? '',
      change: asDouble(json['change']),
      concepts: [
        for (final concept in asMapList(json['concept_list']))
          if ((asString(concept['name']) ?? '').isNotEmpty)
            asString(concept['name'])!,
      ],
      netValue: asDouble(json['net_value']),
      netRate: asDouble(json['net_rate']),
      hotRank: asInt(json['hot_rank']),
      buyValue: asDouble(json['buy_value']),
      sellValue: asDouble(json['sell_value']),
      limitReason: asString(json['limit_reason']) ?? '',
      rangeDays: asInt(json['range_days']) ?? 1,
      hotMoneyNetValue: asDouble(json['hot_money_net_value']),
      hotMoneyItemNetValue: asDouble(json['hot_money_item_net_value']),
      hotMoneyItemNetRate: asDouble(json['hot_money_item_net_rate']),
      orgNetValue: asDouble(json['org_net_value']),
      orgNetRate: asDouble(json['org_net_rate']),
      orgBuyNum: asInt(json['org_buy_num']),
      orgSellNum: asInt(json['org_sell_num']),
      amount: asDouble(json['amount']),
    );
  }

  final String thscode;
  final String name;

  /// 当日涨跌幅（0.1 = 10%）。
  final double? change;
  final List<String> concepts;
  final double? netValue;
  final double? netRate;
  final int? hotRank;
  final double? buyValue;
  final double? sellValue;
  final String limitReason;
  final int rangeDays;
  final double? hotMoneyNetValue;

  /// 该游资在该股上的净买入金额（游资榜 `hot_money_items[].rows[]`）。
  final double? hotMoneyItemNetValue;

  /// 该游资在该股上的净买入占比，小数形式。
  final double? hotMoneyItemNetRate;

  /// 机构净买额（`board_type=org` 或游资 rows 内提供）。
  final double? orgNetValue;
  final double? orgNetRate;
  final int? orgBuyNum;
  final int? orgSellNum;

  /// 成交额。
  final double? amount;
}

/// 龙虎榜榜单。
class DragonTigerList {
  const DragonTigerList({
    this.tradeDate = '',
    this.boardType = 'all',
    this.stockCount = 0,
    this.stocks = const [],
    this.hotMoneyItems = const [],
  });

  factory DragonTigerList.fromJson(Map<String, Object?> json) {
    return DragonTigerList(
      tradeDate: asString(json['trade_date']) ?? '',
      boardType: asString(json['board_type']) ?? 'all',
      stockCount: asInt(json['stock_count']) ?? asInt(json['count']) ?? 0,
      stocks: [
        for (final item in asMapList(json['stock_items']))
          DragonTigerStock.fromJson(item),
      ],
      hotMoneyItems: [
        for (final item in asMapList(json['hot_money_items']))
          HotMoneyItem.fromJson(item),
      ],
    );
  }

  final String tradeDate;
  final String boardType;
  final int stockCount;
  final List<DragonTigerStock> stocks;

  /// `board_type=hot_money` 时按游资聚合的条目。
  final List<HotMoneyItem> hotMoneyItems;

  /// 当日榜单是否为空（含游资榜）。
  bool get isEmpty => stocks.isEmpty && hotMoneyItems.isEmpty;
}

/// 龙虎榜游资条目（`hot_money_items[]`）：按游资聚合，[rows] 为关联个股。
class HotMoneyItem {
  const HotMoneyItem({this.name = '', this.buying, this.rows = const []});

  factory HotMoneyItem.fromJson(Map<String, Object?> json) => HotMoneyItem(
    name: asString(json['name']) ?? '',
    buying: asDouble(json['buying']),
    rows: [
      for (final item in asMapList(json['rows']))
        DragonTigerStock.fromJson(item),
    ],
  );

  final String name;

  /// 游资席位净买入额。
  final double? buying;
  final List<DragonTigerStock> rows;
}

/// 热股榜条目（`GET /api/a-share/special-data/hot-stock-list`）。
class HotStock {
  const HotStock({
    this.thscode = '',
    this.name = '',
    this.rank = 0,
    this.heat = 0,
    this.rankChange = 0,
    this.rankTrend = 'flat',
  });

  factory HotStock.fromJson(Map<String, Object?> json) => HotStock(
    thscode: asString(json['thscode']) ?? '',
    name: asString(json['name']) ?? '',
    rank: asInt(json['rank']) ?? 0,
    // 接口返回的是字符串形式的大整数，个别上游会带小数（如 `1941909.0`）。
    heat: (asDouble(json['heat']) ?? 0).round(),
    rankChange: asInt(json['rank_change']) ?? 0,
    rankTrend: asString(json['rank_trend']) ?? 'flat',
  );

  final String thscode;
  final String name;
  final int rank;
  final int heat;

  /// 排名变化：正数为上升（名次前进）。
  final int rankChange;
  final String rankTrend;
}

/// 热榜周期：日榜 / 小时榜。
enum HotListPeriod {
  day('day'),
  hour('hour');

  const HotListPeriod(this.wire);

  final String wire;

  String get label => switch (this) {
    HotListPeriod.day => L10n.current.coreHotListPeriodDay,
    HotListPeriod.hour => L10n.current.coreHotListPeriodHour,
  };
}

/// 历史热股排行（`GET /api/a-share/special-data/hot-stock-list-history`）。
///
/// 历史条目只返回 `thscode/ticker/name/rank`，没有热度字段。
class HotStockHistory {
  const HotStockHistory({this.date = '', this.items = const []});

  factory HotStockHistory.fromJson(Map<String, Object?> json) =>
      HotStockHistory(
        date: asString(json['date']) ?? '',
        items: [
          for (final item in asMapList(json['item'])) HotStock.fromJson(item),
        ],
      );

  final String date;
  final List<HotStock> items;
}

/// 个股热榜排名走势（`GET /api/a-share/special-data/hot-stock-rank-trend`）。
///
/// 服务端只返回「入榜过」的自然日点位，未入榜日期不补点；`rank` 越小越靠前。
class HotStockRankTrend {
  const HotStockRankTrend({this.startDateMs, this.points = const []});

  factory HotStockRankTrend.fromJson(Map<String, Object?> json) =>
      HotStockRankTrend(
        startDateMs: asInt(json['timestamp']),
        points: [
          for (final item in asMapList(json['item']))
            if (asInt(item['rank']) != null) HotStockRankPoint.fromJson(item),
        ],
      );

  final int? startDateMs;
  final List<HotStockRankPoint> points;

  bool get isEmpty => points.isEmpty;

  /// 最新一日排名；服务端按日期升序返回，故取最后一点。
  int? get latestRank => points.isEmpty ? null : points.last.rank;
}

/// 排名走势的单日点位。
class HotStockRankPoint {
  const HotStockRankPoint({this.date = '', this.rank});

  factory HotStockRankPoint.fromJson(Map<String, Object?> json) =>
      HotStockRankPoint(
        date: asString(json['date']) ?? '',
        rank: asInt(json['rank']),
      );

  final String date;
  final int? rank;
}

/// 异动监控（`GET /api/a-share/special-data/abnormal-monitor-list`）。
class AbnormalMonitor {
  const AbnormalMonitor({
    this.thscode = '',
    this.name = '',
    this.startDateMs,
    this.endDateMs,
    this.monitorType = 0,
    this.monitorLabel = '',
  });

  factory AbnormalMonitor.fromJson(Map<String, Object?> json) =>
      AbnormalMonitor(
        thscode: asString(json['thscode']) ?? '',
        name: asString(json['name']) ?? '',
        startDateMs: asInt(json['start_date_ms']),
        endDateMs: asInt(json['end_date_ms']),
        monitorType: asInt(json['monitor_type']) ?? 0,
        monitorLabel: asString(json['monitor_label']) ?? '',
      );

  final String thscode;
  final String name;
  final int? startDateMs;
  final int? endDateMs;
  final int monitorType;
  final String monitorLabel;
}

/// 异动监控查询范围（`abnormal-monitor-list` 的 `state`）。
enum AbnMonitorState {
  current('current'),
  history('history');

  const AbnMonitorState(this.wire);

  final String wire;

  String get label => switch (this) {
    AbnMonitorState.current => L10n.current.coreAbnMonitorCurrent,
    AbnMonitorState.history => L10n.current.coreAbnMonitorHistory,
  };
}

/// 异动监控分页（`pagination{page,size,total,has_next}`）。
class AbnormalMonitorPage {
  const AbnormalMonitorPage({
    this.items = const [],
    this.page = 1,
    this.size = 30,
    this.total,
    this.hasNext = false,
  });

  factory AbnormalMonitorPage.fromJson(Map<String, Object?> json) {
    final pagination = asMap(json['pagination']);
    return AbnormalMonitorPage(
      items: [
        for (final item in asMapList(json['item']))
          AbnormalMonitor.fromJson(item),
      ],
      page: asInt(pagination?['page']) ?? 1,
      size: asInt(pagination?['size']) ?? 30,
      total: asInt(pagination?['total']),
      hasNext: pagination?['has_next'] == true,
    );
  }

  final List<AbnormalMonitor> items;
  final int page;
  final int size;
  final int? total;
  final bool hasNext;
}

/// 新股日历条目（`GET /api/a-share/ipo/calendar-list`）。
class IpoCalendarItem {
  const IpoCalendarItem({
    this.thscode = '',
    this.ticker = '',
    this.name = '',
    this.subscriptionCode = '',
    this.subscriptionDate = '',
    this.listingDate,
    this.issuePrice,
  });

  factory IpoCalendarItem.fromJson(Map<String, Object?> json) =>
      IpoCalendarItem(
        thscode: asString(json['thscode']) ?? '',
        ticker: asString(json['ticker']) ?? '',
        name: asString(json['name']) ?? '',
        subscriptionCode: asString(json['subscription_code']) ?? '',
        subscriptionDate: asString(json['subscription_date']) ?? '',
        listingDate: asString(json['listing_date']),
        issuePrice: asDouble(json['issue_price']),
      );

  final String thscode;
  final String ticker;
  final String name;
  final String subscriptionCode;
  final String subscriptionDate;

  /// 上市日期/发行价未确定时为 `null`。
  final String? listingDate;
  final double? issuePrice;
}

/// 集合竞价快照（`GET /api/a-share/auction/snapshot`）。
class AuctionQuote {
  const AuctionQuote({
    this.thscode = '',
    this.name = '',
    this.auctionPrice,
    this.auctionPct,
    this.auctionVolume,
    this.auctionAmount,
    this.auctionUnmatched,
    this.auctionTurnoverPct,
    this.auctionYesterdayRatioPct,
    this.auctionVolumeRatio,
    this.openPrice,
    this.preClosePrice,
    this.lastPrice,
    this.floatMarketCap,
  });

  factory AuctionQuote.fromJson(Map<String, Object?> json) => AuctionQuote(
    thscode: asString(json['thscode']) ?? '',
    name: asString(json['name']) ?? '',
    auctionPrice: asDouble(json['auction_price']),
    auctionPct: asDouble(json['auction_pct']),
    auctionVolume: asDouble(json['auction_volume']),
    auctionAmount: asDouble(json['auction_amount']),
    auctionUnmatched: asDouble(json['auction_unmatched']),
    auctionTurnoverPct: asDouble(json['auction_turnover_pct']),
    auctionYesterdayRatioPct: asDouble(json['auction_yesterday_ratio_pct']),
    auctionVolumeRatio: asDouble(json['auction_volume_ratio']),
    openPrice: asDouble(json['open_price']),
    preClosePrice: asDouble(json['pre_close_price']),
    lastPrice: asDouble(json['last_price']),
    floatMarketCap: asDouble(json['float_market_cap']),
  );

  final String thscode;
  final String name;

  /// 竞价价格与涨跌幅（`auction_pct` 单位是 %，如 0.3286 = +0.33%）。
  final double? auctionPrice;
  final double? auctionPct;
  final double? auctionVolume;
  final double? auctionAmount;

  /// 未匹配量（正买负卖，单位：手）。
  final double? auctionUnmatched;
  final double? auctionTurnoverPct;
  final double? auctionYesterdayRatioPct;
  final double? auctionVolumeRatio;

  /// 开盘价（终态时通常等于竞价价）。
  final double? openPrice;
  final double? preClosePrice;
  final double? lastPrice;
  final double? floatMarketCap;
}

/// 集合竞价快照响应（`GET /api/a-share/auction/snapshot`）。
class AuctionSnapshot {
  const AuctionSnapshot({
    this.timestamp,
    this.phase = '',
    this.dataStatus = '',
    this.total = 0,
    this.items = const [],
  });

  factory AuctionSnapshot.fromJson(Map<String, Object?> json) {
    return AuctionSnapshot(
      timestamp: asInt(json['timestamp']),
      phase: asString(json['auction_phase']) ?? '',
      dataStatus: asString(json['data_status']) ?? '',
      total: asInt(json['total']) ?? 0,
      items: [
        for (final item in asMapList(json['item'])) AuctionQuote.fromJson(item),
      ],
    );
  }

  final int? timestamp;
  final String phase;
  final String dataStatus;
  final int total;
  final List<AuctionQuote> items;

  /// 数据是否就绪。
  ///
  /// 服务端在竞价结束后返回 `final`、竞价中返回 `live`；空状态按就绪处理，
  /// 只有明确的「未生成」标识（如 `pending`/`empty`）才视为未就绪。
  bool get isReady =>
      dataStatus.isEmpty ||
      dataStatus == 'ready' ||
      dataStatus == 'final' ||
      dataStatus == 'live';

  /// 是否处于实时竞价阶段。
  bool get isLive => phase == 'live';
}

/// 短线风向标竞价基准（`GET /api/a-share/auction/short-term-benchmark`）。
class AuctionBenchmark {
  const AuctionBenchmark({
    this.timestamp,
    this.date = '',
    this.dateMs,
    this.items = const [],
  });

  factory AuctionBenchmark.fromJson(Map<String, Object?> json) {
    return AuctionBenchmark(
      timestamp: asInt(json['timestamp']),
      date: asString(json['date']) ?? '',
      dateMs: asInt(json['date_ms']),
      items: [
        for (final item in asMapList(json['item']))
          AuctionBenchmarkItem.fromJson(item),
      ],
    );
  }

  final int? timestamp;
  final String date;
  final int? dateMs;
  final List<AuctionBenchmarkItem> items;
}

/// 短线风向标基准个股（带「高开」「放量」等标签）。
class AuctionBenchmarkItem {
  const AuctionBenchmarkItem({
    this.thscode = '',
    this.ticker = '',
    this.name = '',
    this.auctionPct,
    this.tags = const [],
  });

  factory AuctionBenchmarkItem.fromJson(Map<String, Object?> json) {
    return AuctionBenchmarkItem(
      thscode: asString(json['thscode']) ?? '',
      ticker: asString(json['ticker']) ?? '',
      name: asString(json['name']) ?? '',
      auctionPct: asDouble(json['auction_pct']),
      tags: asStringList(json['tags']),
    );
  }

  final String thscode;
  final String ticker;
  final String name;
  final double? auctionPct;
  final List<String> tags;

  String get code => ticker.isNotEmpty ? ticker : thscode.split('.').first;
}

/// 集合竞价机会记录（`GET /api/a-share/special-data/auction-stock-opportunities`）。
class AuctionOpportunity {
  const AuctionOpportunity({
    this.thscode = '',
    this.ticker = '',
    this.name = '',
    this.warnType = '',
    this.warnName = '',
    this.warnTimestamp,
    this.bidPrice,
    this.bidChangeRatio,
    this.bidAmount,
    this.previousAmount,
    this.bidVolume,
    this.previousVolume,
    this.explain,
    this.grade,
    this.relatedBlock,
  });

  factory AuctionOpportunity.fromJson(Map<String, Object?> json) {
    return AuctionOpportunity(
      thscode: asString(json['thscode']) ?? '',
      ticker: asString(json['ticker']) ?? '',
      name: asString(json['name']) ?? '',
      warnType: asString(json['warn_type']) ?? '',
      warnName: asString(json['warn_name']) ?? '',
      warnTimestamp: asInt(json['warn_timestamp']),
      bidPrice: asDouble(json['bid_price']),
      bidChangeRatio: asDouble(json['bid_change_ratio']),
      bidAmount: asDouble(json['bid_amount']),
      previousAmount: asDouble(json['previous_amount']),
      bidVolume: asDouble(json['bid_volume']),
      previousVolume: asDouble(json['previous_volume']),
      explain: asString(json['explain']),
      grade: asString(json['grade']),
      relatedBlock: json['related_block'],
    );
  }

  final String thscode;
  final String ticker;
  final String name;
  final String warnType;
  final String warnName;

  /// 异动发生时间，毫秒时间戳。
  final int? warnTimestamp;

  /// 匹配价（元）。
  final double? bidPrice;

  /// 竞价涨幅，小数比例（0.01 = +1%）。
  final double? bidChangeRatio;

  /// 竞价金额与昨日成交额（元）。
  final double? bidAmount;
  final double? previousAmount;

  /// 竞价量与昨日成交量，数量单位未定义，仅作相对比较。
  final double? bidVolume;
  final double? previousVolume;

  /// 说明与评级原始值（可能是代码字符串，如 "1.0"）。
  final String? explain;
  final String? grade;

  /// 关联板块原始 JSON，保留原值。
  final Object? relatedBlock;

  String get code => ticker.isNotEmpty ? ticker : thscode.split('.').first;

  /// 发生时间 `HH:mm:ss`（本地时区）。
  String get timeLabel {
    final ts = warnTimestamp;
    if (ts == null) {
      return '';
    }
    final time = DateTime.fromMillisecondsSinceEpoch(ts);
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
  }
}

/// 集合竞价机会分页结果。
class AuctionOpportunityList {
  const AuctionOpportunityList({
    this.timestamp,
    this.tradeDate = '',
    this.mode = '',
    this.items = const [],
    this.page = 1,
    this.size = 20,
    this.total,
    this.hasNext = false,
  });

  factory AuctionOpportunityList.fromJson(Map<String, Object?> json) {
    final pagination = asMap(json['pagination']);
    return AuctionOpportunityList(
      timestamp: asInt(json['timestamp']),
      tradeDate: asString(json['trade_date']) ?? '',
      mode: asString(json['mode']) ?? '',
      items: [
        for (final item in asMapList(json['item']))
          AuctionOpportunity.fromJson(item),
      ],
      page: asInt(pagination?['page']) ?? 1,
      size: asInt(pagination?['size']) ?? 20,
      total: asInt(pagination?['total']),
      hasNext: pagination?['has_next'] == true,
    );
  }

  final int? timestamp;
  final String tradeDate;

  /// `real_time` / `history`。
  final String mode;
  final List<AuctionOpportunity> items;
  final int page;
  final int size;
  final int? total;
  final bool hasNext;
}

/// 集合竞价可选交易日期（`GET /api/a-share/special-data/auction-opportunity-dates`）。
class AuctionOpportunityDates {
  const AuctionOpportunityDates({
    this.timestamp,
    this.sourceUpdatedAt,
    this.dates = const [],
    this.latestDate = '',
  });

  factory AuctionOpportunityDates.fromJson(Map<String, Object?> json) {
    return AuctionOpportunityDates(
      timestamp: asInt(json['timestamp']),
      sourceUpdatedAt: asInt(json['source_updated_at']),
      dates: asStringList(json['dates']),
      latestDate: asString(json['latest_date']) ?? '',
    );
  }

  final int? timestamp;
  final int? sourceUpdatedAt;

  /// 可用日期，升序。
  final List<String> dates;
  final String latestDate;

  DateTime? get latest => DateTime.tryParse(latestDate);
}

/// 涨停股票池条目（`/api/a-share/special-data/limit-up-pool`）。
class LimitUpPoolItem {
  const LimitUpPoolItem({
    required this.thscode,
    required this.ticker,
    required this.name,
    this.lastPrice,
    this.changePct,
    this.limitUpTime = '',
    this.limitUpReason,
    this.continueDayText = '',
    this.continueDayCnt,
    this.sealMoney,
    this.maxSealMoney,
    this.openTimes,
    this.isSt = false,
    this.isNew = false,
  });

  factory LimitUpPoolItem.fromJson(Map<String, Object?> json) =>
      LimitUpPoolItem(
        thscode: asString(json['thscode']) ?? '',
        ticker: asString(json['ticker']) ?? '',
        name: asString(json['name']) ?? '',
        lastPrice: asDouble(json['last_price']),
        changePct: asDouble(json['price_change_ratio_pct']),
        limitUpTime: asString(json['limit_up_time']) ?? '',
        limitUpReason: asString(json['limit_up_reason']),
        continueDayText: asString(json['continue_day_text']) ?? '',
        continueDayCnt: asInt(json['continue_day_cnt']),
        sealMoney: asDouble(json['seal_money']),
        maxSealMoney: asDouble(json['max_seal_money']),
        openTimes: asInt(json['open_times']),
        isSt: asBool(json['is_st']),
        isNew: asBool(json['is_new']),
      );

  final String thscode;
  final String ticker;
  final String name;
  final double? lastPrice;
  final double? changePct;
  final String limitUpTime;
  final String? limitUpReason;
  final String continueDayText;
  final int? continueDayCnt;
  final double? sealMoney;
  final double? maxSealMoney;
  final int? openTimes;
  final bool isSt;
  final bool isNew;
}

/// 跌停股票池条目（`/api/a-share/special-data/limit-down-pool`）。
class LimitDownPoolItem {
  const LimitDownPoolItem({
    required this.thscode,
    required this.ticker,
    required this.name,
    this.lastPrice,
    this.changePct,
    this.firstLimitTime = '',
    this.lastLimitTime = '',
    this.turnoverRatioPct,
  });

  factory LimitDownPoolItem.fromJson(Map<String, Object?> json) =>
      LimitDownPoolItem(
        thscode: asString(json['thscode']) ?? '',
        ticker: asString(json['ticker']) ?? '',
        name: asString(json['name']) ?? '',
        lastPrice: asDouble(json['last_price']),
        changePct: asDouble(json['price_change_ratio_pct']),
        firstLimitTime: asString(json['first_limit_time']) ?? '',
        lastLimitTime: asString(json['last_limit_time']) ?? '',
        turnoverRatioPct: asDouble(json['turnover_ratio_pct']),
      );

  final String thscode;
  final String ticker;
  final String name;
  final double? lastPrice;
  final double? changePct;
  final String firstLimitTime;
  final String lastLimitTime;
  final double? turnoverRatioPct;
}

/// 炸板股票池条目（`/api/a-share/special-data/limit-break-pool`）。
class LimitBreakPoolItem {
  const LimitBreakPoolItem({
    required this.thscode,
    required this.ticker,
    required this.name,
    this.lastPrice,
    this.changePct,
    this.openTimes,
    this.firstSealTime,
    this.lastSealTime,
    this.turnoverRatioPct,
    this.turnover,
  });

  factory LimitBreakPoolItem.fromJson(Map<String, Object?> json) =>
      LimitBreakPoolItem(
        thscode: asString(json['thscode']) ?? '',
        ticker: asString(json['ticker']) ?? '',
        name: asString(json['name']) ?? '',
        lastPrice: asDouble(json['last_price']),
        changePct: asDouble(json['price_change_ratio_pct']),
        openTimes: asInt(json['open_times']),
        firstSealTime: asString(json['first_seal_time']),
        lastSealTime: asString(json['last_seal_time']),
        turnoverRatioPct: asDouble(json['turnover_ratio_pct']),
        turnover: asDouble(json['turnover']),
      );

  final String thscode;
  final String ticker;
  final String name;
  final double? lastPrice;
  final double? changePct;
  final int? openTimes;
  final String? firstSealTime;
  final String? lastSealTime;
  final double? turnoverRatioPct;
  final double? turnover;
}

/// 股票池分页外壳（三个池共用 pagination 结构）。
class MarketPoolPage<T> {
  const MarketPoolPage({
    required this.items,
    required this.total,
    required this.pages,
    required this.page,
    required this.size,
    this.timestampMs,
  });

  factory MarketPoolPage.fromJson(
    Map<String, Object?> json,
    T Function(Map<String, Object?> item) decode,
  ) {
    final pagination = asMap(json['pagination']);
    return MarketPoolPage(
      items: [for (final item in asMapList(json['item'])) decode(item)],
      total: asInt(pagination?['total']) ?? 0,
      pages: asInt(pagination?['pages']) ?? 0,
      page: asInt(pagination?['page']) ?? 1,
      size: asInt(pagination?['size']) ?? 0,
      timestampMs: asInt(json['timestamp']),
    );
  }

  final List<T> items;
  final int total;
  final int pages;
  final int page;
  final int size;
  final int? timestampMs;
}

/// 龙虎榜营业部（机构详情里的买卖席位）。
class DragonTigerDepartment {
  const DragonTigerDepartment({this.id = '', this.name = ''});

  factory DragonTigerDepartment.fromJson(Map<String, Object?> json) =>
      DragonTigerDepartment(
        id: asString(json['department_id']) ?? '',
        name: asString(json['name']) ?? '',
      );

  final String id;
  final String name;
}

/// 龙虎榜机构买卖区间（一日/三日）。
class DragonTigerInstitutionRange {
  const DragonTigerInstitutionRange({
    this.rangeDays = 1,
    this.startDate = '',
    this.endDate = '',
    this.orgBuyValue,
    this.orgSellValue,
    this.orgNetValue,
    this.orgBuyNum,
    this.orgSellNum,
    this.orgNetRate,
    this.buyDepartments = const [],
    this.sellDepartments = const [],
  });

  factory DragonTigerInstitutionRange.fromJson(Map<String, Object?> json) =>
      DragonTigerInstitutionRange(
        rangeDays: asInt(json['range_days']) ?? 1,
        startDate: asString(json['start_date']) ?? '',
        endDate: asString(json['end_date']) ?? '',
        orgBuyValue: asDouble(json['org_buy_value']),
        orgSellValue: asDouble(json['org_sell_value']),
        orgNetValue: asDouble(json['org_net_value']),
        orgBuyNum: asInt(json['org_buy_num']),
        orgSellNum: asInt(json['org_sell_num']),
        orgNetRate: asDouble(json['org_net_rate']),
        buyDepartments: [
          for (final item in asMapList(json['buy_departments']))
            if ((asString(item['department_id']) ?? '').isNotEmpty)
              DragonTigerDepartment.fromJson(item),
        ],
        sellDepartments: [
          for (final item in asMapList(json['sell_departments']))
            if ((asString(item['department_id']) ?? '').isNotEmpty)
              DragonTigerDepartment.fromJson(item),
        ],
      );

  final int rangeDays;
  final String startDate;
  final String endDate;
  final double? orgBuyValue;
  final double? orgSellValue;
  final double? orgNetValue;
  final int? orgBuyNum;
  final int? orgSellNum;
  final double? orgNetRate;
  final List<DragonTigerDepartment> buyDepartments;
  final List<DragonTigerDepartment> sellDepartments;
}

/// 个股机构交易详情（`special-data/dragon-tiger-stock-institution`）。
class DragonTigerInstitution {
  const DragonTigerInstitution({
    this.thscode = '',
    this.tradeDate = '',
    this.ranges = const [],
  });

  factory DragonTigerInstitution.fromJson(Map<String, Object?> json) =>
      DragonTigerInstitution(
        thscode: asString(json['thscode']) ?? '',
        tradeDate: asString(json['trade_date']) ?? '',
        ranges: [
          for (final item in asMapList(json['item']))
            DragonTigerInstitutionRange.fromJson(item),
        ],
      );

  final String thscode;
  final String tradeDate;
  final List<DragonTigerInstitutionRange> ranges;
}

/// 营业部经典战绩。
class DepartmentClassicRecord {
  const DepartmentClassicRecord({
    this.departmentId = '',
    this.departmentName = '',
    this.organizationId = '',
    this.thscode,
    this.stockName,
    this.boardPattern,
  });

  factory DepartmentClassicRecord.fromJson(Map<String, Object?> json) {
    final record = asMap(json['classic_record']);
    return DepartmentClassicRecord(
      departmentId: asString(json['department_id']) ?? '',
      departmentName: asString(json['department_name']) ?? '',
      organizationId: asString(json['organization_id']) ?? '',
      thscode: asString(record?['thscode']),
      stockName: asString(record?['name']),
      boardPattern: asString(record?['board_pattern']),
    );
  }

  final String departmentId;
  final String departmentName;
  final String organizationId;
  final String? thscode;
  final String? stockName;
  final String? boardPattern;

  bool get hasRecord => (thscode ?? '').isNotEmpty;
}

/// 营业部历史一条上榜记录。
class DepartmentHistoryItem {
  const DepartmentHistoryItem({
    this.thscode = '',
    this.name = '',
    this.tradeDate = '',
    this.changeRatio,
    this.netBuyAmount,
    this.rankType,
  });

  factory DepartmentHistoryItem.fromJson(Map<String, Object?> json) =>
      DepartmentHistoryItem(
        thscode: asString(json['thscode']) ?? '',
        name: asString(json['name']) ?? '',
        tradeDate: asString(json['trade_date']) ?? '',
        changeRatio: asDouble(json['change_ratio']),
        netBuyAmount: asDouble(json['net_buy_amount']),
        rankType: asInt(json['rank_type']),
      );

  final String thscode;
  final String name;
  final String tradeDate;
  final double? changeRatio;
  final double? netBuyAmount;
  final int? rankType;
}

class DepartmentHistoryPage {
  const DepartmentHistoryPage({
    this.items = const [],
    this.total,
    this.pages,
    this.page = 1,
  });

  factory DepartmentHistoryPage.fromJson(Map<String, Object?> json) {
    final pagination = asMap(json['pagination']) ?? const <String, Object?>{};
    return DepartmentHistoryPage(
      items: [
        for (final item in asMapList(json['item']))
          DepartmentHistoryItem.fromJson(item),
      ],
      total: asInt(pagination['total']),
      pages: asInt(pagination['pages']),
      page: asInt(pagination['page']) ?? 1,
    );
  }

  final List<DepartmentHistoryItem> items;
  final int? total;
  final int? pages;
  final int page;
}

/// 基金回测指标。
class FundBacktestMetrics {
  const FundBacktestMetrics({
    this.strategyReturn,
    this.fundReturn,
    this.excessReturn,
    this.winRate,
    this.maxDrawdown,
  });

  factory FundBacktestMetrics.fromJson(Map<String, Object?> json) =>
      FundBacktestMetrics(
        strategyReturn: asDouble(json['strategy_return']),
        fundReturn: asDouble(json['fund_return']),
        excessReturn: asDouble(json['excess_return']),
        winRate: asDouble(json['win_rate']),
        maxDrawdown: asDouble(json['max_drawdown']),
      );

  final double? strategyReturn;
  final double? fundReturn;
  final double? excessReturn;
  final double? winRate;
  final double? maxDrawdown;
}

class FundBacktestTrade {
  const FundBacktestTrade({
    this.tradeDate = '',
    this.type = '',
    this.price,
    this.amount,
    this.shares,
    this.profit,
  });

  factory FundBacktestTrade.fromJson(Map<String, Object?> json) =>
      FundBacktestTrade(
        tradeDate: asString(json['trade_date']) ?? '',
        type: asString(json['type']) ?? '',
        price: asDouble(json['price']),
        amount: asDouble(json['amount']),
        shares: asDouble(json['shares']),
        profit: asDouble(json['profit']),
      );

  final String tradeDate;
  final String type;
  final double? price;
  final double? amount;
  final double? shares;
  final double? profit;
}

/// 收益曲线点（按日期升序）。
class FundBacktestPoint {
  const FundBacktestPoint({required this.date, required this.value});

  final String date;
  final double value;
}

class FundBacktestResult {
  const FundBacktestResult({
    this.startDate = '',
    this.endDate = '',
    this.metrics = const FundBacktestMetrics(),
    this.tradeCount = 0,
    this.trades = const [],
    this.points = const [],
  });

  factory FundBacktestResult.fromJson(Map<String, Object?> json) =>
      FundBacktestResult(
        startDate: asString(json['start_date']) ?? '',
        endDate: asString(json['end_date']) ?? '',
        metrics: FundBacktestMetrics.fromJson(
          asMap(json['metrics']) ?? const <String, Object?>{},
        ),
        tradeCount: asInt(json['trade_count']) ?? 0,
        trades: [
          for (final item in asMapList(json['trades']))
            FundBacktestTrade.fromJson(item),
        ],
        points: _parseCurve(json['curve_points']),
      );

  /// 兼容 `[{ '2023-09-08': 0.1 }]` 与 `{ '2023-09-08': 0.1 }` 两种结构。
  static List<FundBacktestPoint> _parseCurve(Object? raw) {
    final values = <String, double>{};
    void add(String date, Object? value) {
      final v = asDouble(value);
      if (date.isNotEmpty && v != null) values[date] = v;
    }

    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          for (final entry in item.entries) {
            add(entry.key.toString(), entry.value);
          }
        }
      }
    } else if (raw is Map) {
      for (final entry in raw.entries) {
        add(entry.key.toString(), entry.value);
      }
    }
    final points = [
      for (final entry in values.entries)
        FundBacktestPoint(date: entry.key, value: entry.value),
    ]..sort((a, b) => a.date.compareTo(b.date));
    return points;
  }

  final String startDate;
  final String endDate;
  final FundBacktestMetrics metrics;
  final int tradeCount;
  final List<FundBacktestTrade> trades;
  final List<FundBacktestPoint> points;
}

/// 指标的状态规则（仅 `value_kind = 1` 的状态型指标返回）。
class FundBacktestStateRule {
  const FundBacktestStateRule({
    this.name = '',
    this.min,
    this.max,
    this.minInclusive = false,
    this.maxInclusive = false,
  });

  factory FundBacktestStateRule.fromJson(Map<String, Object?> json) =>
      FundBacktestStateRule(
        name: asString(json['name']) ?? '',
        min: asDouble(json['min']),
        max: asDouble(json['max']),
        minInclusive: json['minInclusive'] == true,
        maxInclusive: json['maxInclusive'] == true,
      );

  final String name;
  final double? min;
  final double? max;
  final bool minInclusive;
  final bool maxInclusive;

  /// 例如「走强：0 < 值 < 10」。
  String get rangeLabel {
    String num(double value) => value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
    if (min != null && max != null) {
      final lo = minInclusive ? '≤' : '<';
      final hi = maxInclusive ? '≤' : '<';
      return L10n.current.coreBacktestRuleRange(
        name,
        num(min!),
        lo,
        hi,
        num(max!),
      );
    }
    if (min != null) {
      return L10n.current.coreBacktestRuleMin(
        name,
        minInclusive ? '≥' : '>',
        num(min!),
      );
    }
    if (max != null) {
      return L10n.current.coreBacktestRuleMax(
        name,
        maxInclusive ? '≤' : '<',
        num(max!),
      );
    }
    return L10n.current.coreBacktestRuleAny(name);
  }
}

class FundBacktestIndicator {
  const FundBacktestIndicator({
    this.id,
    this.name = '',
    this.code = '',
    this.operations = '',
    this.description = '',
    this.type,
    this.valueKind,
    this.unit,
    this.stateRules = const [],
  });

  factory FundBacktestIndicator.fromJson(Map<String, Object?> json) =>
      FundBacktestIndicator(
        id: asInt(json['id']),
        name: asString(json['indicator_name']) ?? '',
        code: asString(json['indicator_code']) ?? '',
        operations: asString(json['support_operation']) ?? '',
        description: asString(json['description']) ?? '',
        type: asInt(json['type']),
        valueKind: asInt(json['value_kind']),
        unit: asString(json['unit']),
        stateRules: _parseStateRules(json['state_rules']),
      );

  /// `state_rules` 契约是 string，实测可能直接是数组；两种都兼容。
  static List<FundBacktestStateRule> _parseStateRules(Object? raw) {
    Object? value = raw;
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        value = jsonDecode(raw);
      } catch (_) {
        return const [];
      }
    }
    if (value is! List) {
      return const [];
    }
    return [
      for (final item in value)
        if (item is Map)
          FundBacktestStateRule.fromJson(Map<String, Object?>.from(item)),
    ];
  }

  final int? id;
  final String name;
  final String code;
  final String operations;
  final String description;

  /// 上游定义的指标类型（文档未给出枚举含义）。
  final int? type;

  /// 上游定义的值类型：0 数值型，1 状态型（配合 [stateRules]）。
  final int? valueKind;

  final String? unit;
  final List<FundBacktestStateRule> stateRules;

  bool get isStateKind => valueKind == 1;
}

/// A 股复权因子事件（除权除息）。
class AdjustmentEvent {
  const AdjustmentEvent({
    this.ticker = '',
    this.exDateMs,
    this.dividendPerShare,
    this.perShareBonus,
  });

  factory AdjustmentEvent.fromJson(Map<String, Object?> json) =>
      AdjustmentEvent(
        ticker: asString(json['ticker']) ?? '',
        exDateMs: asInt(json['ex_date_ms']),
        dividendPerShare: asDouble(json['dividend_per_share']),
        perShareBonus: asDouble(json['per_share_bonus']),
      );

  final String ticker;
  final int? exDateMs;
  final double? dividendPerShare;
  final double? perShareBonus;
}

/// 期货仓单一个交易日。
class WarehouseReceiptPoint {
  const WarehouseReceiptPoint({
    this.date = '',
    this.amount,
    this.amountChange,
    this.equivalentLots,
  });

  factory WarehouseReceiptPoint.fromJson(Map<String, Object?> json) =>
      WarehouseReceiptPoint(
        date: asString(json['date']) ?? '',
        amount: asDouble(json['amount']),
        amountChange: asDouble(json['amount_change']),
        equivalentLots: asDouble(json['equivalent_lots']),
      );

  final String date;
  final double? amount;
  final double? amountChange;
  final double? equivalentLots;
}

/// 个股异动原因（`GET /api/a-share/special-data/anomaly-analysis-list|stock`）。
///
/// 接口只返回当日快照；`tag_name` 是服务端给的展示名（涨停 / 大涨 / 快速拉升…）。
class AnomalyAnalysis {
  const AnomalyAnalysis({this.timestamp, this.items = const []});

  factory AnomalyAnalysis.fromJson(Map<String, Object?> json) =>
      AnomalyAnalysis(
        timestamp: asInt(json['timestamp']),
        items: [
          for (final item in asMapList(json['item']))
            AnomalyItem.fromJson(item),
        ],
      );

  /// 数据时间戳，毫秒级 Unix 时间戳。
  final int? timestamp;
  final List<AnomalyItem> items;

  bool get isEmpty => items.isEmpty;
}

/// 单条个股异动原因。
class AnomalyItem {
  const AnomalyItem({
    this.stockName = '',
    this.analysisContent = '',
    this.keywordList = const [],
    this.thscode = '',
    this.tagName = '',
  });

  factory AnomalyItem.fromJson(Map<String, Object?> json) => AnomalyItem(
    stockName: asString(json['stock_name']) ?? '',
    analysisContent: asString(json['analysis_content']) ?? '',
    keywordList: [
      for (final keyword in (json['keyword_list'] as List? ?? const []))
        if (keyword is String && keyword.isNotEmpty) keyword,
    ],
    thscode: asString(json['thscode']) ?? '',
    tagName: asString(json['tag_name']) ?? '',
  );

  final String stockName;
  final String analysisContent;
  final List<String> keywordList;
  final String thscode;
  final String tagName;
}

/// 日期区间异动解读（`GET /api/news/anomaly/analysis`）。
///
/// 与个股异动原因接口不是同一套标签；`was_truncated` 表示区间超过 30 天被截断。
class AnomalyNewsPage {
  const AnomalyNewsPage({this.items = const [], this.wasTruncated = false});

  factory AnomalyNewsPage.fromJson(Map<String, Object?> json) =>
      AnomalyNewsPage(
        items: [
          for (final item in asMapList(json['items']))
            AnomalyNewsItem.fromJson(item),
        ],
        wasTruncated: json['was_truncated'] == true,
      );

  final List<AnomalyNewsItem> items;
  final bool wasTruncated;

  bool get isEmpty => items.isEmpty;
}

/// 单条日期区间异动解读。
class AnomalyNewsItem {
  const AnomalyNewsItem({
    this.analysisId = '',
    this.domain = '',
    this.content = '',
    this.keyWords = const [],
    this.anomalyType,
    this.tagCode,
    this.tagName,
    this.linkUrl,
    this.createTimeMs,
  });

  factory AnomalyNewsItem.fromJson(Map<String, Object?> json) =>
      AnomalyNewsItem(
        analysisId: asString(json['analysis_id']) ?? '',
        domain: asString(json['domain']) ?? '',
        content: asString(json['analysis_content']) ?? '',
        keyWords: [
          for (final word in (json['key_word_list'] as List? ?? const []))
            if (word is String && word.isNotEmpty) word,
        ],
        anomalyType: asString(json['anomaly_type']),
        tagCode: asString(json['tag_code']),
        tagName: asString(json['tag_name']),
        linkUrl: asString(json['link_url']),
        createTimeMs: asInt(json['create_time']),
      );

  final String analysisId;
  final String domain;
  final String content;
  final List<String> keyWords;
  final String? anomalyType;
  final String? tagCode;
  final String? tagName;
  final String? linkUrl;
  final int? createTimeMs;
}

/// 港股新股认购日历（`GET /api/hk-share/ipo/calendar-list`）。
///
/// `issue_code` 是发行记录标识；正式证券代码未确定时 `thscode` 为 null。
class HkIpoCalendarItem {
  const HkIpoCalendarItem({
    this.issueCode = '',
    this.thscode,
    this.name = '',
    this.listingDate,
    this.issuePrice,
    this.currency,
    this.subscriptionEndDate,
    this.entryFee,
    this.issuePriceText,
  });

  factory HkIpoCalendarItem.fromJson(Map<String, Object?> json) =>
      HkIpoCalendarItem(
        issueCode: asString(json['issue_code']) ?? '',
        thscode: asString(json['thscode']),
        name: asString(json['name']) ?? '',
        listingDate: asString(json['listing_date']),
        issuePrice: asDouble(json['issue_price']),
        currency: asString(json['currency']),
        subscriptionEndDate: asString(json['subscription_end_date']),
        entryFee: asDouble(json['entry_fee']),
        issuePriceText: asString(json['issue_price_text']),
      );

  final String issueCode;
  final String? thscode;
  final String name;
  final String? listingDate;
  final double? issuePrice;
  final String? currency;
  final String? subscriptionEndDate;
  final double? entryFee;
  final String? issuePriceText;
}

/// 港股递表记录分页（`GET /api/hk-share/ipo/application-list`）。
class HkIpoApplicationPage {
  const HkIpoApplicationPage({
    this.items = const [],
    this.page = 1,
    this.size = 50,
    this.total,
    this.hasNext = false,
  });

  factory HkIpoApplicationPage.fromJson(Map<String, Object?> json) {
    final pagination = asMap(json['pagination']);
    return HkIpoApplicationPage(
      items: [
        for (final item in asMapList(json['item']))
          HkIpoApplicationItem.fromJson(item),
      ],
      page: asInt(pagination?['page']) ?? 1,
      size: asInt(pagination?['size']) ?? 50,
      total: asInt(pagination?['total']),
      hasNext: asBool(pagination?['has_next']),
    );
  }

  final List<HkIpoApplicationItem> items;
  final int page;
  final int size;

  /// 服务端未提供总数时为 null，翻页只看 [hasNext]。
  final int? total;
  final bool hasNext;
}

/// 单条港股递表记录。
class HkIpoApplicationItem {
  const HkIpoApplicationItem({this.companyName = '', this.applicationDate});

  factory HkIpoApplicationItem.fromJson(Map<String, Object?> json) =>
      HkIpoApplicationItem(
        companyName: asString(json['company_name']) ?? '',
        applicationDate: asString(json['application_date']),
      );

  final String companyName;
  final String? applicationDate;
}

/// 港股新股发行详情（`GET /api/hk-share/ipo/issue-detail`）。
class HkIpoIssueDetail {
  const HkIpoIssueDetail({
    this.issueCode = '',
    this.currency = 'HKD',
    this.issuePriceLower,
    this.issuePriceUpper,
    this.lotSize,
    this.entryFee,
  });

  factory HkIpoIssueDetail.fromJson(Map<String, Object?> json) {
    final range = asMap(json['issue_price_range']);
    return HkIpoIssueDetail(
      issueCode: asString(json['issue_code']) ?? '',
      currency: asString(json['currency']) ?? 'HKD',
      issuePriceLower: asDouble(range?['lower']),
      issuePriceUpper: asDouble(range?['upper']),
      lotSize: asInt(json['lot_size']),
      entryFee: asDouble(json['entry_fee']),
    );
  }

  final String issueCode;
  final String currency;
  final double? issuePriceLower;
  final double? issuePriceUpper;
  final int? lotSize;
  final double? entryFee;
}
