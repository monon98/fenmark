import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/market_clock.dart';
import '../../../core/config/market_indices.dart';
import '../../../core/di/keep_alive.dart';
import '../../../core/di/providers.dart';
import '../../../core/error/app_error.dart';
import '../../../core/models/financial_snapshot.dart';
import '../../../core/models/financial_statement.dart';
import '../../../core/models/index_ref.dart';
import '../../../core/models/instrument.dart';
import '../../../core/models/kline.dart';
import '../../../core/models/quote.dart';
import '../../../core/models/special_market.dart';
import '../../../l10n/l10n.dart';
import '../../../core/models/valuation.dart';

/// 个股详情页数据（名称解析 + 行情快照）。
class StockDetail {
  const StockDetail({
    required this.thscode,
    this.instrument,
    this.quote,
    this.asOf,
    this.stale = false,
    this.error,
  });

  final String thscode;
  final Instrument? instrument;
  final Quote? quote;
  final DateTime? asOf;
  final bool stale;
  final AppError? error;

  /// 展示名：中文名 → 代码。
  String get displayName => instrument?.name ?? thscode;
}

/// 指数只有日 K、没有复权；UI 上的周期/复权选择对指数不生效。
({KlineInterval interval, AdjustType adjust}) effectiveKlineParams({
  required bool isIndex,
  required KlineInterval interval,
  required AdjustType adjust,
}) => isIndex
    ? (interval: KlineInterval.day, adjust: AdjustType.none)
    : (interval: interval, adjust: adjust);

/// 个股 / 指数详情：一次拉取「名称 + 快照」，缓存优先（`docs/api-contract.md` §3.1）。
final stockDetailProvider = AsyncNotifierProvider.autoDispose
    .family<StockDetailController, StockDetail, String>(
      StockDetailController.new,
    );

class StockDetailController
    extends AutoDisposeFamilyAsyncNotifier<StockDetail, String> {
  @override
  Future<StockDetail> build(String thscode) async {
    keepAliveFor(ref);
    return _load(forceRefresh: false);
  }

  /// 自动刷新行情头：仅强制重新拉快照，不带动估值、K 线、财务等其它区块；
  /// 失败保留旧行情，等下一轮再试。
  Future<void> refreshQuotes() async {
    if (state.valueOrNull == null) {
      return;
    }
    try {
      final next = await _load(forceRefresh: true);
      state = AsyncValue.data(next);
    } catch (_) {
      // 自动刷新失败保留旧数据，页面不弹错误。
    }
  }

  Future<StockDetail> _load({required bool forceRefresh}) async {
    final thscode = arg;
    final quotes = ref.read(quoteRepositoryProvider);
    final instruments = ref.read(instrumentRepositoryProvider);

    final ttl = MarketClock.isTrading()
        ? AppConfig.quoteTtlTrading
        : AppConfig.quoteTtlClosed;

    // 先解析标的类型：指数走 `/api/a-share-index/*`，用 A 股端点会报参数错误。
    final names = await instruments.resolve([thscode]);
    final instrument = names[thscode];
    // 搜索接口不一定返回指数标的，解析不到名称时要靠代码本身兜底判断，
    // 否则会拿指数代码去查 A 股端点，服务端返回 `Target not found`。
    final isIndex =
        instrument?.assetType == AssetType.marketIndex ||
        isMarketIndexCode(thscode);
    final result = await quotes.loadQuotes(
      [thscode],
      ttl: ttl,
      isIndex: isIndex,
      forceRefresh: forceRefresh,
    );

    return StockDetail(
      thscode: thscode,
      instrument: instrument,
      quote: result.quotes.isEmpty ? null : result.quotes.first,
      asOf: result.asOf,
      stale: result.stale,
      error: result.error,
    );
  }
}

/// 详情页「最近日 K」列表展示的根数（卡片内固定高度滚动）。
const int _recentKlineCount = 20;

/// 一根「最近日 K」：行情投影 + 上一交易日收盘价（用于计算涨跌）。
typedef RecentKline = ({Quote bar, double? prevClose});

/// 估值快照（详情页「估值」区块）。
///
/// 仓库层已把失败折叠成空 Map，因此这里通常只会得到 `null`（无数据）而不是错误；
/// 页面据此隐藏整块，不影响主行情。
final stockValuationProvider = FutureProvider.autoDispose
    .family<Valuation?, String>((ref, thscode) async {
      keepAliveFor(ref);
      // 指数没有 PE/PB 等估值指标，直接跳过请求（避免无意义的接口报错）。
      final instruments = await ref.watch(instrumentRepositoryProvider).resolve(
        [thscode],
      );
      if (instruments[thscode]?.assetType == AssetType.marketIndex ||
          isMarketIndexCode(thscode)) {
        return null;
      }
      final valuations = await ref
          .watch(quoteRepositoryProvider)
          .loadValuations([thscode]);
      return valuations[thscode];
    });

