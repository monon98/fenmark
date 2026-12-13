import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// 弹窗选项的一项。
class OptionItem<T> {
  const OptionItem({
    required this.value,
    required this.label,
    this.hint,
    this.color,
  });

  final T value;
  final String label;

  /// 可选的色块（主题色等选项用于预览）。
  final Color? color;

  /// 可选的补充说明（第二行小字）。
  final String? hint;
}

/// 统一的选择弹窗：**屏幕居中的对话框**，单选项 + 勾选。
///
/// 设计约定：设置页、K 线筛选等「选项型」选择一律走居中弹框，不再用按钮组，
/// 避免同类控件在不同页面形态不一致（`docs/ui-design-spec.md` 交互约定）。
Future<T?> showOptionSheet<T>({
  required BuildContext context,
  required String title,
  required List<OptionItem<T>> items,
  required T? selected,
}) {
  return showDialog<T>(
    context: context,
    builder: (dialogContext) {
      final palette = AppPalette.of(dialogContext);
      return Dialog(
        backgroundColor: palette.panel,
        insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 340,
            maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.md,
                  AppSpacing.page,
                  AppSpacing.sm,
                ),
                child: Text(
                  title,
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Divider(height: 1, color: palette.line),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  children: [
                    for (final item in items)
                      ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.page,
                        ),
                        title: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (item.color != null) ...[
                              Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: item.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Text(
                                item.label,
                                style: TextStyle(
                                  color: item.value == selected
                                      ? palette.brand
                                      : palette.text,
                                  fontSize: 14,
                                  fontWeight: item.value == selected
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: item.hint == null
                            ? null
                            : Text(
                                item.hint!,
                                style: TextStyle(
                                  color: palette.muted,
                                  fontSize: 12,
                                ),
                              ),
                        trailing: item.value == selected
                            ? Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: palette.brand,
                              )
                            : null,
                        onTap: () =>
                            Navigator.of(dialogContext).pop(item.value),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// 「标签 + 当前值 + 下拉箭头」的字段按钮：点击打开 [showOptionSheet]。
class OptionField<T> extends StatelessWidget {
  const OptionField({
    super.key,
    required this.label,
    required this.valueLabel,
    required this.items,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
  });

  final String label;
  final String valueLabel;
  final List<OptionItem<T>> items;
  final T? selected;
  final ValueChanged<T> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final labelText = Text(
      label,
      style: TextStyle(color: palette.textSecondary, fontSize: 13),
    );
    final valueBox = Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: palette.panel2,
        borderRadius: AppRadius.mdAll,
        border: Border.all(
          color: enabled ? palette.line : palette.line.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              valueLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: enabled ? palette.text : palette.muted,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 2),
          Icon(Icons.expand_more_rounded, size: 16, color: palette.muted),
        ],
      ),
    );
    return InkWell(
      borderRadius: AppRadius.mdAll,
      onTap: enabled
          ? () async {
              final picked = await showOptionSheet<T>(
                context: context,
                title: label,
                items: items,
                selected: selected,
              );
              if (picked != null) {
                onChanged(picked);
              }
            }
          : null,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // 窄格（详情页 4 列选项）自动改为上下布局，宽行保持左右布局。
          if (constraints.maxWidth < 150) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(alignment: Alignment.centerLeft, child: labelText),
                const SizedBox(height: 2),
                valueBox,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: labelText),
              const SizedBox(width: AppSpacing.sm),
              valueBox,
            ],
          );
        },
      ),
    );
  }
}
