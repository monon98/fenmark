import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_shell.dart';
import '../../../core/data/watchlist_repository.dart';
import '../../../core/error/app_error.dart';
import '../../../core/models/instrument.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/auto_refresh.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/top_toast.dart';
import '../../fund/presentation/fund_detail_page.dart';
import '../../market/application/special_data_providers.dart';
import '../../stock_detail/presentation/stock_detail_page.dart';
import '../application/watchlist_providers.dart';
import 'widgets/watchlist_anomaly_card.dart';
import 'widgets/watchlist_switcher.dart';
import '../../../shared/widgets/max_content_width.dart';

/// 异动解读按股票批量查询只接受 A 股代码；指数/基金/期货代码不能混入。
final RegExp _aShareCodePattern = RegExp(
  r'^\d{6}\.(SH|SZ|BJ)$',
  caseSensitive: false,
);

/// 自选页：全部分组按单个长列表滚动展示。
///
/// - 组头可点击折叠 / 展开（状态持久化），长按可管理该分组；
/// - 组内保留置顶置前、拖拽排序、侧滑 / 长按删除（带撤销）；
/// - 右上角可进入「排序模式」拖动调整分组顺序，另有管理分组入口；
/// - 宽屏（≥ [AppLayout.dualPaneBreakpoint]）时为「左列表 + 右详情」双栏。
/// 行情与名称由 [WatchlistGroupsController] 批量补齐；缺失行情时回退展示「--」，
/// 并在顶部提示「数据可能不是最新」。
typedef WatchlistDetailBuilder = Widget Function(
  BuildContext context,
  WatchlistEntry entry,
);

class WatchlistPage extends ConsumerStatefulWidget {
  const WatchlistPage({super.key, this.now, this.detailBuilder});

  /// 滚动刷新判定用的时间源；生产环境为 [DateTime.now]，测试可注入固定时刻。
  final DateTime Function()? now;

  /// 双栏模式下右侧详情构建器；默认按标的类别打开个股 / 指数或基金详情。
  final WatchlistDetailBuilder? detailBuilder;

  @override
  ConsumerState<WatchlistPage> createState() => _WatchlistPageState();
}

