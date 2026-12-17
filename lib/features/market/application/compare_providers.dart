import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/kline.dart';
import '../../../l10n/l10n.dart';

/// 批量对比的标的类别。
enum CompareMarket {
  stock,
  marketIndex,
  fund;

  /// 展示标签（随语言切换）。
  String get label => switch (this) {
    CompareMarket.stock => L10n.current.marketCompareCategoryStock,
    CompareMarket.marketIndex => L10n.current.marketCompareCategoryIndex,
    CompareMarket.fund => L10n.current.marketCompareCategoryFund,
  };

  /// 该类标的批量接口支持的最大回推年数（A 股 10 年，指数/场内基金 5 年）。
  int get maxYears => this == CompareMarket.stock ? 10 : 5;

  /// 是否支持周/月线（批量接口里只有 A 股支持，指数/基金固定日线）。
  bool get supportsWeekMonth => this == CompareMarket.stock;
}

/// 对比页选中的标的（代码 + 展示名）。
class ComparePick {
  const ComparePick({required this.code, required this.name});

  final String code;
  final String name;
}

/// 批量对比查询：类别 + 代码集合 + 起止时间 + 周期（不同组合独立缓存）。
class CompareQuery {
  const CompareQuery({
    required this.market,
    required this.codes,
    required this.start,
    required this.end,
    this.interval = KlineInterval.day,
  });

  final CompareMarket market;
  final List<String> codes;
  final DateTime start;
  final DateTime end;
  final KlineInterval interval;

  String get _key =>
      '${market.name}|${codes.join(',')}|'
      '${start.millisecondsSinceEpoch}|${end.millisecondsSinceEpoch}|'
      '${interval.wire}';

  @override
  bool operator ==(Object other) => other is CompareQuery && other._key == _key;

  @override
  int get hashCode => _key.hashCode;
}

/// 批量行情：A 股前复权、指数不复权、场内基金前复权。
///
/// 统一走批量接口（每类单批 ≤10 只），对比页一次拉齐所有标的，
/// 避免逐只请求带来的限流与等待。只有 A 股批量接口支持周/月线
/// （指数/基金固定 `1d`），因此 [CompareQuery.interval] 只对 A 股生效。
final compareSeriesProvider = FutureProvider.autoDispose
    .family<Map<String, List<Kline>>, CompareQuery>((ref, query) {
      final client = ref.watch(hithinkClientProvider);
      return switch (query.market) {
        CompareMarket.stock => client.fetchHistoryBatch(
          query.codes,
          start: query.start,
          end: query.end,
          interval: query.interval,
          adjust: AdjustType.forward,
        ),
        CompareMarket.marketIndex => client.fetchIndexHistoryBatch(
          query.codes,
          start: query.start,
          end: query.end,
        ),
        CompareMarket.fund => client.fetchFundPriceBatch(
          query.codes,
          start: query.start,
          end: query.end,
        ),
      };
    });
