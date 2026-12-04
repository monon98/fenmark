import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/instrument.dart';
import '../../../../shared/tokens/tokens.dart';
import '../../application/watchlist_providers.dart';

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
    final color = isAdded ? palette.warning : palette.textSecondary;

    final Widget icon = busy
        ? SizedBox(
            width: AppSpacing.lg,
            height: AppSpacing.lg,
            child: CircularProgressIndicator(strokeWidth: 2, color: color),
          )
        : Icon(
            isAdded ? Icons.star_rounded : Icons.star_border_rounded,
            color: color,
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
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      style: TextButton.styleFrom(foregroundColor: color),
    );
  }

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    bool isAdded,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final pending = ref.read(_togglePendingProvider(thscode).notifier);
    pending.state = true;
    try {
      final controller = ref.read(watchlistControllerProvider.notifier);
      if (isAdded) {
        await controller.remove(thscode);
      } else {
        await controller.add(thscode, name: name, category: assetType);
      }
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(isAdded ? '已移出自选' : '已加入自选')));
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('操作失败，请稍后重试')));
    } finally {
      try {
        pending.state = false;
      } catch (_) {
        // 页面已销毁，provider 已释放，无需复位。
      }
    }
  }
}
