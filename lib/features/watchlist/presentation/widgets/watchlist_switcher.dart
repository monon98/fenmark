import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/data/watchlist_repository.dart';
import '../../../../core/models/instrument.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/tokens/tokens.dart';
import '../../../../shared/widgets/app_dialog.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../../../shared/widgets/name_input_dialog.dart';
import '../../../../shared/widgets/top_toast.dart';
import '../../application/watchlist_providers.dart';

/// 自选页 AppBar 上的「管理分组」入口：新建 / 排序 / 重命名当前 / 删除当前。
///
/// 自选页改为单个长列表后，分组切换胶囊不再占用顶部空间；管理入口常驻 AppBar。
class WatchlistGroupManageButton extends ConsumerWidget {
  const WatchlistGroupManageButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(watchlistListsProvider);
    final lists = state.valueOrNull?.lists ?? const <WatchlistSummary>[];
    final activeId = state.valueOrNull?.activeId;
    return IconButton(
      onPressed: () => _showManageSheet(context, ref, lists, activeId),
      icon: const Icon(Icons.tune_rounded, size: 20),
      tooltip: L10n.current.watchManageGroups,
    );
  }
}

/// 管理弹层：新建 / 排序 / 重命名当前 / 删除当前。
Future<void> _showManageSheet(
  BuildContext context,
  WidgetRef ref,
  List<WatchlistSummary> lists,
  int? activeId,
) async {
  WatchlistSummary? active;
  for (final list in lists) {
    if (list.id == activeId) {
      active = list;
      break;
    }
  }
  active ??= lists.isEmpty ? null : lists.first;
  final current = active;
  final action = await showAppSheet<String>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.xs,
          AppSpacing.page,
          AppSpacing.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppSheetTitle(title: L10n.current.watchManageGroups),
            ListTile(
              leading: const Icon(Icons.add_rounded),
              title: Text(L10n.current.watchNewGroup),
              onTap: () => Navigator.of(sheetContext).pop('create'),
            ),
            ListTile(
              leading: const Icon(Icons.swap_vert_rounded),
              title: Text(L10n.current.watchSortGroups),
              enabled: lists.length >= 2,
              onTap: () => Navigator.of(sheetContext).pop('reorder'),
            ),
            if (current != null)
              ListTile(
                leading: const Icon(Icons.edit_rounded),
                title: Text(L10n.current.watchRenameNamed(current.displayName)),
                onTap: () => Navigator.of(sheetContext).pop('rename'),
              ),
            if (current != null)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded),
                title: Text(L10n.current.watchDeleteNamed(current.displayName)),
                onTap: () => Navigator.of(sheetContext).pop('delete'),
              ),
          ],
        ),
      ),
    ),
  );
  if (action == null || !context.mounted) {
    return;
  }
  if (action == 'create') {
    await _create(context, ref);
  } else if (action == 'reorder') {
    await _reorder(context, ref);
  } else if (action == 'rename' && current != null) {
    await _renameList(context, ref, current);
  } else if (action == 'delete' && current != null) {
    await _deleteList(context, ref, current);
  }
}

/// 长按分组头：排序 / 重命名 / 删除。
Future<void> showWatchlistGroupActions(
  BuildContext context,
  WidgetRef ref,
  WatchlistSummary list,
) async {
  final action = await showAppSheet<String>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.xs,
          AppSpacing.page,
          AppSpacing.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppSheetTitle(
              title: list.displayName,
              subtitle: L10n.current.watchGroupItemCount(list.count),
            ),
            ListTile(
              leading: const Icon(Icons.swap_vert_rounded),
              title: Text(L10n.current.watchSortGroups),
              onTap: () => Navigator.of(sheetContext).pop('reorder'),
            ),
            ListTile(
              leading: const Icon(Icons.edit_rounded),
              title: Text(L10n.current.watchRename),
              onTap: () => Navigator.of(sheetContext).pop('rename'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: Text(L10n.current.watchDeleteGroup),
              onTap: () => Navigator.of(sheetContext).pop('delete'),
            ),
          ],
        ),
      ),
    ),
  );
  if (action == null || !context.mounted) {
    return;
  }
  try {
    if (action == 'reorder') {
      await _reorder(context, ref);
    } else if (action == 'rename') {
      await _renameList(context, ref, list);
    } else if (action == 'delete') {
      await _deleteList(context, ref, list);
    }
  } on Object {
    if (!context.mounted) {
      return;
    }
    showAppNotice(context, L10n.current.watchActionFailed, success: false);
  }
}

