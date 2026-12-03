import 'dart:math' as math;

import 'package:fin_pulse/shared/tokens/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 主题走查里唯一能自动化的一环：WCAG 对比度。
///
/// 阈值取 WCAG 2.1：正文 4.5:1、大号/加粗 3:1、主文本 7:1（AAA）。
/// 涨跌/警告/信息色主要出现在 >=16px 加粗价格上，按 3:1 断言；
/// 弱化文本（时间戳、占位）出现频率高且字号常为 12px，按 4.5:1 断言。
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  final themes = {'浅色': AppPalette.light, '深色': AppPalette.dark};

  for (final entry in themes.entries) {
    final name = entry.key;
    final p = entry.value;
    final surfaces = {'背景': p.bg, '卡片': p.panel, '次级面板': p.panel2};

    for (final surface in surfaces.entries) {
      final where = '$name / ${surface.key}';

      test('$where：主文本 >= 7:1', () {
        expect(contrast(p.text, surface.value), greaterThanOrEqualTo(7.0));
      });

      test('$where：次文本 >= 4.5:1', () {
        expect(
          contrast(p.textSecondary, surface.value),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('$where：弱化文本 >= 4.5:1', () {
        expect(contrast(p.muted, surface.value), greaterThanOrEqualTo(4.5));
      });
    }

    test('$name / 卡片：涨跌与提示色 >= 3:1', () {
      for (final color in [p.up, p.down, p.flat, p.warning, p.info]) {
        expect(
          contrast(color, p.panel),
          greaterThanOrEqualTo(3.0),
          reason: '$color 在卡片上对比度不足',
        );
      }
    });
  }
}
