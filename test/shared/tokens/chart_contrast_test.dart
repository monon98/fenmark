import 'dart:math' as math;

import 'package:fenmark/shared/tokens/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// WCAG 2.x 相对亮度与对比度。
double _luminance(Color color) {
  double channel(double c) =>
      c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(color.r) +
      0.7152 * channel(color.g) +
      0.0722 * channel(color.b);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// 图表三层对比度：轴标签（文本 AA 4.5）、网格（可感知 1.5，不抢序列）、
/// 序列与涨跌图形色（非文本 3.0）。
void _assertChartContrast(AppPalette palette, String theme) {
  for (final surface in <String, Color>{
    'panel': palette.panel,
    'bg': palette.bg,
  }.entries) {
    expect(
      _contrast(palette.muted, surface.value),
      greaterThanOrEqualTo(4.5),
      reason: '$theme 轴标签 muted 在 ${surface.key} 上需 ≥ 4.5',
    );
    expect(
      _contrast(palette.chartGrid, surface.value),
      greaterThanOrEqualTo(1.5),
      reason: '$theme 网格 chartGrid 在 ${surface.key} 上需 ≥ 1.5',
    );
  }
  expect(
    _contrast(palette.chartGrid, palette.panel),
    lessThan(_contrast(palette.muted, palette.panel)),
    reason: '$theme 网格应弱于轴标签，避免抢主序列',
  );
  for (var i = 0; i < palette.chartSeries.length; i++) {
    expect(
      _contrast(palette.chartSeries[i], palette.panel),
      greaterThanOrEqualTo(3.0),
      reason: '$theme 图表序列[$i] 在 panel 上需 ≥ 3.0',
    );
  }
  for (final entry in <String, Color>{
    'up': palette.up,
    'down': palette.down,
  }.entries) {
    expect(
      _contrast(entry.value, palette.panel),
      greaterThanOrEqualTo(3.0),
      reason: '$theme 涨跌图形色 ${entry.key} 在 panel 上需 ≥ 3.0',
    );
  }
}

void main() {
  test('浅色图表 token 对比度：轴标签/网格/序列', () {
    _assertChartContrast(AppPalette.light, '浅色');
  });

  test('深色图表 token 对比度：轴标签/网格/序列', () {
    _assertChartContrast(AppPalette.dark, '深色');
  });

  test('chartGrid 随主题切换', () {
    expect(AppPalette.light.chartGrid, isNot(AppPalette.dark.chartGrid));
  });
}