/// 最近 5 个交易日的日 K（升序，最后一行是最近一个交易日）。
///
/// 走 [QuoteRepository.loadHistory] 复用其缓存与 stale 降级策略；
/// 完整日 K 序列（升序），K 线图与最近 5 日列表共用，避免重复请求。
///
/// 走 [QuoteRepository.loadHistory] 复用其缓存与 stale 降级策略；
/// 按时间排序后再交给图表，服务端顺序差异不影响 x 轴。
/// K 线查询参数：代码 + 周期 + 复权。
///
/// 「展示区间」是视窗缩放，不进请求 key：切换近 1 年/近 1 月不应该重新拉数据，
/// 所以这里只按周期取**该周期最大预设区间**的整段数据，缩放与续拉都在客户端完成。
///
/// 用 record 而非类：Dart record 自带结构相等，可直接做 Riverpod family 的 key，
/// 切换周期时不会因为对象不相等而误命中旧缓存。
typedef KlineQuery = ({
  String thscode,
  KlineInterval interval,
  AdjustType adjust,
});

/// 默认查询：日 K · 前复权（「最近日 K」列表也用它）。
const KlineQuery defaultKlineQuery = (
  thscode: '',
  interval: KlineInterval.day,
  adjust: AdjustType.forward,
);

/// 每个周期首次加载的窗口：取该周期「最大预设区间 + 一点余量」。
/// 日 K 最多看 1 年（260 根内）、周 K 最多 5 年（约 260 根）、月 K 最多 10 年（约 120 根），
/// 一屏缩放预设全都覆盖，不产生额外请求；继续左拖再按页续拉更早。
int loadedWindowDays(KlineInterval interval) => switch (interval) {
  KlineInterval.day => 366,
  KlineInterval.week => 1826,
  KlineInterval.month => 3650,
};

final stockKlineBarsProvider = FutureProvider.autoDispose
    .family<List<Quote>, KlineQuery>((ref, query) async {
      keepAliveFor(ref);
      final now = DateTime.now();
      final instruments = await ref.watch(instrumentRepositoryProvider).resolve(
        [query.thscode],
      );
      final isIndex =
          instruments[query.thscode]?.assetType == AssetType.marketIndex ||
          isMarketIndexCode(query.thscode);
      // 指数只有日 K，且没有复权概念：即使 UI 传了周/月，也强制回落。
      final params = effectiveKlineParams(
        isIndex: isIndex,
        interval: query.interval,
        adjust: query.adjust,
      );
      final result = await ref
          .watch(quoteRepositoryProvider)
          .loadHistory(
            query.thscode,
            start: now.subtract(
              Duration(days: loadedWindowDays(params.interval)),
            ),
            end: now,
            ttl: AppConfig.klineTtl,
            interval: params.interval,
            adjust: params.adjust,
            isIndex: isIndex,
          );
      return [...result.quotes]
        ..sort((a, b) => (a.timestamp ?? 0).compareTo(b.timestamp ?? 0));
    });

/// 最近 20 个交易日（升序，最后一行是最近一个交易日）。
///
/// 直接复用 [stockKlineBarsProvider] 的结果，额外算出每根的「前收」用于涨跌。
final stockRecentKlinesProvider = FutureProvider.autoDispose
    .family<List<RecentKline>, String>((ref, thscode) async {
      keepAliveFor(ref);
      final bars = await ref.watch(
        stockKlineBarsProvider((
          thscode: thscode,
          interval: defaultKlineQuery.interval,
          adjust: defaultKlineQuery.adjust,
        )).future,
      );
      if (bars.isEmpty) {
        return const <RecentKline>[];
      }
      final start = bars.length <= _recentKlineCount
          ? 0
          : bars.length - _recentKlineCount;
      return <RecentKline>[
        for (var i = start; i < bars.length; i++)
          (bar: bars[i], prevClose: i == 0 ? null : bars[i - 1].lastPrice),
      ];
    });

/// 最近 3 个「已到披露日」的报告期（倒序）：Q3 10/31、中报 8/31、Q1/年报 4/30。
///
/// 披露日之后接口才可能有数据；提前请求只会拿到 `code=0` 但 abilities 为空，
/// 所以这里直接按披露日筛，正常情况第一个就能命中。
List<String> financialReportCandidates(DateTime now) {
  final reports = <String>[];
  for (var year = now.year; reports.length < 3 && year >= 2000; year--) {
    final candidates = <({String report, DateTime published})>[
      (report: '$year-3', published: DateTime(year, 10, 31)),
      (report: '$year-2', published: DateTime(year, 8, 31)),
      (report: '$year-1', published: DateTime(year, 4, 30)),
      (report: '${year - 1}-4', published: DateTime(year, 4, 30)),
    ];
    for (final candidate in candidates) {
      if (reports.length >= 3) {
        break;
      }
      if (candidate.published.isAfter(now) ||
          reports.contains(candidate.report)) {
        continue;
      }
      reports.add(candidate.report);
    }
  }
  return reports;
}

