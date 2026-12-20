import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/shared/tokens/tokens.dart';
import 'package:fenmark/shared/widgets/app_filter_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final entry in <String, ThemeData>{
    '浅色': AppTheme.light(),
    '深色': AppTheme.dark(),
  }.entries) {
    testWidgets('AppFilterChip ${entry.key}选中态实心品牌底、文字使用 onPrimary', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: entry.value,
          home: Scaffold(
            body: Center(
              child: AppFilterChip(
                label: '全部',
                selected: true,
                onTap: () => taps++,
              ),
            ),
          ),
        ),
      );
      final chip = find.byType(AppFilterChip);
      final palette = AppPalette.of(tester.element(chip));
      final container = tester.widget<AnimatedContainer>(
        find.descendant(of: chip, matching: find.byType(AnimatedContainer)),
      );
      final decoration = container.decoration! as BoxDecoration;
      expect(decoration.color, palette.brand);
      expect(decoration.color, isNot(palette.brandSoft));

      final label = tester.widget<Text>(find.text('全部'));
      expect(label.style?.color, entry.value.colorScheme.onPrimary);
      expect(label.style?.fontWeight, FontWeight.w600);

      await tester.tap(chip);
      expect(taps, 1);
    });
  }

  testWidgets('AppFilterChip 未选中态保持次级面板底与次文本色', (tester) async {
    final theme = AppTheme.light();
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Center(
            child: AppFilterChip(label: '自选', selected: false, onTap: () {}),
          ),
        ),
      ),
    );
    final palette = AppPalette.of(tester.element(find.byType(AppFilterChip)));
    final decoration =
        tester
                .widget<AnimatedContainer>(find.byType(AnimatedContainer))
                .decoration!
            as BoxDecoration;
    expect(decoration.color, palette.panel2);
    expect(
      tester.widget<Text>(find.text('自选')).style?.color,
      palette.textSecondary,
    );
  });
}
