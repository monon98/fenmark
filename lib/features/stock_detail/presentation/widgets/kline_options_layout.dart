import 'package:flutter/material.dart';

import '../../../../l10n/l10n.dart';
import '../../../../shared/tokens/tokens.dart';

/// K 线图选项布局。
///
/// 中文宽屏保持一行两个；英文选项文案更长，改为每行一个，避免标签和取值
/// 在窄屏或大字号下互相挤压。
class KlineOptionsLayout extends StatelessWidget {
  const KlineOptionsLayout({super.key, required this.fields});

  final List<Widget> fields;

  @override
  Widget build(BuildContext context) {
    final singleColumn = L10n.current.localeName.toLowerCase().startsWith('en');
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.sm;
        if (singleColumn) {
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
