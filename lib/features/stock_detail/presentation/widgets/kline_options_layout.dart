import 'package:flutter/material.dart';

import '../../../../l10n/l10n.dart';
import '../../../../shared/tokens/tokens.dart';

/// K 线图选项布局。
///
/// 中文宽屏保持一行两个；英文选项文案更长，改为每行一个。中文窄屏
/// （如 320dp）也改为每行一个，避免「周期范围 + 近1月」这类标签/取值换行。
class KlineOptionsLayout extends StatelessWidget {
  const KlineOptionsLayout({super.key, required this.fields});

  final List<Widget> fields;

  @override
  Widget build(BuildContext context) {
    final singleColumn = L10n.current.localeName.toLowerCase().startsWith('en');
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.sm;
        // 一行两个时每格至少要放得下 4 个汉字标签 + 取值框。
        const minFieldWidth = 132.0;
        final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.2;
        final useSingleColumn =
            singleColumn ||
            largeText ||
            constraints.maxWidth < minFieldWidth * 2 + gap;
        if (useSingleColumn) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < fields.length; i++) ...[
                if (i > 0) const SizedBox(height: gap),
                fields[i],
              ],
            ],
          );
        }
        final fieldWidth = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final field in fields)
              SizedBox(width: fieldWidth, child: field),
          ],
        );
      },
    );
  }
}
