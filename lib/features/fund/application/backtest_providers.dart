import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/special_market.dart';

/// 回测请求（条件已 JSON 编码，便于作为 family key 比较）。
typedef BacktestQuery = ({
  String thscode,
  String buyConditions,
  String sellConditions,
  String frequency,
  int maxBuyTimes,
  int perBuyAmount,
});

final backtestIndicatorsProvider = FutureProvider.autoDispose
    .family<List<FundBacktestIndicator>, void>((ref, _) {
      return ref.watch(hithinkClientProvider).fetchFundBacktestIndicators();
    });

final backtestResultProvider = FutureProvider.autoDispose
    .family<FundBacktestResult, BacktestQuery>((ref, query) {
      return ref
          .watch(hithinkClientProvider)
          .fetchFundBacktest(
            thscode: query.thscode,
            buyConditions: jsonDecodeMap(query.buyConditions) ?? const {},
            sellConditions: jsonDecodeMap(query.sellConditions) ?? const {},
            frequency: query.frequency,
            maxBuyTimes: query.maxBuyTimes,
            perBuyAmount: query.perBuyAmount,
          );
    });

Map<String, Object?>? jsonDecodeMap(String text) {
  try {
    final decoded = jsonDecode(text);
    if (decoded is Map) return Map<String, Object?>.from(decoded);
  } catch (_) {
    // 表单层面已校验，这里不抛。
  }
  return null;
}