class _WatchlistPageState extends ConsumerState<WatchlistPage>
    with AutoRefreshMixin<WatchlistPage> {
  bool _sorting = false;
  bool _searchOpen = false;
  String _query = '';
  WatchlistEntry? _selected;
  final TextEditingController _searchController = TextEditingController();

  DateTime _now() => widget.now?.call() ?? DateTime.now();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _closeSearch() {
    _searchController.clear();
    _query = '';
    _searchOpen = false;
  }

  void _toggleSearch() {
    setState(() {
      if (_searchOpen) {
        _closeSearch();
      } else {
        _searchOpen = true;
      }
    });
  }

  void _toggleSorting() {
    setState(() {
      _sorting = !_sorting;
      if (_sorting) {
        _closeSearch();
      }
    });
  }

  @override
  DateTime get autoRefreshNow => _now();

  /// 计时器到点：只刷新有行情接口的类型（仓库内按代码类型跳过无接口的标的），
  /// 不受「仅 Wi-Fi」限制；列表尚未加载时不发请求。
  @override
  Future<void> onAutoRefresh() async {
    if (ref.read(watchlistGroupsProvider).valueOrNull == null) {
      return;
    }
    await ref.read(watchlistGroupsProvider.notifier).refreshQuotes();
  }

  // 异动解读是当日快照：下拉刷新时一并失效，避免看到旧解读。
  Future<void> _refresh() async {
    ref.invalidate(anomalyAnalysisStockProvider);
    await ref.read(watchlistGroupsProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final state = ref.watch(watchlistGroupsProvider);
    final groups = state.valueOrNull;
    final collapsed =
        ref.watch(watchlistCollapsedProvider).valueOrNull ?? const <int>{};
    final refreshFailed = state.hasError && groups != null;
    final sorting = _sorting && groups != null && groups.length >= 2;
    final hasEntries =
        groups != null && groups.any((group) => group.entries.isNotEmpty);
    final wide =
        MediaQuery.sizeOf(context).width >= AppLayout.dualPaneBreakpoint;

    final Widget content;
    if (groups == null) {
      content = state.hasError
          ? _ScrollableCenter(
              child: ErrorView(
                error: state.error is AppException
                    ? (state.error! as AppException).error
                    : const UnknownError(),
                onRetry: _refresh,
              ),
            )
          : const LoadingView();
    } else if (groups.isEmpty) {
      content = const _EmptyWatchlist();
    } else if (sorting) {
      content = _GroupSortList(groups: groups);
    } else {
      content = _GroupsList(
        groups: groups,
        collapsed: collapsed,
        query: _query,
        onToggleGroup: (id) =>
            ref.read(watchlistCollapsedProvider.notifier).toggle(id),
        onSelectEntry: wide
            ? (entry) => setState(() => _selected = entry)
            : null,
        selectedCode: wide ? _selected?.thscode : null,
      );
    }

    final listPane = Scaffold(
      appBar: TabAppBar(
        title: L10n.current.watchTitle,
        actions: [
          if (hasEntries && !sorting)
            IconButton(
              tooltip: _searchOpen
                  ? L10n.current.watchCloseSearch
                  : L10n.current.watchSearch,
              onPressed: _toggleSearch,
              icon: Icon(
                _searchOpen ? Icons.search_off_rounded : Icons.search_rounded,
                size: 20,
              ),
            ),
          if (groups != null && groups.length >= 2)
            IconButton(
              tooltip: sorting
                  ? L10n.current.watchDoneSorting
                  : L10n.current.watchReorderGroups,
              onPressed: _toggleSorting,
              icon: Icon(
                sorting ? Icons.check_rounded : Icons.swap_vert_rounded,
                size: 20,
              ),
            ),
          const WatchlistGroupManageButton(),
        ],
      ),
      body: MaxContentWidth(
        child: Column(
          children: [
            if (_searchOpen && hasEntries && !sorting)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  AppSpacing.xs,
                ),
                child: AppSearchField(
                  controller: _searchController,
                  autofocus: true,
                  hintText: L10n.current.watchSearchHint,
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
            if (refreshFailed) _RefreshFailedHint(onRetry: _refresh),
            Expanded(
              child: RefreshIndicator(
                color: palette.brand,
                onRefresh: _refresh,
                child: content,
              ),
            ),
          ],
        ),
      ),
    );
    if (!wide) {
      return listPane;
    }
    return Row(
      children: [
        SizedBox(width: AppLayout.watchlistPaneWidth, child: listPane),
        VerticalDivider(width: 1, thickness: 1, color: palette.line),
        Expanded(child: _buildDetailPane(context, palette)),
      ],
    );
  }

  /// 双栏右侧：未选中时给出引导，选中后按类别展示个股 / 指数或基金详情。
  Widget _buildDetailPane(BuildContext context, AppPalette palette) {
    final entry = _selected;
    if (entry == null) {
      return ColoredBox(
        color: palette.bg,
        child: Center(
          child: EmptyView(
            title: L10n.current.watchSelectTitle,
            message: L10n.current.watchSelectMessage,
            icon: Icons.touch_app_rounded,
          ),
        ),
      );
    }
    final detail =
        widget.detailBuilder?.call(context, entry) ??
        (entry.category == AssetType.fund
            ? FundDetailPage(thscode: entry.thscode, name: entry.label)
            : StockDetailPage(thscode: entry.thscode));
    return KeyedSubtree(
      key: ValueKey<String>(
        'watchlist-detail-${entry.category.name}-${entry.thscode}',
      ),
      child: detail,
    );
  }
}

/// 下拉刷新失败：旧列表仍在展示，顶部给出原因提示与重试入口。
class _RefreshFailedHint extends StatelessWidget {
  const _RefreshFailedHint({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xs,
        AppSpacing.page,
        AppSpacing.xs,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.warning.withValues(alpha: 0.14),
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: palette.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.sync_problem_rounded,
            size: 16,
            color: palette.warningText,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              L10n.current.watchRefreshFailed,
              style: TextStyle(color: palette.warningText, fontSize: 12),
            ),
          ),
          TextButton(
            onPressed: () => unawaited(onRetry()),
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              L10n.current.commonRetry,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

/// 空态：说明 + 去搜索（保持可下拉刷新）。
class _EmptyWatchlist extends StatelessWidget {
  const _EmptyWatchlist();

  @override
  Widget build(BuildContext context) {
    return _ScrollableCenter(
      child: EmptyView(
        title: L10n.current.watchEmptyTitle,
        message: L10n.current.watchEmptyMessage,
        icon: Icons.star_border_rounded,
        action: FilledButton.tonal(
          onPressed: () => context.push('/search'),
          child: Text(L10n.current.watchGoSearch),
        ),
      ),
    );
  }
}

/// 全部自选分组的长列表：顶部汇总 + 每个分组一个可折叠区块。
class _GroupsList extends ConsumerWidget {
  const _GroupsList({
    required this.groups,
    required this.collapsed,
    required this.query,
    required this.onToggleGroup,
    this.onSelectEntry,
    this.selectedCode,
  });

  final List<WatchlistGroup> groups;
  final Set<int> collapsed;
  final String query;
  final void Function(int listId) onToggleGroup;

  /// 双栏模式下的点选回调；为空时点击条目走路由跳转。
  final ValueChanged<WatchlistEntry>? onSelectEntry;
  final String? selectedCode;

  void _onReorder(
    BuildContext context,
    WidgetRef ref,
    WatchlistGroup group,
    int oldIndex,
    int newIndex,
  ) {
    final reordered = List<WatchlistEntry>.of(group.entries);
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);
    // 置顶项始终在未置顶项之前：拖过边界会导致乐观顺序与界面顺序不一致，
    // 直接拒绝并提示。
    final firstUnpinned = reordered.indexWhere((entry) => !entry.pinned);
    if (firstUnpinned >= 0 &&
        reordered.skip(firstUnpinned).any((entry) => entry.pinned)) {
      showAppNotice(context, L10n.current.watchPinFixed, success: false);
      return;
    }
    unawaited(
      ref
          .read(watchlistGroupsProvider.notifier)
          .reorderInGroup(group.id, <String>[
            for (final entry in reordered) entry.thscode,
          ])
          .catchError((Object _) {
            if (context.mounted) {
              showAppNotice(
                context,
                L10n.current.watchOrderSaveFailed,
                success: false,
              );
            }
          }),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final filter = query.trim().toLowerCase();
    final filtering = filter.isNotEmpty;
    final totalCount = groups.fold<int>(0, (sum, g) => sum + g.count);
    final visible = <({WatchlistGroup group, List<WatchlistEntry> entries})>[];
    for (final group in groups) {
      final entries = filtering
          ? group.entries
                .where(
                  (entry) =>
                      entry.label.toLowerCase().contains(filter) ||
                      entry.thscode.toLowerCase().contains(filter),
                )
                .toList()
          : group.entries;
      if (filtering && entries.isEmpty) {
        continue;
      }
      visible.add((group: group, entries: entries));
    }
    if (filtering && visible.isEmpty) {
      return _ScrollableCenter(
        child: EmptyView(
          title: L10n.current.watchNoMatchTitle,
          message: L10n.current.watchNoMatchMessage,
          icon: Icons.search_off_rounded,
        ),
      );
    }
    final matchedCount = filtering
        ? visible.fold<int>(0, (sum, item) => sum + item.entries.length)
        : totalCount;
    final needsFreshnessHint = visible.any(
      (item) => item.entries.any(
        (entry) => entry.quote == null || entry.quote!.stale,
      ),
    );
    // 异动解读只查 A 股：批量接口对非法代码整体返回 1002；跨分组按代码去重。
    final anomalyCodes = <String>[];
    final seen = <String>{};
    for (final item in visible) {
      for (final entry in item.entries) {
        if (_aShareCodePattern.hasMatch(entry.thscode)) {
          final code = entry.thscode.toUpperCase();
          if (seen.add(code)) {
            anomalyCodes.add(code);
          }
        }
      }
    }

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              AppSpacing.xs,
            ),
            child: Text(
              filtering
                  ? L10n.current.watchMatchCount(matchedCount, totalCount)
                  : L10n.current.watchTotalCount(totalCount),
              style: TextStyle(color: palette.textSecondary, fontSize: 13),
            ),
          ),
        ),
        if (needsFreshnessHint)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                0,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              child: InfoBanner(
                message: L10n.current.watchStaleQuotes,
                tone: InfoBannerTone.warning,
              ),
            ),
          ),
        if (anomalyCodes.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: WatchlistAnomalyCard(
                codes: anomalyCodes.take(50).toList(),
              ),
            ),
          ),
        for (final item in visible) ...[
          SliverToBoxAdapter(
            child: _GroupHeader(
              group: item.group,
              count: filtering ? item.entries.length : null,
              collapsed: !filtering && collapsed.contains(item.group.id),
              onTap: () => onToggleGroup(item.group.id),
              onLongPress: () => showWatchlistGroupActions(
                context,
                ref,
                WatchlistSummary(
                  id: item.group.id,
                  name: item.group.name,
                  count: item.group.count,
                  category: item.group.category,
                ),
              ),
            ),
          ),
          if (filtering || !collapsed.contains(item.group.id))
            if (item.entries.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.xs,
                    AppSpacing.page,
                    AppSpacing.md,
                  ),
                  child: Text(
                    L10n.current.watchGroupEmpty,
                    style: TextStyle(color: palette.muted, fontSize: 12),
                  ),
                ),
              )
            else if (filtering)
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _GroupEntryRow(
                    key: ValueKey<String>(
                      'entry-${item.group.id}-${item.entries[index].thscode}',
                    ),
                    groupId: item.group.id,
                    entry: item.entries[index],
                    index: index,
                    isLast: index == item.entries.length - 1,
                    showDragHandle: false,
                    selected: selectedCode == item.entries[index].thscode,
                    onSelect: onSelectEntry == null
                        ? null
                        : () => onSelectEntry!(item.entries[index]),
                  ),
                  childCount: item.entries.length,
                ),
              )
            else
              SliverReorderableList(
                itemCount: item.entries.length,
                onReorderItem: (oldIndex, newIndex) =>
                    _onReorder(context, ref, item.group, oldIndex, newIndex),
                itemBuilder: (context, index) {
                  final entry = item.entries[index];
                  return _GroupEntryRow(
                    key: ValueKey<String>(
                      'entry-${item.group.id}-${entry.thscode}',
                    ),
                    groupId: item.group.id,
                    entry: entry,
                    index: index,
                    isLast: index == item.entries.length - 1,
                    selected: selectedCode == entry.thscode,
                    onSelect: onSelectEntry == null
                        ? null
                        : () => onSelectEntry!(entry),
                  );
                },
              ),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xs)),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxl)),
      ],
    );
  }
}

