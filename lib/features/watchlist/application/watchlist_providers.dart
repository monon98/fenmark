import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/watchlist_repository.dart';
import '../../../core/di/providers.dart';

/// 自选仓库（数据库 + 行情 + 标的名解析）。
final watchlistRepositoryProvider = Provider<WatchlistRepository>((ref) {
  return WatchlistRepository(
    database: ref.watch(appDatabaseProvider),
    client: ref.watch(hithinkClientProvider),
    instruments: ref.watch(instrumentRepositoryProvider),
  );
});

/// 自选列表控制器。
///
/// 写操作采用「乐观更新 → 落库 → 失败回滚并 rethrow」：
/// 详情页的加入 / 移出按钮可以立即给出反馈，失败时由 UI 统一提示。
class WatchlistController extends AsyncNotifier<List<WatchlistEntry>> {
  @override
  Future<List<WatchlistEntry>> build() {
    return ref.watch(watchlistRepositoryProvider).loadEntries();
  }

  /// 重新加载（下拉刷新 / 错误重试）。
  Future<void> refresh() async {
    state = const AsyncValue<List<WatchlistEntry>>.loading();
    state = await AsyncValue.guard(
      () => ref.read(watchlistRepositoryProvider).loadEntries(),
    );
  }

  /// 加入自选。
  Future<void> add(String thscode, {String? name}) async {
    final previous = state.valueOrNull ?? const <WatchlistEntry>[];
    if (previous.any((entry) => entry.thscode == thscode)) {
      return;
    }
    final displayName = name?.trim() ?? '';
    state = AsyncValue<List<WatchlistEntry>>.data(<WatchlistEntry>[
      ...previous,
      WatchlistEntry(
        thscode: thscode,
        name: displayName,
        sortOrder: previous.length,
      ),
    ]);

    final repository = ref.read(watchlistRepositoryProvider);
    try {
      await repository.add(
        thscode,
        name: displayName.isEmpty ? null : displayName,
      );
    } catch (_) {
      state = AsyncValue<List<WatchlistEntry>>.data(previous);
      rethrow;
    }

    // 落库成功后补全行情与名称；补全失败保留乐观结果，不回滚。
    try {
      state = AsyncValue<List<WatchlistEntry>>.data(
        await repository.loadEntries(),
      );
    } catch (_) {
      // 忽略：已有乐观数据可展示。
    }
  }

  /// 移出自选。
  Future<void> remove(String thscode) async {
    final previous = state.valueOrNull ?? const <WatchlistEntry>[];
    final next = previous
        .where((entry) => entry.thscode != thscode)
        .toList(growable: false);
    state = AsyncValue<List<WatchlistEntry>>.data(next);

    try {
      await ref.read(watchlistRepositoryProvider).remove(thscode);
    } catch (_) {
      state = AsyncValue<List<WatchlistEntry>>.data(previous);
      rethrow;
    }
  }

  /// 是否已在自选中（优先读内存状态，未加载完成时等首次加载）。
  Future<bool> contains(String thscode) async {
    final cached = state.valueOrNull;
    final list = cached ?? await future;
    return list.any((entry) => entry.thscode == thscode);
  }
}

final watchlistControllerProvider =
    AsyncNotifierProvider<WatchlistController, List<WatchlistEntry>>(
      WatchlistController.new,
    );

/// 单标的「是否已自选」派生状态，供详情页星标按钮使用。
final watchlistContainsProvider = FutureProvider.autoDispose
    .family<bool, String>((ref, thscode) async {
      // 同时 watch AsyncValue：AsyncNotifier 的 `future` 只在首次 resolve 时通知，
      // 落库后的 data → data 变更需要靠 AsyncValue 本身驱动重建，否则星标会停在旧状态。
      final asyncList = ref.watch(watchlistControllerProvider);
      final List<WatchlistEntry> list =
          asyncList.valueOrNull ??
          await ref.watch(watchlistControllerProvider.future);
      return list.any((entry) => entry.thscode == thscode);
    });
