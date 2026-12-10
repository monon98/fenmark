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
            buyConditions: decodeBacktestConditions(query.buyConditions),
            sellConditions: decodeBacktestConditions(query.sellConditions),
            frequency: query.frequency,
            maxBuyTimes: query.maxBuyTimes,
            perBuyAmount: query.perBuyAmount,
          );
    });

/// 条件既可以是单个对象，也可以是对象数组；解码后原样交给上游。
Object decodeBacktestConditions(String text) {
  try {
    final decoded = jsonDecode(text);
    if (decoded is Map || decoded is List) return decoded as Object;
  } catch (_) {
    // 表单层面已校验，这里不抛。
  }
  return const <String, Object?>{};
}
