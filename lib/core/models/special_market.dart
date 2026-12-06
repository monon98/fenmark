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
    'one' || '1' || 'one_board' || 'first_board' => '首板',
    'two' || '2' || 'two_board' => '二板',
    'three' || '3' || 'three_board' => '三板',
    'four' || '4' || 'four_board' => '四板',
    'five_plus' || '5' || 'five' || 'five_board' => '五板+',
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
    // 接口在 `window.date_list` 给出新→旧的交易日；缺失时退回条目顺序。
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
}

/// 龙虎榜榜单。
class DragonTigerList {
  const DragonTigerList({
    this.tradeDate = '',
    this.boardType = 'all',
    this.stockCount = 0,
    this.stocks = const [],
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
    );
  }

  final String tradeDate;
  final String boardType;
  final int stockCount;
  final List<DragonTigerStock> stocks;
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
    // 接口返回的是字符串形式的大整数。
    heat:
        asInt(json['heat']) ?? int.tryParse(asString(json['heat']) ?? '') ?? 0,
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
  final double? preClosePrice;
  final double? lastPrice;
  final double? floatMarketCap;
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
