import 'dart:async';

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
/// 场内基金快照：场外基金 `3004` 折叠为 `null`（详情页走净值兜底）。
final fundSnapshotProvider = AsyncNotifierProvider.autoDispose
    .family<FundSnapshotController, Quote?, String>(FundSnapshotController.new);

class FundSnapshotController
    extends AutoDisposeFamilyAsyncNotifier<Quote?, String> {
  @override
  Future<Quote?> build(String thscode) async {
    try {
      return await ref.watch(hithinkClientProvider).fetchFundSnapshot(thscode);
    } on AppException catch (error) {
      final cause = error.error;
      if (cause is BusinessError && cause.code == 3004) {
        return null;
      }
      rethrow;
    }
  }

  /// 自动刷新行情头：仅场内基金（有实时快照）会发请求；场外基金当前值为 null
  /// 时直接跳过。失败保留旧行情，下一轮再试。
  Future<void> refreshQuotes() async {
    if (state.valueOrNull == null) {
      return;
    }
    try {
      final next = await ref.read(hithinkClientProvider).fetchFundSnapshot(arg);
      state = AsyncData(next);
    } catch (_) {
      // 自动刷新失败保留旧数据，页面不弹错误。
    }
  }
}

/// 基金深度数据在 Tab 之间共享：5 分钟内保留缓存，切 Tab 不重复请求。
const Duration _fundDeepTtl = Duration(minutes: 5);

Future<T> _keepAlive<T>(Ref ref, Future<T> Function() load) {
  final link = ref.keepAlive();
  final timer = Timer(_fundDeepTtl, link.close);
  ref.onDispose(timer.cancel);
  return load();
}

/// 区间收益（8 档 + 同类均值/排名）。
final fundReturnsProvider = FutureProvider.autoDispose
    .family<FundReturns, String>(
      (ref, thscode) => _keepAlive(
        ref,
        () => ref.watch(hithinkClientProvider).fetchFundReturns(thscode),
      ),
    );

/// 最大回撤（8 档）。
final fundDrawdownsProvider = FutureProvider.autoDispose
    .family<FundDrawdowns, String>(
      (ref, thscode) => _keepAlive(
        ref,
        () => ref.watch(hithinkClientProvider).fetchFundDrawdowns(thscode),
      ),
    );

/// 资产配置（股/债/现金/其他）。
final fundAssetAllocationProvider = FutureProvider.autoDispose
    .family<FundAssetAllocation, String>(
      (ref, thscode) => _keepAlive(
        ref,
        () =>
            ref.watch(hithinkClientProvider).fetchFundAssetAllocation(thscode),
      ),
    );

/// 行业配置（最新报告期 Top10）。
final fundIndustryAllocationProvider = FutureProvider.autoDispose
    .family<FundIndustryAllocation, String>(
      (ref, thscode) => _keepAlive(
        ref,
        () => ref
            .watch(hithinkClientProvider)
            .fetchFundIndustryAllocation(thscode),
      ),
    );

/// 诊断（1/3/5 年五维评分）。
final fundDiagnosticsProvider = FutureProvider.autoDispose
    .family<FundDiagnostics, String>(
      (ref, thscode) => _keepAlive(
        ref,
        () => ref.watch(hithinkClientProvider).fetchFundDiagnostics(thscode),
      ),
    );
