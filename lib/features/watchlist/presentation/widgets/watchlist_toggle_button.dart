import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/data/watchlist_repository.dart';
import '../../../../core/models/instrument.dart';
import '../../../../shared/tokens/tokens.dart';
import '../../../../shared/widgets/name_input_dialog.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../../shared/widgets/top_toast.dart';
import '../../application/watchlist_providers.dart';
import '../../../../shared/widgets/app_sheet.dart';

/// 当前标的的操作中标记（防止连点 / 重复请求）。
final _togglePendingProvider = StateProvider.autoDispose.family<bool, String>(
  (ref, thscode) => false,
);

/// 自选星标按钮：已加 → 实心星（点击移除）；未加 → 描边星（点击加入）。
///
/// 详情页直接复用；[compact] 为 `true` 时只渲染图标按钮（AppBar / 卡片角落）。
class WatchlistToggleButton extends ConsumerWidget {
  const WatchlistToggleButton({
    super.key,
    required this.thscode,
    this.name,
    this.compact = false,
    this.assetType = AssetType.stock,
  });

  final String thscode;

  /// 加入时的名称提示（乐观展示用，真实名称仍以接口解析为准）。
  final String? name;

  /// 是否只显示图标。
  final bool compact;

  /// 标的类别：决定加入哪个类别的分组（A 股 / 指数 / 基金）。
  final AssetType assetType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final containsAsync = ref.watch(watchlistContainsProvider(thscode));
    final pending = ref.watch(_togglePendingProvider(thscode));
    final isAdded = containsAsync.valueOrNull ?? false;
    // 首次加载时才用进度占位；已有值时的重建不打断图标，避免刷新闪烁。
    final busy =
        pending || (containsAsync.isLoading && !containsAsync.hasValue);
    // 星标是图形色；文字必须用 warningText 才达到 AA 对比度。
    final iconColor = isAdded ? palette.warning : palette.textSecondary;
    final labelColor = isAdded ? palette.warningText : palette.textSecondary;

    final Widget icon = busy
        ? AppSpinner(size: AppSpacing.lg, color: iconColor)
        : Icon(
            isAdded ? Icons.star_rounded : Icons.star_border_rounded,
            color: iconColor,
            size: AppSpacing.xl,
          );

    if (compact) {
      return IconButton(
        tooltip: isAdded ? '移出自选' : '加入自选',
        onPressed: busy ? null : () => _toggle(context, ref, isAdded),
        icon: icon,
      );
    }

    return TextButton.icon(
      onPressed: busy ? null : () => _toggle(context, ref, isAdded),
      icon: icon,
      label: Text(
        isAdded ? '已自选' : '加入自选',
        style: TextStyle(
          color: labelColor,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      style: TextButton.styleFrom(foregroundColor: labelColor),
    );
  }

  /// 加入自选前先选分组：同类别分组列表 → 选择 / 新建；无分组时自动建默认组。
  ///
  /// 返回是否真正加入（用户取消分组选择时为 `false`，不提示「已加入」）。
  Future<bool> _pickGroupAndAdd(BuildContext context, WidgetRef ref) async {
    final lists =
        ref.read(watchlistListsProvider).valueOrNull?.lists ??
        const <WatchlistSummary>[];
    final groups = lists
        .where((list) => list.category == assetType)
        .toList(growable: false);
    int? listId;

    if (groups.isEmpty) {
      final create = await showAppSheet<bool>(
        context: context,
        builder: (sheetContext) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.xs,
                  AppSpacing.page,
                  0,
                ),
                child: AppSheetTitle(
                  title: '加入自选',
                  subtitle: '还没有「${assetType.label}」分组，将自动创建并加入。',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.create_new_folder_rounded),
                title: Text('创建「${assetType.label}」分组并加入'),
                onTap: () => Navigator.of(sheetContext).pop(true),
              ),
              ListTile(
                title: const Text('取消'),
                onTap: () => Navigator.of(sheetContext).pop(false),
              ),
            ],
          ),
        ),
      );
      if (create != true) {
        return false;
      }
    } else {
      final choice = await showAppSheet<Object>(
        context: context,
        builder: (sheetContext) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.xs,
                  AppSpacing.page,
                  0,
                ),
                child: AppSheetTitle(title: '加入「${assetType.label}」分组'),
              ),
              for (final group in groups)
                ListTile(
                  leading: const Icon(Icons.folder_outlined),
                  title: Text(group.name),
                  trailing: Text('${group.count} 只'),
                  onTap: () => Navigator.of(sheetContext).pop(group.id),
                ),
              ListTile(
                leading: const Icon(Icons.create_new_folder_outlined),
                title: const Text('新建分组…'),
                onTap: () => Navigator.of(sheetContext).pop('new'),
              ),
            ],
          ),
        ),
      );
      if (choice == null) {
        return false;
      }
      if (choice is int) {
        listId = choice;
      } else if (choice == 'new') {
        if (!context.mounted) {
          return false;
        }
        final created = await showNameInputDialog(
          context,
          title: '新建分组',
          hint: '分组名称',
        );
        if (created == null || created.isEmpty) {
          return false;
        }
        listId = await ref
            .read(watchlistListsProvider.notifier)
            .create(created, category: assetType);
      }
    }

    await ref
        .read(watchlistControllerProvider.notifier)
        .add(thscode, name: name, category: assetType, listId: listId);
    return true;
  }

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    bool isAdded,
  ) async {
    final pending = ref.read(_togglePendingProvider(thscode).notifier);
    pending.state = true;
    try {
      final controller = ref.read(watchlistControllerProvider.notifier);
      if (isAdded) {
        await controller.remove(thscode);
      } else {
        final added = await _pickGroupAndAdd(context, ref);
        if (!added) {
          return;
        }
      }
      // 分组计数来自 watchlistListsProvider，加入后必须失效，回到自选页才是新数量。
      ref.invalidate(watchlistListsProvider);
      if (context.mounted) {
        showTopToast(context, isAdded ? '已移出自选' : '已加入自选');
      }
    } catch (_) {
      if (context.mounted) {
        showTopToast(
          context,
          '操作失败，请稍后重试',
          icon: Icons.error_outline_rounded,
          success: false,
        );
      }
    } finally {
      try {
        pending.state = false;
      } catch (_) {
        // 页面已销毁，provider 已释放，无需复位。
      }
    }
  }
}
