import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/fund.dart';
import '../../../core/models/instrument.dart';
import '../../../core/models/quote.dart';
import '../data/fund_universe_repository.dart';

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

/// 场内基金代码表（6 小时内存缓存）。
final fundUniverseRepositoryProvider = Provider<FundUniverseRepository>(
  (ref) => FundUniverseRepository(client: ref.watch(hithinkClientProvider)),
);

/// 基金排行条目：代码表 + 快照。
class FundRankEntry {
  const FundRankEntry({required this.fund, required this.quote});

  final Instrument fund;
  final Quote quote;

  /// 涨跌幅（%），缺失按 0 处理。
  double get change => quote.priceChangeRatioPct ?? 0;

  String get name => fund.name;
}

/// 全部场内基金按涨跌幅降序。
///
/// 成本：代码表 8 次分页 + 快照 ⌈N/100⌉ 次批量（约 22 次）；仅排行页打开时触发，
/// 结果由 FutureProvider.autoDispose 在页面销毁后释放。
final fundRankingProvider = FutureProvider.autoDispose<List<FundRankEntry>>((
  ref,
) async {
  final funds = await ref.watch(fundUniverseRepositoryProvider).tradedFunds();
  if (funds.isEmpty) {
    return const <FundRankEntry>[];
  }
  final quotes = await ref.watch(hithinkClientProvider).fetchFundSnapshots([
    for (final fund in funds) fund.thscode,
  ]);
  final byCode = {for (final fund in funds) fund.thscode: fund};
  final entries = <FundRankEntry>[
    for (final quote in quotes)
      if (byCode.containsKey(quote.thscode))
        FundRankEntry(fund: byCode[quote.thscode]!, quote: quote),
  ];
  entries.sort((a, b) => b.change.compareTo(a.change));
  return entries;
});
