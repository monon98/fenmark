import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/market_clock.dart';
import '../../../core/di/providers.dart';
import '../../../core/error/app_error.dart';
import '../../../core/models/instrument.dart';
import '../../../core/models/quote.dart';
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

/// 个股详情：一次拉取「名称 + 快照」，缓存优先（`docs/api-contract.md` §3.1）。
final stockDetailProvider = FutureProvider.autoDispose
    .family<StockDetail, String>((ref, thscode) async {
      final quotes = ref.watch(quoteRepositoryProvider);
      final instruments = ref.watch(instrumentRepositoryProvider);

      final ttl = MarketClock.isTrading()
          ? AppConfig.quoteTtlTrading
          : AppConfig.quoteTtlClosed;

      final result = await quotes.loadQuotes([thscode], ttl: ttl);
      final names = await instruments.resolve([thscode]);

      return StockDetail(
        thscode: thscode,
        instrument: names[thscode],
        quote: result.quotes.isEmpty ? null : result.quotes.first,
        asOf: result.asOf,
        stale: result.stale,
        error: result.error,
      );
    });

/// 详情页展示的日 K 根数（`docs/ui-design-spec.md`：只做轻量列表，不画复杂图表）。
const int _recentKlineCount = 5;

/// 拉取窗口：180 天足以覆盖 5 个交易日，也能为窗口内第一根算出前收。
const int _recentKlineWindowDays = 180;

/// 一根「最近日 K」：行情投影 + 上一交易日收盘价（用于计算涨跌）。
typedef RecentKline = ({Quote bar, double? prevClose});

/// 估值快照（详情页「估值」区块）。
///
/// 仓库层已把失败折叠成空 Map，因此这里通常只会得到 `null`（无数据）而不是错误；
/// 页面据此隐藏整块，不影响主行情。
final stockValuationProvider = FutureProvider.autoDispose
    .family<Valuation?, String>((ref, thscode) async {
      final valuations = await ref
          .watch(quoteRepositoryProvider)
          .loadValuations([thscode]);
      return valuations[thscode];
    });

/// 最近 5 个交易日的日 K（升序，最后一行是最近一个交易日）。
///
/// 走 [QuoteRepository.loadHistory] 复用其缓存与 stale 降级策略；
/// 按日期排序后再截取，避免服务端顺序差异导致展示错乱。
final stockRecentKlinesProvider = FutureProvider.autoDispose
    .family<List<RecentKline>, String>((ref, thscode) async {
      final now = DateTime.now();
      final result = await ref
          .watch(quoteRepositoryProvider)
          .loadHistory(
            thscode,
            start: now.subtract(const Duration(days: _recentKlineWindowDays)),
            end: now,
            ttl: AppConfig.klineTtl,
          );
      final bars = [...result.quotes]
        ..sort((a, b) => (a.timestamp ?? 0).compareTo(b.timestamp ?? 0));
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
