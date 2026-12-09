import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/watchlist_repository.dart';
import '../../../core/models/instrument.dart';
import '../../../core/di/providers.dart';

/// 自选仓库（数据库 + 行情 + 标的名解析）。
final watchlistRepositoryProvider = Provider<WatchlistRepository>((ref) {
  return WatchlistRepository(
    database: ref.watch(appDatabaseProvider),
    client: ref.watch(hithinkClientProvider),
    instruments: ref.watch(instrumentRepositoryProvider),
  );
});

/// 当前自选列表的代码（A 股/指数/基金混合，保持列表顺序）。
///
/// 需要「默认带出自选」的批量查询页用它；测试里可整体覆盖。
final watchlistCodesProvider = FutureProvider.autoDispose<List<String>>(
  (ref) => ref.watch(watchlistRepositoryProvider).listCodes(),
);

/// 自选里的基金代码（场内 ETF/LOF、场外 `.OF`），保持自选顺序。
///
/// 资讯模块「基金」频道用它汇总自选基金的资讯。
final watchlistFundCodesProvider = FutureProvider.autoDispose<List<String>>((
  ref,
) async {
  final entries = await ref.watch(watchlistRepositoryProvider).loadEntries();
  return [
    for (final entry in entries)
      if (entry.category == AssetType.fund || entry.thscode.endsWith('.OF'))
        entry.thscode,
  ];
});

/// 自选分组状态：所有列表 + 当前激活列表 id。
typedef WatchlistListsState = ({List<WatchlistSummary> lists, int? activeId});

/// 自选分组控制器（新建 / 重命名 / 删除 / 切换）。
///
/// 每次变更都 `invalidateSelf`，[WatchlistController] 通过 watch 它自动重载条目。
class WatchlistListsController extends AsyncNotifier<WatchlistListsState> {
  @override
  Future<WatchlistListsState> build() async {
    final repository = ref.watch(watchlistRepositoryProvider);
    await repository.seedDefaultsIfNeeded();
    return repository.listWatchlists();
  }

  Future<void> activate(int id) async {
    await ref.read(watchlistRepositoryProvider).activateList(id);
    ref.invalidateSelf();
  }

  Future<int> create(
    String name, {
    AssetType category = AssetType.stock,
  }) async {
    final id = await ref
        .read(watchlistRepositoryProvider)
        .createList(name, category: category);
    ref.invalidateSelf();
    return id;
  }

  /// 拖动排序：按新顺序落库后刷新列表。
  Future<void> reorderLists(List<int> orderedIds) async {
    await ref.read(watchlistRepositoryProvider).reorderLists(orderedIds);
    ref.invalidateSelf();
  }

  Future<void> rename(int id, String name) async {
    await ref.read(watchlistRepositoryProvider).renameList(id, name);
    ref.invalidateSelf();
  }

  Future<void> delete(int id) async {
    await ref.read(watchlistRepositoryProvider).deleteList(id);
    ref.invalidateSelf();
  }
}

final watchlistListsProvider =
    AsyncNotifierProvider<WatchlistListsController, WatchlistListsState>(
      WatchlistListsController.new,
    );

/// 自选列表控制器。
///
/// 写操作采用「乐观更新 → 落库 → 失败回滚并 rethrow」：
/// 详情页的加入 / 移出按钮可以立即给出反馈，失败时由 UI 统一提示。
class WatchlistController extends AsyncNotifier<List<WatchlistEntry>> {
  @override
  Future<List<WatchlistEntry>> build() async {
    // watch 分组状态：切换/删除列表时自动重载当前列表条目。
    await ref.watch(watchlistListsProvider.future);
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
  Future<void> add(
    String thscode, {
    String? name,
    AssetType category = AssetType.stock,
    int? listId,
  }) async {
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
        category: category,
      ),
    ]);

    final repository = ref.read(watchlistRepositoryProvider);
    try {
      await repository.add(
        thscode,
        name: displayName.isEmpty ? null : displayName,
        category: category,
        listId: listId,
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

  /// 拖拽排序。
  ///
  /// 先按新顺序重排内存列表再落库（乐观更新），让拖拽松手即生效；
  /// 落库失败则恢复旧列表并 rethrow，由页面统一提示。
  Future<void> reorder(List<String> orderedCodes) async {
    final previous = state.valueOrNull ?? const <WatchlistEntry>[];
    if (previous.isEmpty) {
      return;
    }

    // 以 orderedCodes 为准建立新顺序；同一代码重复出现时只保留首次。
    final byCode = <String, WatchlistEntry>{
      for (final entry in previous) entry.thscode: entry,
    };
    final ordered = <WatchlistEntry>[];
    final seen = <String>{};
    for (final code in orderedCodes) {
      final entry = byCode[code];
      if (entry != null && seen.add(code)) {
        ordered.add(entry);
      }
    }
    // 兜底：拖拽期间并发新增的条目不会出现在 orderedCodes 里，
    // 按原有相对顺序追加到末尾，避免乐观列表把它们丢掉。
    for (final entry in previous) {
      if (seen.add(entry.thscode)) {
        ordered.add(entry);
      }
    }

    final reordered = <WatchlistEntry>[
      for (var i = 0; i < ordered.length; i++)
        WatchlistEntry(
          thscode: ordered[i].thscode,
          name: ordered[i].name,
          quote: ordered[i].quote,
          sortOrder: i,
          pinned: ordered[i].pinned,
        ),
    ];
    state = AsyncValue<List<WatchlistEntry>>.data(reordered);

    try {
      // 传完整顺序（含兜底条目），保证 sort_order 连续、不与旧值冲突。
      await ref.read(watchlistRepositoryProvider).reorder(<String>[
        for (final entry in reordered) entry.thscode,
      ]);
    } catch (_) {
      state = AsyncValue<List<WatchlistEntry>>.data(previous);
      rethrow;
    }
  }

  /// 置顶 / 取消置顶（乐观更新；失败回滚并 rethrow）。
  Future<void> togglePinned(String thscode) async {
    final previous = state.valueOrNull ?? const <WatchlistEntry>[];
    WatchlistEntry? target;
    for (final entry in previous) {
      if (entry.thscode == thscode) {
        target = entry;
        break;
      }
    }
    if (target == null) {
      return;
    }
    final pinned = !target.pinned;
    final next =
        <WatchlistEntry>[
          for (final entry in previous)
            entry.thscode == thscode ? entry.copyWith(pinned: pinned) : entry,
        ]..sort((a, b) {
          if (a.pinned != b.pinned) {
            return a.pinned ? -1 : 1;
          }
          return a.sortOrder.compareTo(b.sortOrder);
        });
    state = AsyncValue<List<WatchlistEntry>>.data(next);

    try {
      await ref.read(watchlistRepositoryProvider).setPinned(thscode, pinned);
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

/// 所有分组内的自选条目（不含行情），供跨分组的选择器使用。
final watchlistAllEntriesProvider =
    FutureProvider.autoDispose<List<WatchlistEntry>>(
      (ref) => ref.watch(watchlistRepositoryProvider).loadAllEntries(),
    );
