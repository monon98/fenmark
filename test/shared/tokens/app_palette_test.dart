import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/shared/tokens/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('主题色：只替换品牌色，涨跌与图表色保持不变', () {
    final palette = AppPalette.light.withAccent(AppAccent.teal);
    expect(palette.brand, AppAccent.teal.seed);
    expect(palette.brandSoft, isNot(AppPalette.light.brandSoft));
    expect(palette.up, AppPalette.light.up);
    expect(palette.down, AppPalette.light.down);
    expect(palette.chartSeries, AppPalette.light.chartSeries);
    expect(
      AppPalette.dark.withAccent(AppAccent.rose).brand,
      AppAccent.rose.seed,
    );
  });

  test('主题色：未知持久化值回落金融蓝', () {
    expect(AppAccent.fromWire(null), AppAccent.blue);
    expect(AppAccent.fromWire('pink'), AppAccent.blue);
    expect(AppAccent.fromWire('violet'), AppAccent.violet);
  });

  test('主题色：浅色底随面板与品牌色混合，深浅色不一致', () {
    expect(
      AppPalette.dark.withAccent(AppAccent.teal).brandSoft,
      isNot(AppPalette.light.withAccent(AppAccent.teal).brandSoft),
    );
  });

  testWidgets('主题：AppTheme 注入主题色后品牌色可读', (tester) async {
    AppPalette? captured;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(accent: AppAccent.amber),
        home: Builder(
          builder: (context) {
            captured = AppPalette.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(captured!.brand, AppAccent.amber.seed);
  });
}
