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

void _assertAA(AppPalette palette) {
  final textTokens = <String, Color>{
    'upText': palette.upText,
    'downText': palette.downText,
    'warningText': palette.warningText,
    'infoText': palette.infoText,
    'dangerText': palette.dangerText,
  };
  for (final entry in textTokens.entries) {
    expect(
      _contrast(entry.value, palette.panel),
      greaterThanOrEqualTo(4.5),
      reason: '${entry.key} 在 panel 上需 ≥ 4.5',
    );
    expect(
      _contrast(entry.value, palette.bg),
      greaterThanOrEqualTo(4.5),
      reason: '${entry.key} 在 bg 上需 ≥ 4.5',
    );
  }
  for (final entry in <String, Color>{
    'up': palette.up,
    'down': palette.down,
  }.entries) {
    expect(
      _contrast(entry.value, palette.panel),
      greaterThanOrEqualTo(3.0),
      reason: '${entry.key} 作为图形色在 panel 上需 ≥ 3.0',
    );
  }
  expect(
    _contrast(palette.brand, palette.panel),
    greaterThanOrEqualTo(4.5),
    reason: 'brand 在 panel 上需 ≥ 4.5',
  );
  expect(
    _contrast(palette.brand, palette.brandSoft),
    greaterThanOrEqualTo(4.5),
    reason: 'brand 在 brandSoft 上需 ≥ 4.5',
  );
}

void main() {
  test('浅色语义色达到 WCAG AA', () => _assertAA(AppPalette.light));

  test('深色语义色达到 WCAG AA', () => _assertAA(AppPalette.dark));

  test('riseFallText 使用文字变体，riseFall 保留图形色', () {
    final palette = AppPalette.light;
    expect(palette.riseFallText(1), palette.upText);
    expect(palette.riseFallText(-1), palette.downText);
    expect(palette.riseFallText(0), palette.flat);
    expect(palette.riseFall(1), palette.up);
    expect(palette.riseFall(-1), palette.down);
  });
}