/// 打开分组排序弹窗：拖动行、确定后按新顺序落库。
Future<void> _reorder(BuildContext context, WidgetRef ref) async {
  final lists = <WatchlistSummary>[
    ...?ref.read(watchlistListsProvider).valueOrNull?.lists,
  ];
  if (lists.length < 2) {
    showAppNotice(context, L10n.current.watchNeedTwoGroups);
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
    showAppNotice(context, L10n.current.watchOrderSaveFailed, success: false);
  }
}

Future<void> _create(BuildContext context, WidgetRef ref) async {
  final category = await _pickCategory(context);
  if (category == null || !context.mounted) {
    return;
  }
  final name = await _promptName(
    context,
    title: L10n.current.watchNewNamedGroup(_categoryLabel(category)),
    hint: switch (category) {
      AssetType.marketIndex => L10n.current.watchNameHintIndex,
      AssetType.fund => L10n.current.watchNameHintFund,
      _ => L10n.current.watchNameHintStock,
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
    showAppNotice(context, L10n.current.watchCreateGroupFailed, success: false);
  }
}

String _categoryLabel(AssetType category) => switch (category) {
  AssetType.marketIndex => L10n.current.watchCategoryIndex,
  AssetType.fund => L10n.current.watchCategoryFund,
  _ => L10n.current.watchCategoryStock,
};

Future<AssetType?> _pickCategory(BuildContext context) {
  return showAppDialog<AssetType>(
    context: context,
    title: L10n.current.watchPickCategory,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final category in const <AssetType>[
          AssetType.stock,
          AssetType.marketIndex,
          AssetType.fund,
        ])
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(switch (category) {
              AssetType.marketIndex => Icons.query_stats_rounded,
              AssetType.fund => Icons.savings_outlined,
              _ => Icons.candlestick_chart_outlined,
            }),
            title: Text(_categoryLabel(category)),
            subtitle: Text(
              category == AssetType.stock
                  ? L10n.current.watchCategoryStockDesc
                  : category == AssetType.marketIndex
                  ? L10n.current.watchCategoryIndexDesc
                  : L10n.current.watchCategoryFundDesc,
            ),
            onTap: () =>
                Navigator.of(context, rootNavigator: true).pop(category),
          ),
      ],
    ),
  );
}

Future<void> _renameList(
  BuildContext context,
  WidgetRef ref,
  WatchlistSummary list,
) async {
  final name = await _promptName(
    context,
    title: L10n.current.watchRenameGroup,
    initial: list.displayName,
    hint: L10n.current.watchGroupNameHint,
  );
  if (name == null || !context.mounted) {
    return;
  }
  try {
    await ref.read(watchlistListsProvider.notifier).rename(list.id, name);
  } on Object {
    if (context.mounted) {
      showAppNotice(context, L10n.current.watchRenameFailed, success: false);
    }
  }
}

Future<void> _deleteList(
  BuildContext context,
  WidgetRef ref,
  WatchlistSummary list,
) async {
  final confirmed = await showAppConfirmDialog(
    context: context,
    title: L10n.current.watchDeleteConfirmTitle(list.displayName),
    message: list.count == 0
        ? L10n.current.watchDeleteEmptyGroup
        : L10n.current.watchDeleteGroupMessage(list.count),
    confirmLabel: L10n.current.commonDelete,
  );
  if (!confirmed || !context.mounted) {
    return;
  }
  try {
    await ref.read(watchlistListsProvider.notifier).delete(list.id);
  } on Object {
    if (context.mounted) {
      showAppNotice(
        context,
        L10n.current.watchDeleteGroupFailed,
        success: false,
      );
    }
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
    return AppDialog(
      title: L10n.current.watchSortGroups,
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
              title: Text(list.displayName),
              subtitle: Text(L10n.current.watchGroupItemCount(list.count)),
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
          child: Text(L10n.current.commonCancel),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(context)
                  .pop(<int>[for (final list in _lists) list.id]),
          child: Text(L10n.current.commonConfirm),
        ),
      ],
    );
  }
}
