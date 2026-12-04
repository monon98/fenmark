import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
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
final fundSnapshotProvider = FutureProvider.autoDispose.family<Quote?, String>(
  (ref, thscode) => ref.watch(hithinkClientProvider).fetchFundSnapshot(thscode),
);
