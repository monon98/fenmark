import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/error/app_error.dart';
import '../../../core/models/fund.dart';
import '../../../core/models/quote.dart';

/// 基金档案；不存在时返回 null（页面显示占位）。
final fundProfileProvider = FutureProvider.autoDispose
    .family<FundProfile?, String>(
      (ref, thscode) =>
          ref.watch(hithinkClientProvider).fetchFundProfile(thscode),
    );

/// 基金持仓（前十大 + 仓位/集中度）。
final fundHoldingsProvider = FutureProvider.autoDispose
    .family<FundHoldings, String>(
      (ref, thscode) =>
          ref.watch(hithinkClientProvider).fetchFundHoldings(thscode),
    );

/// 基金行情快照（基金走 `/api/fund/market/snapshot`，与 A 股快照同结构）。
///
/// 场外基金（`fund-otc`）没有行情：接口返回业务码 3004
/// （"This fund does not support market data"）。这里把它当成「无行情」
/// 返回 `null`，页面回退展示基金档案里的单位净值，而不是整页报错。
final fundSnapshotProvider = FutureProvider.autoDispose.family<Quote?, String>((
  ref,
  thscode,
) async {
  try {
    return await ref.watch(hithinkClientProvider).fetchFundSnapshot(thscode);
  } on AppException catch (error) {
    final cause = error.error;
    if (cause is BusinessError && cause.code == 3004) {
      return null;
    }
    rethrow;
  }
});
