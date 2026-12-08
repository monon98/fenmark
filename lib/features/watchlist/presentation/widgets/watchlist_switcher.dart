import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/data/watchlist_repository.dart';
import '../../../../core/models/instrument.dart';
import '../../../../shared/tokens/tokens.dart';
import '../../../../shared/widgets/app_filter_chip.dart';
import '../../../../shared/widgets/name_input_dialog.dart';
import '../../application/watchlist_providers.dart';

/// 自选分组切换条：横向列表 + 「新建」；长按分组可重命名 / 删除。
///
/// 为什么放在 AppBar 下方而不是抽屉：自选页是最高频页面，切换分组应当
/// 一次点击完成；分组数量通常不超过个位数，横向滚动足够。
class WatchlistSwitcher extends ConsumerWidget {
  const WatchlistSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final state = ref.watch(watchlistListsProvider);
    final lists = state.valueOrNull?.lists ?? const <WatchlistSummary>[];
    final activeId = state.valueOrNull?.activeId;

    if (lists.isEmpty) {
      return SizedBox(
        height: 44,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: _NewListButton(
              label: '新建分组',
              onPressed: () => _create(context, ref),
            ),
          ),
        ),
      );
    }
    final active = lists.where((list) => list.id == activeId).firstOrNull;
    return SizedBox(
      height: 44,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        child: Row(
          children: [
            // 分组切换保持横向胶囊一次点击完成；长按当前分组管理
            // （重命名 / 删除 / 排序），避免把最高频操作塞进弹窗。
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final list in lists)
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.xs),
                        child: GestureDetector(
                          onLongPress: () => _showActions(context, ref, list),
                          child: AppFilterChip(
                            label: list.count > 0
                                ? '${list.name} ${list.count}'
                                : list.name,
                            selected: list.id == activeId,
                            onTap: () => ref
                                .read(watchlistListsProvider.notifier)
                                .activate(list.id),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (active != null) ...[
              const SizedBox(width: AppSpacing.xs),
              // 分组管理入口：点击、长按都打开「排序 / 重命名 / 删除」。
              Tooltip(
                message: '分组管理',
                child: InkWell(
                  borderRadius: AppRadius.smAll,
                  onTap: () => _showActions(context, ref, active),
                  onLongPress: () => _showActions(context, ref, active),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    child: Icon(
                      Icons.more_horiz_rounded,
                      size: 18,
                      color: palette.muted,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(width: AppSpacing.sm),
            _NewListButton(label: '新建', onPressed: () => _create(context, ref)),
          ],
        ),
      ),
    );
  }

  /// 打开分组排序弹窗：拖动行、确定后按新顺序落库。
  Future<void> _reorder(BuildContext context, WidgetRef ref) async {
    final lists = <WatchlistSummary>[
      ...?ref.read(watchlistListsProvider).valueOrNull?.lists,
    ];
    if (lists.length < 2) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('至少两个分组才能排序')));
      return;
    }
    final ordered = await showDialog<List<int>>(
      context: context,
      builder: (dialogContext) => _ReorderListsDialog(lists: lists),
    );
    if (ordered == null || !context.mounted) {
      return;
    }
    try {
      await ref.read(watchlistListsProvider.notifier).reorderLists(ordered);
    } on Object {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('排序保存失败，请重试')));
    }
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final category = await _pickCategory(context);
    if (category == null || !context.mounted) {
      return;
    }
    final name = await _promptName(
      context,
      title: '新建${_categoryLabel(category)}分组',
      hint: switch (category) {
        AssetType.marketIndex => '例如：宽基、行业指数',
        AssetType.fund => '例如：ETF、主动基金',
        _ => '例如：科技、红利、观察仓',
      },
    );
    if (name == null) {
      return;
    }
    try {
      await ref
          .read(watchlistListsProvider.notifier)
          .create(name, category: category);
    } on Object {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('新建分组失败，请重试')));
    }
  }

  String _categoryLabel(AssetType category) => switch (category) {
    AssetType.marketIndex => '指数',
    AssetType.fund => '基金',
    _ => 'A 股',
  };

  Future<AssetType?> _pickCategory(BuildContext context) {
    return showDialog<AssetType>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('选择分组类别'),
        children: [
          for (final category in const <AssetType>[
            AssetType.stock,
            AssetType.marketIndex,
            AssetType.fund,
          ])
            ListTile(
              leading: Icon(switch (category) {
                AssetType.marketIndex => Icons.query_stats_rounded,
                AssetType.fund => Icons.savings_outlined,
                _ => Icons.candlestick_chart_outlined,
              }),
              title: Text(_categoryLabel(category)),
              subtitle: Text(
                category == AssetType.stock
                    ? 'A 股个股'
                    : category == AssetType.marketIndex
                    ? '大盘 / 行业指数'
                    : '场内 / 场外基金',
              ),
              onTap: () => Navigator.of(dialogContext).pop(category),
            ),
        ],
      ),
    );
  }

  /// 长按分组：重命名 / 删除。
  Future<void> _showActions(
    BuildContext context,
    WidgetRef ref,
    WatchlistSummary list,
  ) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(list.name),
              subtitle: Text('${list.count} 只自选'),
              dense: true,
            ),
            ListTile(
              leading: const Icon(Icons.swap_vert_rounded),
              title: const Text('排序分组'),
              onTap: () => Navigator.of(sheetContext).pop('reorder'),
            ),
            ListTile(
              leading: const Icon(Icons.edit_rounded),
              title: const Text('重命名'),
              onTap: () => Navigator.of(sheetContext).pop('rename'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: const Text('删除分组'),
              onTap: () => Navigator.of(sheetContext).pop('delete'),
            ),
          ],
        ),
      ),
    );
    if (action == null || !context.mounted) {
      return;
    }
    final notifier = ref.read(watchlistListsProvider.notifier);
    try {
      if (action == 'reorder') {
        await _reorder(context, ref);
      } else if (action == 'rename') {
        final name = await _promptName(
          context,
          title: '重命名分组',
          initial: list.name,
        );
        if (name == null) {
          return;
        }
        await notifier.rename(list.id, name);
      } else if (action == 'delete') {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text('删除「${list.name}」？'),
            content: Text(
              list.count == 0
                  ? '该分组下没有自选股。'
                  : '分组内的 ${list.count} 只自选会一并删除，行情缓存不受影响。',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('删除'),
              ),
            ],
          ),
        );
        if (confirmed != true) {
          return;
        }
        await notifier.delete(list.id);
      }
    } on Object {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('操作失败，请重试')));
    }
  }

  /// 输入分组名；取消返回 `null`，空串按默认名处理（由仓库兜底）。
  Future<String?> _promptName(
    BuildContext context, {
    required String title,
    String? initial,
    String? hint,
  }) {
    return showNameInputDialog(
      context,
      title: title,
      hint: hint,
      initial: initial,
    );
  }
}

