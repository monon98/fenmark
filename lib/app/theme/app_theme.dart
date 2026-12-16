import 'package:flutter/material.dart';

import '../../shared/tokens/tokens.dart';

/// 应用主题（Material 3 + 设计 Token）。
///
/// 所有主题差异只允许通过 [AppPalette] 表达（`docs/ui-design-spec.md` §2），
/// 组件层禁止再出现硬编码颜色 / 字体尺寸。
abstract final class AppTheme {
  static ThemeData dark({AppAccent accent = AppAccent.blue}) =>
      _base(AppPalette.dark.withAccent(accent), Brightness.dark);

  static ThemeData light({AppAccent accent = AppAccent.blue}) =>
      _base(AppPalette.light.withAccent(accent), Brightness.light);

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
          error: palette.upText,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.bg,
      extensions: <ThemeExtension<dynamic>>[palette],
      tabBarTheme: TabBarThemeData(
        indicatorSize: TabBarIndicatorSize.label,
        indicatorColor: palette.brand,
        labelColor: palette.text,
        unselectedLabelColor: palette.muted,
        labelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontSize: 15),
        dividerColor: palette.line,
        dividerHeight: 1,
      ),
      appBarTheme: AppBarTheme(
        toolbarHeight: AppLayout.appBarHeight,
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
      // 按钮按场景分三级（见 AppButton）：主 44 高、次 40、轻 32，宽随内容；
      // 需要通栏时由页面显式使用 AppButton(expanded: true)。
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 44),
          tapTargetSize: MaterialTapTargetSize.padded,
          visualDensity: VisualDensity.standard,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 40),
          tapTargetSize: MaterialTapTargetSize.padded,
          visualDensity: VisualDensity.standard,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          foregroundColor: palette.text,
          side: BorderSide(color: palette.line),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.brand,
          minimumSize: const Size(0, 32),
          tapTargetSize: MaterialTapTargetSize.padded,
          visualDensity: VisualDensity.standard,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.panel,
        surfaceTintColor: palette.panel,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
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
