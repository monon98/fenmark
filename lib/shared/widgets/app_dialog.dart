import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../tokens/tokens.dart';

import 'app_button.dart';

/// 统一对话框外框（`docs/ui-design-spec.md` §5「弹窗」）。
///
/// 所有业务弹窗共用：面板色、`AppRadius.lg` 圆角、最大宽 340、最大高 70%、
/// 标题 16/w600、内容可滚动、底部操作右对齐。业务代码不再自己拼 `Dialog` /
/// `AlertDialog`，避免圆角、内边距、字号各写一套。
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    this.subtitle,
    required this.content,
    this.actions = const <Widget>[],
  });

  final String title;
  final String? subtitle;
  final Widget content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final size = MediaQuery.sizeOf(context);
    return Dialog(
      backgroundColor: palette.panel,
      surfaceTintColor: palette.panel,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xxxl,
        vertical: AppSpacing.xl,
      ),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 340,
          maxHeight: size.height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.xl,
                AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.section.copyWith(color: palette.text),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      subtitle!,
                      style: AppTextStyles.caption.copyWith(
                        color: palette.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  0,
                  AppSpacing.xl,
                  AppSpacing.xl,
                ),
                child: content,
              ),
            ),
            if (actions.isNotEmpty) ...[
              Divider(height: 1, color: palette.line),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.md,
                  AppSpacing.xl,
                  AppSpacing.lg,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) const SizedBox(width: AppSpacing.sm),
                      actions[i],
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 打开统一样式对话框；返回 `null` 表示被系统关闭/点遮罩。
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required String title,
  String? subtitle,
  required Widget content,
  List<Widget> actions = const <Widget>[],
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (dialogContext) => AppDialog(
      title: title,
      subtitle: subtitle,
      content: content,
      actions: actions,
    ),
  );
}

/// 确认弹窗：取消在左、确认在右，默认返回 `false`（点遮罩/返回键）。
///
/// 删除、清空、重置这类破坏性操作统一使用；主按钮沿用品牌色，破坏性语义由
/// 文案表达，避免再出现各页面自绘的红色按钮。
Future<bool> showAppConfirmDialog({
  required BuildContext context,
  required String title,
  String? message,
  String? confirmLabel,
  String? cancelLabel,
  bool danger = false,
}) async {
  final resolvedConfirmLabel = confirmLabel ?? L10n.current.commonConfirm;
  final resolvedCancelLabel = cancelLabel ?? L10n.current.commonCancel;
  final confirmed = await showAppDialog<bool>(
    context: context,
    title: title,
    content: message == null
        ? const SizedBox.shrink()
        : Builder(
            builder: (dialogContext) => Text(
              message,
              style: AppTextStyles.body.copyWith(
                color: AppPalette.of(dialogContext).textSecondary,
                height: 1.5,
              ),
            ),
          ),
    actions: [
      AppButton(
        resolvedCancelLabel,
        variant: AppButtonVariant.secondary,
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      AppButton(
        resolvedConfirmLabel,
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
      ),
    ],
  );
  return confirmed ?? false;
}
