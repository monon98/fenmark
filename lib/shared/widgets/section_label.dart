import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// 分组小标题：卡片 / 入口分组之间的轻量层级标签。
///
/// 排版权重取 [AppTextStyles.sectionLabel]（14 / w600），不弱于正文；
/// 上下留白由 [padding] 控制，默认与上一块留出较大间距、与下方条目留出小间距。
class SectionLabel extends StatelessWidget {
  const SectionLabel(
    this.text, {
    super.key,
    this.padding = const EdgeInsets.only(
      top: AppSpacing.lg,
      bottom: AppSpacing.xs,
    ),
  });

  final String text;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: padding,
      child: Text(
        text,
        style: AppTextStyles.sectionLabel.copyWith(
          color: palette.textSecondary,
        ),
      ),
    );
  }
}
