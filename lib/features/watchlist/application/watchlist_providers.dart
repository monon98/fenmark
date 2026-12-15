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

  /// 删除 / 撤销后同步分组计数：只就地改计数，不整表 invalidate，
  /// 避免 [WatchlistController] 依赖重建时重新拉取整个列表造成闪烁。
  void adjustCount({int? listId, required int delta}) {
    final current = state.valueOrNull;
    if (current == null || listId == null) {
      return;
    }
    final lists = <WatchlistSummary>[
      for (final list in current.lists)
        if (list.id == listId)
          WatchlistSummary(
            id: list.id,
            name: list.name,
            count: list.count + delta < 0 ? 0 : list.count + delta,
            category: list.category,
          )
        else
          list,
    ];
    state = AsyncValue.data((lists: lists, activeId: current.activeId));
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
  ///
  /// 保留前一次的列表数据：刷新期间继续展示旧列表，刷新失败时由页面展示
  /// 「刷新失败，显示上次数据」提示，而不是整页切换成加载态 / 错误页。
  Future<void> refresh() async {
    final previous = state;
    state = const AsyncLoading<List<WatchlistEntry>>().copyWithPrevious(
      previous,
    );
    try {
      state = AsyncValue.data(
        await ref.read(watchlistRepositoryProvider).loadEntries(),
      );
    } catch (error, stackTrace) {
      state = AsyncError<List<WatchlistEntry>>(
        error,
        stackTrace,
      ).copyWithPrevious(previous);
    }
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
    final existed = previous.any((entry) => entry.thscode == thscode);
    final activeListId = ref.read(watchlistListsProvider).valueOrNull?.activeId;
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
    if (existed) {
      ref
          .read(watchlistListsProvider.notifier)
          .adjustCount(listId: activeListId, delta: -1);
    }
  }

  /// 撤销删除：按原位置 / 置顶状态 / 类别放回列表与数据库。
  ///
  /// 分组按 [listId]（删除时的激活分组）恢复；若用户已切换分组则只恢复
  /// 数据，不把条目插进当前分组的内存列表。
  Future<void> restore(WatchlistEntry entry, {int? listId}) async {
    final previous = state.valueOrNull ?? const <WatchlistEntry>[];
    if (previous.any((item) => item.thscode == entry.thscode)) {
      return;
    }
    final activeListId = ref.read(watchlistListsProvider).valueOrNull?.activeId;
    final targetListId = listId ?? activeListId;
    final optimistic =
        targetListId == null ||
        activeListId == null ||
        targetListId == activeListId;
    if (optimistic) {
      state = AsyncValue<List<WatchlistEntry>>.data(
        <WatchlistEntry>[...previous, entry]..sort((a, b) {
          if (a.pinned != b.pinned) {
            return a.pinned ? -1 : 1;
          }
          return a.sortOrder.compareTo(b.sortOrder);
        }),
      );
    }

    final repository = ref.read(watchlistRepositoryProvider);
    try {
      final actualListId = await repository.restoreEntry(
        entry,
        listId: targetListId,
      );
      if (optimistic && actualListId == activeListId) {
        final ordered = state.valueOrNull ?? const <WatchlistEntry>[];
        await repository.reorder(<String>[
          for (final item in ordered) item.thscode,
        ]);
      }
      ref
          .read(watchlistListsProvider.notifier)
          .adjustCount(listId: actualListId, delta: 1);
    } catch (_) {
      if (optimistic) {
        state = AsyncValue<List<WatchlistEntry>>.data(previous);
      }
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

    // 置顶项始终排在未置顶项之前；拖拽只改各组内相对顺序（Dart 的 sort
    // 不保证稳定，这里按原顺序收集后再拼）。
    final pinned = ordered.where((entry) => entry.pinned);
    final unpinned = ordered.where((entry) => !entry.pinned);
    final staged = <WatchlistEntry>[...pinned, ...unpinned];
    final reordered = <WatchlistEntry>[
      for (var i = 0; i < staged.length; i++)
        // 只改 sortOrder，保留 category / quote / navSnapshot 等字段。
        staged[i].copyWith(sortOrder: i),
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
      // 星标语义：任意分组包含即已加；分组状态变化（加入后 invalidate）会驱动重建。
      await ref.watch(watchlistListsProvider.future);
      return ref.watch(watchlistRepositoryProvider).contains(thscode);
    });

/// 所有分组内的自选条目（不含行情），供跨分组的选择器使用。
final watchlistAllEntriesProvider =
    FutureProvider.autoDispose<List<WatchlistEntry>>((ref) async {
      await ref.watch(watchlistListsProvider.future);
      return ref.watch(watchlistRepositoryProvider).loadAllEntries();
    });

int _compareWatchlistEntries(WatchlistEntry a, WatchlistEntry b) {
  if (a.pinned != b.pinned) {
    return a.pinned ? -1 : 1;
  }
  return a.sortOrder.compareTo(b.sortOrder);
}

/// 自选页全部分组控制器：
/// - 分组顺序沿用 [watchlistListsProvider]（重命名 / 新建 / 删除 / 排序都会重建）；
/// - 组内条目支持排序、置顶、删除与撤销，写操作均为「乐观更新 → 落库 → 失败回滚」。
class WatchlistGroupsController extends AsyncNotifier<List<WatchlistGroup>> {
  @override
  Future<List<WatchlistGroup>> build() async {
    await ref.watch(watchlistListsProvider.future);
    return ref.watch(watchlistRepositoryProvider).loadGroups();
  }

  /// 下拉刷新：保留上次数据，失败时页面显示「刷新失败，显示上次数据」。
  Future<void> refresh() async {
    final previous = state;
    state = const AsyncLoading<List<WatchlistGroup>>().copyWithPrevious(
      previous,
    );
    try {
      state = AsyncValue.data(
        await ref.read(watchlistRepositoryProvider).loadGroups(),
      );
    } catch (error, stackTrace) {
      state = AsyncError<List<WatchlistGroup>>(
        error,
        stackTrace,
      ).copyWithPrevious(previous);
    }
  }

  /// 自动刷新：只重取行情 / 净值并就地更新，不重查分组与名称、不触发 loading。
  ///
  /// 只刷新有行情接口的类型（A 股 / 指数 / 场内基金 / 场外基金净值），
  /// 期货 / 期权 / 外汇 / 债券等跳过；失败时保留旧行情，不打断列表。
  Future<void> refreshQuotes() async {
    final previous = state.valueOrNull;
    if (previous == null || previous.isEmpty) {
      return;
    }
    try {
      final updated = await ref
          .read(watchlistRepositoryProvider)
          .refreshGroupQuotes(previous);
      state = AsyncValue<List<WatchlistGroup>>.data(updated);
    } catch (_) {
      // 自动刷新失败静默保留上一份行情。
    }
  }

  void _set(List<WatchlistGroup> groups) {
    state = AsyncValue<List<WatchlistGroup>>.data(groups);
  }

  List<WatchlistGroup> _replaceGroup(
    List<WatchlistGroup> groups,
    int listId,
    WatchlistGroup next,
  ) => <WatchlistGroup>[
    for (final group in groups) group.id == listId ? next : group,
  ];

  /// 从指定分组移出单条（同代码在其他分组不受影响）。
  Future<void> removeFromGroup(int listId, String thscode) async {
    final groups = state.valueOrNull;
    if (groups == null) {
      return;
    }
    final index = groups.indexWhere((group) => group.id == listId);
    if (index < 0) {
      return;
    }
    final group = groups[index];
    if (!group.entries.any((entry) => entry.thscode == thscode)) {
      return;
    }
    final previous = groups;
    _set(
      _replaceGroup(
        groups,
        listId,
        group.copyWith(
          entries: <WatchlistEntry>[
            for (final entry in group.entries)
              if (entry.thscode != thscode) entry,
          ],
        ),
      ),
    );
    try {
      await ref
          .read(watchlistRepositoryProvider)
          .removeFromList(listId, thscode);
    } catch (_) {
      _set(previous);
      rethrow;
    }
    ref
        .read(watchlistListsProvider.notifier)
        .adjustCount(listId: listId, delta: -1);
  }

  /// 撤销删除：把条目按原置顶 / 位置放回指定分组并落库归一化顺序。
  Future<void> restoreToGroup(WatchlistEntry entry, int listId) async {
    final groups = state.valueOrNull;
    if (groups == null) {
      return;
    }
    final index = groups.indexWhere((group) => group.id == listId);
    if (index < 0) {
      return;
    }
    final group = groups[index];
    if (group.entries.any((item) => item.thscode == entry.thscode)) {
      return;
    }
    final previous = groups;
    final merged = <WatchlistEntry>[...group.entries, entry]
      ..sort(_compareWatchlistEntries);
    final normalized = <WatchlistEntry>[
      for (var i = 0; i < merged.length; i++) merged[i].copyWith(sortOrder: i),
    ];
    _set(_replaceGroup(groups, listId, group.copyWith(entries: normalized)));
    final repository = ref.read(watchlistRepositoryProvider);
    try {
      final actualListId = await repository.restoreEntry(entry, listId: listId);
      await repository.reorderInList(actualListId, <String>[
        for (final item in normalized) item.thscode,
      ]);
      ref
          .read(watchlistListsProvider.notifier)
          .adjustCount(listId: actualListId, delta: 1);
    } catch (_) {
      _set(previous);
      rethrow;
    }
  }

  /// 组内拖拽排序：只改该组顺序，置顶项仍在最前。
  Future<void> reorderInGroup(int listId, List<String> orderedCodes) async {
    final groups = state.valueOrNull;
    if (groups == null) {
      return;
    }
    final index = groups.indexWhere((group) => group.id == listId);
    if (index < 0) {
      return;
    }
    final group = groups[index];
    if (group.entries.isEmpty) {
      return;
    }
    final byCode = <String, WatchlistEntry>{
      for (final entry in group.entries) entry.thscode: entry,
    };
    final ordered = <WatchlistEntry>[];
    final seen = <String>{};
    for (final code in orderedCodes) {
      final entry = byCode[code];
      if (entry != null && seen.add(code)) {
        ordered.add(entry);
      }
    }
    for (final entry in group.entries) {
      if (seen.add(entry.thscode)) {
        ordered.add(entry);
      }
    }
    final pinned = ordered.where((entry) => entry.pinned);
    final unpinned = ordered.where((entry) => !entry.pinned);
    final staged = <WatchlistEntry>[...pinned, ...unpinned];
    final reordered = <WatchlistEntry>[
      for (var i = 0; i < staged.length; i++) staged[i].copyWith(sortOrder: i),
    ];
    final previous = groups;
    _set(_replaceGroup(groups, listId, group.copyWith(entries: reordered)));
    try {
      await ref.read(watchlistRepositoryProvider).reorderInList(
        listId,
        <String>[for (final entry in reordered) entry.thscode],
      );
    } catch (_) {
      _set(previous);
      rethrow;
    }
  }

  /// 组内置顶 / 取消置顶（乐观更新，失败回滚）。
  Future<void> togglePinnedInGroup(int listId, String thscode) async {
    final groups = state.valueOrNull;
    if (groups == null) {
      return;
    }
    final index = groups.indexWhere((group) => group.id == listId);
    if (index < 0) {
      return;
    }
    final group = groups[index];
    WatchlistEntry? target;
    for (final entry in group.entries) {
      if (entry.thscode == thscode) {
        target = entry;
        break;
      }
    }
    if (target == null) {
      return;
    }
    final pinned = !target.pinned;
    final next = <WatchlistEntry>[
      for (final entry in group.entries)
        entry.thscode == thscode ? entry.copyWith(pinned: pinned) : entry,
    ]..sort(_compareWatchlistEntries);
    final previous = groups;
    _set(_replaceGroup(groups, listId, group.copyWith(entries: next)));
    try {
      await ref
          .read(watchlistRepositoryProvider)
          .setPinnedInList(listId, thscode, pinned);
    } catch (_) {
      _set(previous);
      rethrow;
    }
  }

  /// 分组排序：交给列表控制器落库并刷新，失败时恢复原顺序。
  Future<void> reorderGroups(List<int> orderedIds) async {
    final groups = state.valueOrNull;
    if (groups == null) {
      return;
    }
    final previous = groups;
    final byId = <int, WatchlistGroup>{
      for (final group in groups) group.id: group,
    };
    final ordered = <WatchlistGroup>[];
    for (final id in orderedIds) {
      final group = byId.remove(id);
      if (group != null) {
        ordered.add(group);
      }
    }
    for (final group in groups) {
      if (byId.containsKey(group.id)) {
        ordered.add(group);
      }
    }
    _set(ordered);
    try {
      await ref.read(watchlistListsProvider.notifier).reorderLists(orderedIds);
    } catch (_) {
      _set(previous);
      rethrow;
    }
  }
}

final watchlistGroupsProvider =
    AsyncNotifierProvider<WatchlistGroupsController, List<WatchlistGroup>>(
      WatchlistGroupsController.new,
    );

/// 折叠的分组 id 集合（持久化在 `app_settings`）。
class WatchlistCollapsedController extends AsyncNotifier<Set<int>> {
  @override
  Future<Set<int>> build() =>
      ref.watch(watchlistRepositoryProvider).loadCollapsedListIds();

  Future<void> toggle(int listId) async {
    final current = <int>{...?state.valueOrNull};
    if (!current.add(listId)) {
      current.remove(listId);
    }
    state = AsyncValue<Set<int>>.data(current);
    try {
      await ref.read(watchlistRepositoryProvider).saveCollapsedListIds(current);
    } on Object {
      // 落库失败保留内存折叠状态；下次应用重建时重新读取设置。
    }
  }
}

final watchlistCollapsedProvider =
    AsyncNotifierProvider<WatchlistCollapsedController, Set<int>>(
      WatchlistCollapsedController.new,
    );
