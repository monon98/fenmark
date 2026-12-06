import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/instrument.dart';
import '../data/recent_search_store.dart';

/// 搜索关键词（空串表示未搜索）。
final searchQueryProvider = StateProvider<String>((ref) => '');

/// 搜索结果：空关键词直接返回空列表，不发起请求。
///
/// 去抖由页面层负责（`docs/routing-and-state-management.md` §4「输入 300ms 去抖」）。
final searchResultsProvider = FutureProvider.autoDispose
    .family<List<Instrument>, String>((ref, keyword) async {
      final query = keyword.trim();
      if (query.isEmpty) {
        return const <Instrument>[];
      }
      final results = await ref
          .watch(instrumentRepositoryProvider)
          .search(query, limit: 20);
      // 场外基金常以「XX软件A/C」等份额名重复出现，把 A 股/指数/场内基金
      // 排到前面，减少「看不出是什么」的干扰（稳定排序，同档保持服务端顺序）。
      final order = <int>[for (var i = 0; i < results.length; i++) i];
      order.sort((a, b) {
        final byRank = _assetRank(results[a]).compareTo(_assetRank(results[b]));
        return byRank != 0 ? byRank : a.compareTo(b);
      });
      return [for (final index in order) results[index]];
    });

int _assetRank(Instrument item) => switch (item.sourceAssetType) {
  'a-share' => 0,
  'a-share-index' => 1,
  'fund-etf' => 2,
  'fund-lof' => 3,
  'fund-reits' => 4,
  'fund-otc' => 6,
  _ => 5,
};

/// 最近搜索存储（`app_settings` 表）。
final recentSearchStoreProvider = Provider<RecentSearchStore>(
  (ref) => RecentSearchStore(database: ref.watch(appDatabaseProvider)),
);

/// 「最近搜索」区块展示条数（存储上限见 [RecentSearchStore.maxStored]）。
const int kRecentSearchDisplayLimit = 8;

/// 最近搜索控制器：搜索页读列表、点结果 / 点历史时写入。
class RecentSearchesController extends AsyncNotifier<List<String>> {
  @override
  Future<List<String>> build() {
    return ref.watch(recentSearchStoreProvider).load();
  }

  /// 记录一次搜索并刷新内存状态（本地历史写入失败不影响搜索本身）。
  Future<void> record(String keyword) async {
    try {
      final next = await ref.read(recentSearchStoreProvider).add(keyword);
      state = AsyncValue<List<String>>.data(next);
    } catch (_) {
      // 历史记录属于尽力而为，失败时静默忽略。
    }
  }

  /// 清空历史。
  Future<void> clear() async {
    try {
      final next = await ref.read(recentSearchStoreProvider).clear();
      state = AsyncValue<List<String>>.data(next);
    } catch (_) {
      // 同上：失败时静默忽略，保留当前内存列表。
    }
  }
}

final recentSearchesProvider =
    AsyncNotifierProvider<RecentSearchesController, List<String>>(
      RecentSearchesController.new,
    );
