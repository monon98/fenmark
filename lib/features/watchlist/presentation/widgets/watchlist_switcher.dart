import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/data/watchlist_repository.dart';
import '../../../../core/models/instrument.dart';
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
      tooltip: '管理分组',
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
            const AppSheetTitle(title: '管理分组'),
            ListTile(
              leading: const Icon(Icons.add_rounded),
              title: const Text('新建分组'),
              onTap: () => Navigator.of(sheetContext).pop('create'),
            ),
            ListTile(
              leading: const Icon(Icons.swap_vert_rounded),
              title: const Text('排序分组'),
              enabled: lists.length >= 2,
              onTap: () => Navigator.of(sheetContext).pop('reorder'),
            ),
            if (current != null)
              ListTile(
                leading: const Icon(Icons.edit_rounded),
                title: Text('重命名「${current.name}」'),
                onTap: () => Navigator.of(sheetContext).pop('rename'),
              ),
            if (current != null)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded),
                title: Text('删除「${current.name}」'),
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
            AppSheetTitle(title: list.name, subtitle: '${list.count} 只自选'),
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
    showAppNotice(context, '操作失败，请重试', success: false);
  }
}

/// 打开分组排序弹窗：拖动行、确定后按新顺序落库。
Future<void> _reorder(BuildContext context, WidgetRef ref) async {
  final lists = <WatchlistSummary>[
    ...?ref.read(watchlistListsProvider).valueOrNull?.lists,
  ];
  if (lists.length < 2) {
    showAppNotice(context, '至少两个分组才能排序');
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
    showAppNotice(context, '排序保存失败，请重试', success: false);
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
    showAppNotice(context, '新建分组失败，请重试', success: false);
  }
}

String _categoryLabel(AssetType category) => switch (category) {
  AssetType.marketIndex => '指数',
  AssetType.fund => '基金',
  _ => 'A 股',
};

Future<AssetType?> _pickCategory(BuildContext context) {
  return showAppDialog<AssetType>(
    context: context,
    title: '选择分组类别',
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
                  ? 'A 股个股'
                  : category == AssetType.marketIndex
                  ? '大盘 / 行业指数'
                  : '场内 / 场外基金',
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
  final name = await _promptName(context, title: '重命名分组', initial: list.name);
  if (name == null || !context.mounted) {
    return;
  }
  try {
    await ref.read(watchlistListsProvider.notifier).rename(list.id, name);
  } on Object {
    if (context.mounted) {
      showAppNotice(context, '重命名失败，请重试', success: false);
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
    title: '删除「${list.name}」？',
    message: list.count == 0
        ? '该分组下没有自选股。'
        : '分组内的 ${list.count} 只自选会一并删除，行情缓存不受影响。',
    confirmLabel: '删除',
  );
  if (!confirmed || !context.mounted) {
    return;
  }
  try {
    await ref.read(watchlistListsProvider.notifier).delete(list.id);
  } on Object {
    if (context.mounted) {
      showAppNotice(context, '删除失败，请重试', success: false);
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
      title: '排序分组',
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
