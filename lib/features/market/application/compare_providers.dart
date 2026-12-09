import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/kline.dart';

/// 批量对比的标的类别。
enum CompareMarket {
  stock('A 股'),
  marketIndex('指数'),
  fund('基金');

  const CompareMarket(this.label);

  final String label;
}

/// 对比页选中的标的（代码 + 展示名）。
class ComparePick {
  const ComparePick({required this.code, required this.name});

  final String code;
  final String name;
}

/// 批量对比查询：类别 + 代码集合 + 窗口天数（不同组合独立缓存）。
class CompareQuery {
  const CompareQuery({
    required this.market,
    required this.codes,
    required this.days,
  });

  final CompareMarket market;
  final List<String> codes;
  final int days;

  String get _key => '${market.name}|${codes.join(',')}|$days';

  @override
  bool operator ==(Object other) => other is CompareQuery && other._key == _key;

  @override
  int get hashCode => _key.hashCode;
}

/// 批量日线：A 股前复权、指数不复权、场内基金前复权，窗口按天数回推。
///
/// 统一走批量接口（每类单批 ≤10 只），对比页一次拉齐所有标的，
/// 避免逐只请求带来的限流与等待。
final compareSeriesProvider = FutureProvider.autoDispose
    .family<Map<String, List<Kline>>, CompareQuery>((ref, query) {
      final client = ref.watch(hithinkClientProvider);
      final end = DateTime.now();
      final start = end.subtract(Duration(days: query.days));
      return switch (query.market) {
        CompareMarket.stock => client.fetchHistoryBatch(
          query.codes,
          start: start,
          end: end,
          adjust: AdjustType.forward,
        ),
        CompareMarket.marketIndex => client.fetchIndexHistoryBatch(
          query.codes,
          start: start,
          end: end,
        ),
        CompareMarket.fund => client.fetchFundPriceBatch(
          query.codes,
          start: start,
          end: end,
        ),
      };
    });