/// 分组头：展开 / 收起箭头 + 名称 + 数量，点击折叠、长按管理。
class _GroupHeader extends StatelessWidget {
  const _GroupHeader({
    required this.group,
    this.count,
    required this.collapsed,
    required this.onTap,
    required this.onLongPress,
  });

  final WatchlistGroup group;
  final int? count;
  final bool collapsed;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.tapTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Row(
            children: [
              Icon(
                collapsed
                    ? Icons.chevron_right_rounded
                    : Icons.expand_more_rounded,
                size: 20,
                color: palette.muted,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  group.displayName,
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                L10n.current.watchItemCount(count ?? group.count),
                style: TextStyle(color: palette.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 组内单条 + 分隔线（SliverReorderableList 要求 item 带稳定 key）。
class _GroupEntryRow extends StatelessWidget {
  const _GroupEntryRow({
    super.key,
    required this.groupId,
    required this.entry,
    required this.index,
    required this.isLast,
    this.showDragHandle = true,
    this.onSelect,
    this.selected = false,
  });

  final int groupId;
  final WatchlistEntry entry;
  final int index;
  final bool isLast;
  final bool showDragHandle;
  final VoidCallback? onSelect;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _WatchlistEntryTile(
          entry: entry,
          index: index,
          groupId: groupId,
          showDragHandle: showDragHandle,
          onSelect: onSelect,
          selected: selected,
        ),
        if (!isLast)
          Divider(
            color: palette.line,
            height: 1,
            indent: AppSpacing.page,
            endIndent: AppSpacing.page,
          ),
      ],
    );
  }
}

/// 分组排序模式：只显示分组行，拖动右侧手柄调整顺序，点右上角完成。
class _GroupSortList extends ConsumerWidget {
  const _GroupSortList({required this.groups});

  final List<WatchlistGroup> groups;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      header: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          AppSpacing.sm,
        ),
        child: Text(
          L10n.current.watchGroupSortHint,
          style: TextStyle(color: palette.muted, fontSize: 12),
        ),
      ),
      itemCount: groups.length,
      onReorderItem: (oldIndex, newIndex) {
        final reordered = List<WatchlistGroup>.of(groups);
        final moved = reordered.removeAt(oldIndex);
        reordered.insert(newIndex, moved);
        unawaited(
          ref
              .read(watchlistGroupsProvider.notifier)
              .reorderGroups(<int>[for (final group in reordered) group.id])
              .catchError((Object _) {
                if (context.mounted) {
                  showAppNotice(
                    context,
                    L10n.current.watchGroupOrderSaveFailed,
                    success: false,
                  );
                }
              }),
        );
      },
      itemBuilder: (context, index) {
        final group = groups[index];
        return ListTile(
          key: ValueKey<String>('sort-group-${group.id}'),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.page,
          ),
          leading: Icon(Icons.folder_outlined, color: palette.textSecondary),
          title: Text(
            group.displayName,
            style: TextStyle(
              color: palette.text,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            L10n.current.watchGroupItemCount(group.count),
            style: TextStyle(color: palette.muted, fontSize: 12),
          ),
          trailing: ReorderableDragStartListener(
            index: index,
            child: Icon(Icons.drag_handle_rounded, color: palette.muted),
          ),
        );
      },
    );
  }
}

