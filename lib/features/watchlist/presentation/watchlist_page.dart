import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_shell.dart';
import '../../../core/data/watchlist_repository.dart';
import '../../../core/models/instrument.dart';
import '../../../core/error/app_error.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../core/utils/formatters.dart';
import '../../fund/presentation/fund_compare_page.dart';
import '../../market/application/special_data_providers.dart';
import '../application/watchlist_providers.dart';
import 'widgets/watchlist_anomaly_card.dart';
import 'widgets/watchlist_switcher.dart';

/// 异动解读按股票批量查询只接受 A 股代码；指数/基金/期货代码不能混入。
final RegExp _aShareCodePattern = RegExp(
  r'^\d{6}\.(SH|SZ|BJ)$',
  caseSensitive: false,
);

/// 自选页：自选股列表 + 下拉刷新 + 侧滑 / 长按删除（带撤销）+ 手柄拖拽排序。
///
/// 行情与名称由 [WatchlistController] 批量补齐；缺失行情时回退展示「--」，
/// 并在顶部提示「数据可能不是最新」。
class WatchlistPage extends ConsumerWidget {
  const WatchlistPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final state = ref.watch(watchlistControllerProvider);

    // 异动解读是当日快照：下拉刷新时一并失效，避免看到旧解读。
    Future<void> refresh() {
      ref.invalidate(anomalyAnalysisStockProvider);
      return ref.read(watchlistControllerProvider.notifier).refresh();
    }

    return Scaffold(
      appBar: const TabAppBar(title: '自选'),
      body: Column(
        children: [
          const SizedBox(height: AppSpacing.sm),
          const WatchlistSwitcher(),
          Expanded(
            child: RefreshIndicator(
              color: palette.brand,
              onRefresh: refresh,
              child: state.when(
                loading: () => const LoadingView(),
                error: (error, _) => _ScrollableCenter(
                  child: ErrorView(
                    error: error is AppException
                        ? error.error
                        : const UnknownError(),
                    onRetry: refresh,
                  ),
                ),
                data: (entries) => entries.isEmpty
                    ? const _EmptyWatchlist()
                    : _WatchlistList(entries: entries),
              ),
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
        title: '还没有自选股',
        message: '搜索标的后点击「加入自选」，就能在这里跟踪行情。',
        icon: Icons.star_border_rounded,
        action: FilledButton.tonal(
          onPressed: () => context.push('/search'),
          child: const Text('去搜索标的'),
        ),
      ),
    );
  }
}

/// 自选列表（顶部计数 + 可选时效提示 + 行情行，支持长按手柄拖拽排序）。
class _WatchlistList extends ConsumerWidget {
  const _WatchlistList({required this.entries});

  final List<WatchlistEntry> entries;

  /// `onReorderItem` 传入的 `toIndex` 已由框架处理「移除后位移」，
  /// 这里只需按目标下标移动；本地先算出新顺序，交给 controller 做乐观更新
  /// （失败回滚 + SnackBar 提示）。
  void _onReorder(
    BuildContext context,
    WidgetRef ref,
    int oldIndex,
    int newIndex,
  ) {
    final reordered = List<WatchlistEntry>.of(entries);
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);

    final messenger = ScaffoldMessenger.of(context);
    unawaited(
      ref
          .read(watchlistControllerProvider.notifier)
          .reorder(<String>[for (final entry in reordered) entry.thscode])
          .catchError((Object _) {
            messenger.showSnackBar(const SnackBar(content: Text('排序保存失败，请重试')));
          }),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final needsFreshnessHint = entries.any(
      (entry) => entry.quote == null || entry.quote!.stale,
    );
    // 异动解读只查 A 股：批量接口对非法代码整体返回 1002。
    final anomalyCodes = <String>[
      for (final entry in entries)
        if (_aShareCodePattern.hasMatch(entry.thscode))
          entry.thscode.toUpperCase(),
    ];
    // 基金对比只支持场内日线：.OF 无法取到 K 线。
    final compareFunds = <WatchlistEntry>[
      for (final entry in entries)
        if (entry.category == AssetType.fund &&
            (entry.thscode.endsWith('.SH') || entry.thscode.endsWith('.SZ')))
          entry,
    ];

    return ReorderableListView.builder(
      // 手柄显式指定，行内其余区域保持原有点击 / 侧滑手势。
      buildDefaultDragHandles: false,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      itemCount: entries.length,
      onReorderItem: (oldIndex, newIndex) =>
          _onReorder(context, ref, oldIndex, newIndex),
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '共 ${entries.length} 只',
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ),
                if (compareFunds.length >= 2)
                  TextButton.icon(
                    onPressed: () => context.push(
                      '/fund-compare',
                      extra: FundCompareArgs(
                        codes: <String>[
                          for (final entry in compareFunds) entry.thscode,
                        ],
                        names: <String, String>{
                          for (final entry in compareFunds)
                            entry.thscode: entry.label,
                        },
                      ),
                    ),
                    icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                    label: const Text('对比'),
                  ),
              ],
            ),
          ),
          if (needsFreshnessHint)
            const Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.page,
                0,
                AppSpacing.page,
                AppSpacing.md,
              ),
              child: _StaleHint(),
            ),
          if (anomalyCodes.isNotEmpty)
            WatchlistAnomalyCard(codes: anomalyCodes.take(50).toList()),
        ],
      ),
      itemBuilder: (context, index) {
        final entry = entries[index];
        return Column(
          // ReorderableListView 要求每个 item 有稳定 key。
          key: ValueKey<String>(entry.thscode),
          mainAxisSize: MainAxisSize.min,
          children: [
            _WatchlistEntryTile(entry: entry, index: index),
            if (index != entries.length - 1)
              Divider(
                color: palette.line,
                height: 1,
                indent: AppSpacing.page,
                endIndent: AppSpacing.page,
              ),
          ],
        );
      },
    );
  }
}