/// 最近一期财报指标（详情页「财务指标」区块）。
///
/// 指数没有财报，直接返回 null；个股按候选报告期依次尝试，失败或空数据继续下一个，
/// 全部拿不到就返回 null，由页面隐藏整块（与估值块同样的降级策略）。
final stockFinancialsProvider =
    FutureProvider.family<FinancialSnapshot?, String>((ref, thscode) async {
      ref.keepAlive();
      final instruments = await ref.watch(instrumentRepositoryProvider).resolve(
        [thscode],
      );
      if (instruments[thscode]?.assetType == AssetType.marketIndex ||
          isMarketIndexCode(thscode)) {
        return null;
      }
      final client = ref.watch(hithinkClientProvider);
      for (final report in financialReportCandidates(DateTime.now())) {
        try {
          final snapshot = await client.fetchFinancials(
            thscode,
            report: report,
          );
          if (snapshot.hasData) {
            return snapshot;
          }
        } on AppError {
          // 该期没有数据或请求失败：换下一个报告期。
        }
      }
      return null;
    });

/// 报表种类：利润表 / 资产负债表 / 现金流量表。
enum StatementKind {
  income,
  balance,
  cashFlow;

  /// 展示名按当前语言取，不缓存。
  String get label => switch (this) {
    StatementKind.income => L10n.current.stockStatementIncome,
    StatementKind.balance => L10n.current.stockStatementBalance,
    StatementKind.cashFlow => L10n.current.stockStatementCashFlow,
  };
}

/// 财务报表：按 [StatementPeriod] 拉取最近 20 期，切换报表/口径时各请求一次。
final financialStatementProvider =
    FutureProvider.family<
      FinancialStatement,
      ({String thscode, StatementKind kind, StatementPeriod period})
    >((ref, arg) {
      final client = ref.watch(hithinkClientProvider);
      return switch (arg.kind) {
        StatementKind.income => client.fetchIncomeStatement(
          arg.thscode,
          period: arg.period,
        ),
        StatementKind.balance => client.fetchBalanceSheet(
          arg.thscode,
          period: arg.period,
        ),
        StatementKind.cashFlow => client.fetchCashFlowStatement(
          arg.thscode,
          period: arg.period,
        ),
      };
    });

/// K 线「趋势图」的基准指数近 3 年日 K。
///
/// [codesKey] 为逗号分隔的指数代码（来自 [klineComparePrefsProvider] 的选择）。
/// 指数批量接口只支持日线，因此对比图统一用日线基准；个股侧可以是周/月 K，
/// 图表按「日期 ≤ 个股日期」的最近一根基准对齐，避免周 K 日期对不上。
///
/// 全局缓存：不做 autoDispose，同一进程内同一组基准只拉一次，
/// 切换个股/往返详情页直接复用。
final compareBenchmarksProvider =
    FutureProvider.family<Map<String, List<Quote>>, String>((
      ref,
      codesKey,
    ) async {
      final codes = [
        for (final code in codesKey.split(','))
          if (code.trim().isNotEmpty) code.trim(),
      ];
      if (codes.isEmpty) {
        return const {};
      }
      final now = DateTime.now();
      final raw = await ref
          .watch(hithinkClientProvider)
          .fetchIndexHistoryBatch(
            codes,
            start: now.subtract(const Duration(days: 1096)),
            end: now,
          );
      return {
        for (final entry in raw.entries)
          entry.key: <Quote>[
            for (final bar in entry.value)
              Quote(
                thscode: bar.thscode,
                timestamp: bar.dateMs,
                lastPrice: bar.closePrice,
                openPrice: bar.openPrice,
                highPrice: bar.highPrice,
                lowPrice: bar.lowPrice,
                volume: bar.volume,
                turnover: bar.turnover,
              ),
          ]..sort((a, b) => (a.timestamp ?? 0).compareTo(b.timestamp ?? 0)),
      };
    });

/// 个股所属指数/板块（行业/地域/概念等）。
///
/// 只对 A 股有意义：指数/基金详情页直接返回空，UI 据此隐藏板块卡。
final stockIndexRefsProvider = FutureProvider.family<List<IndexRef>, String>((
  ref,
  thscode,
) {
  if (isMarketIndexCode(thscode)) {
    return Future.value(const <IndexRef>[]);
  }
  return ref.watch(hithinkClientProvider).fetchStockIndexList(thscode);
});

/// A 股复权因子事件（除权除息），基本面 Tab 的「复权事件」卡使用。
///
/// 不用 `autoDispose`：卡片在长列表里会随滚动销毁重建，autoDispose 会让
/// 它每次回到视口都重新请求一遍（用户看到的「反复加载」）。
final adjustmentEventsProvider =
    FutureProvider.family<List<AdjustmentEvent>, String>((ref, thscode) {
      ref.keepAlive();
      return ref.watch(hithinkClientProvider).fetchAdjustmentFactors(thscode);
    });
