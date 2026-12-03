import 'package:flutter/material.dart';

import '../../shared/tokens/tokens.dart';

/// 应用主题（Material 3 + 设计 Token）。
///
/// 所有主题差异只允许通过 [AppPalette] 表达（`docs/ui-design-spec.md` §2），
/// 组件层禁止再出现硬编码颜色 / 字体尺寸。
abstract final class AppTheme {
  static ThemeData dark() => _base(AppPalette.dark, Brightness.dark);

  static ThemeData light() => _base(AppPalette.light, Brightness.light);

  static ThemeData _base(AppPalette palette, Brightness brightness) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: palette.brand,
          brightness: brightness,
        ).copyWith(
          primary: palette.brand,
          onPrimary: brightness == Brightness.dark ? palette.bg : palette.panel,
          surface: palette.panel,
          onSurface: palette.text,
          outline: palette.line,
          error: palette.up,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.bg,
      extensions: <ThemeExtension<dynamic>>[palette],
      appBarTheme: AppBarTheme(
        backgroundColor: palette.bg,
        surfaceTintColor: palette.bg,
        foregroundColor: palette.text,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: palette.text,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.line,
        thickness: 1,
        space: 1,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: palette.brand),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: palette.panel2,
        contentTextStyle: TextStyle(color: palette.text),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSpacing.tapTarget),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.brand,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.panel,
        surfaceTintColor: palette.panel,
        indicatorColor: palette.brandSoft,
        elevation: 0,
        height: AppSpacing.navBar,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            color: states.contains(WidgetState.selected)
                ? palette.brand
                : palette.muted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? palette.brand
                : palette.muted,
          ),
        ),
      ),
    );
  }
}