/// 单条自选：点击进详情、左滑删除、右侧手柄拖拽排序。
class _WatchlistEntryTile extends ConsumerWidget {
  const _WatchlistEntryTile({required this.entry, required this.index});

  final WatchlistEntry entry;

  /// 在列表中的位置，拖拽手柄需要它来定位可拖拽的 item。
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final nav = entry.navSnapshot?.unitNav;
    return Dismissible(
      key: ValueKey<String>('dismiss-${entry.thscode}'),
      direction: DismissDirection.endToStart,
      background: const _DeleteBackground(),
      onDismissed: (_) => _removeWithUndo(context, ref),
      child: GestureDetector(
        onLongPress: () => _confirmRemove(context, ref),
        child: QuoteRow(
          name: entry.label,
          code: entry.thscode,
          quote: entry.quote,
          priceText: nav == null ? null : Fmt.price(nav, highPrecision: true),
          noteText: nav == null ? null : '最新净值',
          onTap: () => context.push(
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
                tooltip: entry.pinned ? '取消置顶' : '置顶',
                visualDensity: VisualDensity.compact,
              ),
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
    );
  }

  /// 置顶按钮：乐观更新，失败由 SnackBar 提示（列表会自动回滚）。
  void _togglePinned(BuildContext context, WidgetRef ref) {
    final messenger = ScaffoldMessenger.of(context);
    unawaited(
      ref
          .read(watchlistControllerProvider.notifier)
          .togglePinned(entry.thscode)
          .catchError((Object _) {
            messenger.showSnackBar(const SnackBar(content: Text('置顶保存失败，请重试')));
          }),
    );
  }

  /// 长按删除前二次确认，避免误触。
  Future<void> _confirmRemove(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final palette = AppPalette.of(dialogContext);
        return AlertDialog(
          title: const Text('移出自选'),
          content: Text('确定把「${entry.label}」移出自选吗？'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(foregroundColor: palette.up),
              child: const Text('移出'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    _removeWithUndo(context, ref);
  }

  /// 删除 + SnackBar「撤销」（撤销 = 重新加入自选）。
  void _removeWithUndo(BuildContext context, WidgetRef ref) {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(watchlistControllerProvider.notifier);
    final name = entry.name.trim().isEmpty ? null : entry.name;
    unawaited(
      controller
          .remove(entry.thscode)
          .then((_) {
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text('已移出自选：${entry.label}'),
                  action: SnackBarAction(
                    label: '撤销',
                    onPressed: () {
                      unawaited(
                        controller.add(entry.thscode, name: name).catchError((
                          Object _,
                        ) {
                          messenger.showSnackBar(
                            const SnackBar(content: Text('撤销失败，请稍后重试')),
                          );
                        }),
                      );
                    },
                  ),
                ),
              );
          })
          .catchError((Object _) {
            messenger.showSnackBar(const SnackBar(content: Text('删除失败，请稍后重试')));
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
          Icon(Icons.delete_outline_rounded, color: palette.up, size: 20),
          const SizedBox(width: AppSpacing.xs),
          Text(
            '移出自选',
            style: TextStyle(
              color: palette.up,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// 行情缺失时的简单时效提示（controller 不携带 QuoteResult，故不展示 StaleNotice）。
class _StaleHint extends StatelessWidget {
  const _StaleHint();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: palette.warning.withValues(alpha: 0.14),
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: palette.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 16, color: palette.warning),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              '部分行情可能不是最新，下拉可刷新。',
              style: TextStyle(color: palette.warning, fontSize: 12),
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