/// 分组排序弹窗：`ReorderableListView` 拖动，确定时返回 id 新顺序。
class _ReorderListsDialog extends StatefulWidget {
  const _ReorderListsDialog({required this.lists});

  final List<WatchlistSummary> lists;

  @override
  State<_ReorderListsDialog> createState() => _ReorderListsDialogState();
}

class _ReorderListsDialogState extends State<_ReorderListsDialog> {
  late final List<WatchlistSummary> _lists = List<WatchlistSummary>.of(
    widget.lists,
  );

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return AlertDialog(
      title: const Text('排序分组'),
      content: SizedBox(
        width: double.maxFinite,
        height: 320,
        child: ReorderableListView.builder(
          buildDefaultDragHandles: false,
          itemCount: _lists.length,
          onReorderItem: (oldIndex, newIndex) {
            setState(() {
              final item = _lists.removeAt(oldIndex);
              _lists.insert(newIndex, item);
            });
          },
          itemBuilder: (context, index) {
            final list = _lists[index];
            return ListTile(
              key: ValueKey<int>(list.id),
              dense: true,
              title: Text(list.name),
              subtitle: Text('${list.count} 只自选'),
              trailing: ReorderableDragStartListener(
                index: index,
                child: Icon(Icons.drag_handle_rounded, color: palette.muted),
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(context)
                  .pop(<int>[for (final list in _lists) list.id]),
          child: const Text('确定'),
        ),
      ],
    );
  }
}

/// 「新建分组」：有边框的次操作按钮，不再用无边框 TextButton。
class _NewListButton extends StatelessWidget {
  const _NewListButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 32),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: const Icon(Icons.add_rounded, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }
}
