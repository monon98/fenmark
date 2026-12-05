import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// 弹窗选项的一项。
class OptionItem<T> {
  const OptionItem({required this.value, required this.label, this.hint});

  final T value;
  final String label;

  /// 可选的补充说明（第二行小字）。
  final String? hint;
}

/// 统一的选择弹窗：底部弹出，单选项 + 勾选。
///
/// 设计约定：设置页、K 线筛选等「选项型」选择一律走弹窗，不再用按钮组，
/// 避免同类控件在不同页面形态不一致（`docs/ui-design-spec.md` 交互约定）。
Future<T?> showOptionSheet<T>({
  required BuildContext context,
  required String title,
  required List<OptionItem<T>> items,
  required T? selected,
}) {
  final palette = AppPalette.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: palette.panel,
    shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheetTop),
    builder: (sheetContext) {
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.sm),
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.line,
                    borderRadius: AppRadius.pillAll,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.md,
                  AppSpacing.page,
                  AppSpacing.xs,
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
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  children: [
                    for (final item in items)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.page,
                        ),
                        title: Text(
                          item.label,
                          style: TextStyle(
                            color: item.value == selected
                                ? palette.brand
                                : palette.text,
                            fontSize: 14,
                          ),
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
                        onTap: () => Navigator.of(sheetContext).pop(item.value),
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
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        decoration: BoxDecoration(
          color: palette.panel2,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: palette.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: TextStyle(color: palette.muted, fontSize: 11)),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                valueLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: enabled ? palette.text : palette.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Icon(Icons.expand_more_rounded, size: 16, color: palette.muted),
          ],
        ),
      ),
    );
  }
}
