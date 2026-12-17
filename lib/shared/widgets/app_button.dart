import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

import 'state_views.dart';

/// 按场景分三级，避免全站按钮同尺寸、主次不分。
///
/// - [AppButtonVariant.primary]：每屏/每卡最多一个主操作（提交/运行/确认），
///   表单底部可 [expanded] 通栏；
/// - [AppButtonVariant.secondary]：行内并列操作（导出/清空/翻页），宽随内容；
/// - [AppButtonVariant.text]：卡头 trailing 与行内跳转，最小视觉重量。
enum AppButtonVariant { primary, secondary, text }

class AppButton extends StatelessWidget {
  const AppButton(
    this.label, {
    super.key,
    this.onPressed,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.expanded = false,
    this.loading = false,
    this.tooltip,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonVariant variant;

  /// 是否撑满所在行（只建议用于表单底部主操作）。
  final bool expanded;
  final bool loading;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    // 按钮可能出现在宽度无界的位置（如 Row 的非 flex 子项），此时不能给
    // 文案套 Flexible；宽度有界时让英文长文案换行，避免窄屏 + 大字号溢出。
    final child = LayoutBuilder(
      builder: (context, constraints) {
        final labelText = Text(label, textAlign: TextAlign.center);
        return Row(
          mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading)
              AppSpinner(
                size: 16,
                color: variant == AppButtonVariant.primary
                    ? Theme.of(context).colorScheme.onPrimary
                    : null,
              )
            else if (icon != null)
              Icon(icon, size: variant == AppButtonVariant.text ? 16 : 18),
            if (icon != null || loading) const SizedBox(width: AppSpacing.xs),
            if (constraints.hasBoundedWidth)
              Flexible(child: labelText)
            else
              labelText,
          ],
        );
      },
    );

    final Widget button = switch (variant) {
      AppButtonVariant.primary => FilledButton(
        onPressed: enabled ? onPressed : null,
        child: child,
      ),
      AppButtonVariant.secondary => OutlinedButton(
        onPressed: enabled ? onPressed : null,
        child: child,
      ),
      AppButtonVariant.text => TextButton(
        onPressed: enabled ? onPressed : null,
        child: child,
      ),
    };

    final sized = expanded
        ? SizedBox(width: double.infinity, child: button)
        : button;
    if (tooltip == null) return sized;
    return Tooltip(message: tooltip!, child: sized);
  }
}

/// 换行排列的操作按钮组：每个按钮最多占容器可用宽度。
///
/// 直接放进 [Wrap] 的按钮拿到的是无界宽度，英文长文案不会换行，窄屏时
/// 会撑出父容器；先约束到容器宽再交给 [Wrap] 排布，单个按钮也能内部换行。
class AppButtonWrap extends StatelessWidget {
  const AppButtonWrap({
    super.key,
    required this.children,
    this.alignment = WrapAlignment.start,
    this.spacing = AppSpacing.sm,
    this.runSpacing = AppSpacing.sm,
    this.crossAxisAlignment = WrapCrossAlignment.center,
  });

  final List<Widget> children;
  final WrapAlignment alignment;
  final double spacing;
  final double runSpacing;
  final WrapCrossAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : double.infinity;
        return Wrap(
          alignment: alignment,
          spacing: spacing,
          runSpacing: runSpacing,
          crossAxisAlignment: crossAxisAlignment,
          children: [
            for (final child in children)
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: child,
              ),
          ],
        );
      },
    );
  }
}
