import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// 页面级 TabBar 统一封装（`docs/ui-design-spec.md` §7 / §8）。
///
/// 规则：
/// - ≤4 项：等分铺满；
/// - 5–6 项：铺满并收紧左右内边距（`AppSpacing` Token），320 宽不溢出；
/// - >6 项或等分后标签需要压缩超过 15%（英文常见）：左对齐、可横向滚动。
///
/// 仅允许在紧凑等分时用 [FittedBox] 轻微缩小（最多 15%）；超出的情况改为
/// 可滚动，不再依赖无限缩小字号来塞进固定 Tab。
class AppTabBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTabBar({
    super.key,
    required this.labels,
    this.controller,
    this.onTap,
  });

  final List<String> labels;
  final TabController? controller;
  final ValueChanged<int>? onTap;

  /// 与默认 [TabBar] 一致：标签高度 46 + 指示条 2。
  @override
  Size get preferredSize => const Size.fromHeight(48);

  /// 等分时允许的最大缩小比例；再小就改用横向滚动。
  static const _minFitScale = 0.85;

  double _measureLabel(BuildContext context, String label) {
    final theme = Theme.of(context);
    final baseStyle =
        theme.tabBarTheme.labelStyle ??
        theme.textTheme.titleSmall ??
        const TextStyle(fontSize: 15);
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: baseStyle.copyWith(fontWeight: FontWeight.w600),
      ),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final count = labels.length;
    final dense = count >= 5 && count <= 6;
    return LayoutBuilder(
      builder: (context, constraints) {
        var scrollable = count > 6 || !constraints.hasBoundedWidth;
        if (!scrollable) {
          final outerPadding = dense ? AppSpacing.sm : 0.0;
          final labelPadding = dense ? AppSpacing.xs : AppSpacing.lg;
          final perTab = (constraints.maxWidth - outerPadding * 2) / count;
          final contentWidth = perTab - labelPadding * 2;
          for (final label in labels) {
            if (contentWidth <= 0 ||
                _measureLabel(context, label) > contentWidth / _minFitScale) {
              scrollable = true;
              break;
            }
          }
        }
        return TabBar(
          controller: controller,
          onTap: onTap,
          isScrollable: scrollable,
          tabAlignment: scrollable ? TabAlignment.start : TabAlignment.fill,
          padding: scrollable
              ? EdgeInsets.zero
              : dense
              ? const EdgeInsets.symmetric(horizontal: AppSpacing.sm)
              : null,
          labelPadding: scrollable
              ? const EdgeInsets.symmetric(horizontal: AppSpacing.md)
              : dense
              ? const EdgeInsets.symmetric(horizontal: AppSpacing.xs)
              : null,
          tabs: [
            for (final label in labels)
              Tab(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label, maxLines: 1, softWrap: false),
                ),
              ),
          ],
        );
      },
    );
  }
}
