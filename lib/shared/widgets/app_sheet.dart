import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// 统一底部弹层（`docs/ui-design-spec.md` §5「弹层」）。
///
/// 全站弹层共用：面板色、顶部 `AppRadius.sheetTop` 圆角、拖拽条、键盘避让、
/// 最大高度 86%。业务代码不再各自 `showModalBottomSheet` 拼背景/圆角/高度，
/// 避免同一交互在不同页面形态不一致；正文的内边距与 SafeArea 由各弹层自己
/// 保留，避免统一组件与旧内边距叠加。
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool showDragHandle = true,
  double maxHeightFactor = 0.86,
  EdgeInsets padding = EdgeInsets.zero,
  bool useRootNavigator = false,
}) {
  final palette = AppPalette.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useRootNavigator: useRootNavigator,
    useSafeArea: true,
    showDragHandle: showDragHandle,
    backgroundColor: palette.panel,
    barrierColor: palette.overlay,
    shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheetTop),
    clipBehavior: Clip.antiAlias,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * maxHeightFactor,
    ),
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: Padding(padding: padding, child: builder(sheetContext)),
    ),
  );
}

/// 弹层标题行：左标题 18/w600，右侧可放关闭或辅助操作。
///
/// 标题必须大于正文（16）与列表主文本（14），避免弹层出现「标题比正文小」
/// 的层级倒挂（`docs/ui-design-spec.md` §2.6）。
class AppSheetTitle extends StatelessWidget {
  const AppSheetTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    subtitle!,
                    style: TextStyle(color: palette.muted, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
