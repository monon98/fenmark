import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// 全 App 统一的筛选/切换胶囊按钮。
///
/// 资讯频道、热门栏目、K 线周期等「一排可选标签」都用它，保证高度、圆角、
/// 选中文案与描边一致（避免一部分 ChoiceChip、一部分自绘 InkWell）。
class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.fontSize = 12,
    this.horizontalPadding = AppSpacing.md,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double fontSize;

  /// 水平内边距；等宽排布（两端对齐）时可收窄，避免窄屏文字换行。
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final selectedForeground = Theme.of(context).colorScheme.onPrimary;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillAll,
      child: AnimatedContainer(
        duration: AppMotion.short,
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: 5,
        ),
        decoration: BoxDecoration(
          color: selected ? palette.brand : palette.panel2,
          borderRadius: AppRadius.pillAll,
          border: Border.all(color: selected ? palette.brand : palette.line),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: fontSize,
            height: 1.2,
            color: selected ? selectedForeground : palette.textSecondary,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}