/// 单条自选：点击进详情、左滑删除、右侧手柄拖拽排序。
class _WatchlistEntryTile extends ConsumerWidget {
  const _WatchlistEntryTile({
    required this.entry,
    required this.index,
    required this.groupId,
    this.showDragHandle = true,
    this.onSelect,
    this.selected = false,
  });

  final WatchlistEntry entry;

  /// 在分组内的位置，拖拽手柄需要它来定位可拖拽的 item。
  final int index;

  /// 所属分组 id：删除 / 撤销 / 置顶 / 排序都只作用于该分组。
  final int groupId;
  final bool showDragHandle;

  /// 双栏模式下点击选中当前条目；为空时点击跳详情路由。
  final VoidCallback? onSelect;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final nav = entry.navSnapshot?.unitNav;
    return Dismissible(
      key: ValueKey<String>('dismiss-$groupId-${entry.thscode}'),
      direction: DismissDirection.endToStart,
      background: const _DeleteBackground(),
      onDismissed: (_) => _removeWithUndo(context, ref),
      child: GestureDetector(
        onLongPress: () => _confirmRemove(context, ref),
        child: ColoredBox(
          color: selected
              ? palette.brand.withValues(alpha: 0.08)
              : const Color(0x00000000),
          child: QuoteRow(
            name: entry.label,
            code: entry.thscode,
            quote: entry.quote,
            priceText: nav == null ? null : Fmt.price(nav, highPrecision: true),
            noteText: nav == null ? null : L10n.current.watchLatestNav,
            onTap:
                onSelect ??
                () => context.push(
                  entry.category == AssetType.fund
                      ? '/fund/${entry.thscode}'
                      : '/stock/${entry.thscode}',
                ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: () => _togglePinned(context, ref),
                  icon: Icon(
                    entry.pinned ? Icons.push_pin : Icons.push_pin_outlined,
                    size: 20,
                    color: entry.pinned ? palette.brand : palette.muted,
                  ),
                  tooltip: entry.pinned
                      ? L10n.current.watchUnpin
                      : L10n.current.watchPin,
                  visualDensity: VisualDensity.compact,
                ),
                if (showDragHandle)
                  ReorderableDragStartListener(
                    index: index,
                    child: GestureDetector(
                      // 手柄只负责拖拽：吞掉自身点击，避免拖拽起点误触进详情。
                      onTap: () {},
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        child: Icon(
                          Icons.drag_handle_rounded,
                          size: 20,
                          color: palette.muted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 置顶按钮：乐观更新，失败由 SnackBar 提示（列表会自动回滚）。
  void _togglePinned(BuildContext context, WidgetRef ref) {
    unawaited(
      ref
          .read(watchlistGroupsProvider.notifier)
          .togglePinnedInGroup(groupId, entry.thscode)
          .catchError((Object _) {
            if (context.mounted) {
              showAppNotice(
                context,
                L10n.current.watchPinSaveFailed,
                success: false,
              );
            }
          }),
    );
  }

  /// 长按删除前二次确认，避免误触。
  Future<void> _confirmRemove(BuildContext context, WidgetRef ref) async {
    final confirmed = await showAppConfirmDialog(
      context: context,
      title: L10n.current.watchRemoveTitle,
      message: L10n.current.watchRemoveConfirm(entry.label),
      confirmLabel: L10n.current.watchRemove,
    );
    if (!confirmed || !context.mounted) {
      return;
    }
    _removeWithUndo(context, ref);
  }

  /// 删除 + SnackBar「撤销」（撤销 = 按原分组 / 置顶 / 位置恢复）。
  void _removeWithUndo(BuildContext context, WidgetRef ref) {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(watchlistGroupsProvider.notifier);
    final removedEntry = entry;
    unawaited(
      controller
          .removeFromGroup(groupId, entry.thscode)
          .then((_) {
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(L10n.current.watchRemoved(entry.label)),
                  action: SnackBarAction(
                    label: L10n.current.watchUndo,
                    onPressed: () {
                      unawaited(
                        controller
                            .restoreToGroup(removedEntry, groupId)
                            .catchError((Object _) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(L10n.current.watchUndoFailed),
                                ),
                              );
                            }),
                      );
                    },
                  ),
                ),
              );
          })
          .catchError((Object _) {
            if (context.mounted) {
              showAppNotice(
                context,
                L10n.current.watchDeleteFailed,
                success: false,
              );
            }
          }),
    );
  }
}

/// 侧滑背景：红底 + 删除图标。
class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      color: palette.up.withValues(alpha: 0.14),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.delete_outline_rounded, color: palette.upText, size: 20),
          const SizedBox(width: AppSpacing.xs),
          Text(
            L10n.current.watchRemoveTitle,
            style: TextStyle(
              color: palette.upText,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// 让空态 / 错误态保持可滚动，从而支持下拉刷新。
class _ScrollableCenter extends StatelessWidget {
  const _ScrollableCenter({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: child,
        ),
      ),
    );
  }
}
