import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// 页面级 TabBar 统一封装（`docs/ui-design-spec.md` §7 / §8）。
///
/// 规则：
/// - ≤4 项：等分铺满；
/// - 5–6 项：铺满并收紧左右内边距（`AppSpacing` Token），320 宽不溢出；
/// - >6 项：左对齐、可横向滚动。
///
/// 标签用 [Text] + 自动缩字号（[FittedBox]）保证不出现省略号；调用方仍应把
/// 文案控制在 6 个汉字以内。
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

  @override
  Widget build(BuildContext context) {
    final count = labels.length;
    final dense = count >= 5 && count <= 6;
    final scrollable = count > 6;
    return TabBar(
      controller: controller,
      onTap: onTap,
      isScrollable: scrollable,
      tabAlignment: scrollable ? TabAlignment.start : TabAlignment.fill,
      padding: dense
          ? const EdgeInsets.symmetric(horizontal: AppSpacing.sm)
          : null,
      labelPadding: dense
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
  }
}
