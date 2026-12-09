import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../features/settings/application/color_prefs.dart';
import '../features/settings/application/theme_accent_controller.dart';
import '../features/settings/application/theme_mode_controller.dart';
import '../shared/tokens/tokens.dart';
import 'router.dart';
import 'theme/app_theme.dart';

/// 应用根组件（`docs/architecture-spec.md` §4 入口层）。
class FinPulseApp extends ConsumerWidget {
  const FinPulseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 涨跌配色：只替换 palette 扩展里的 up/down，不重算整份主题。
    final inverted = ref.watch(riseFallInvertedProvider).valueOrNull ?? false;
    final accent = ref.watch(themeAccentProvider).valueOrNull ?? AppAccent.blue;
    ThemeData themeOf(ThemeData base, AppPalette palette) => base.copyWith(
      extensions: <ThemeExtension<dynamic>>[
        inverted ? palette.invertedRiseFall : palette,
      ],
    );
    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: themeOf(
        AppTheme.light(accent: accent),
        AppPalette.light.withAccent(accent),
      ),
      darkTheme: themeOf(
        AppTheme.dark(accent: accent),
        AppPalette.dark.withAccent(accent),
      ),
      // 外观由设置页的 ThemeModeController 决定；读取完成前跟随系统，
      // 避免首帧闪烁成浅色再跳暗色。
      themeMode: ref.watch(themeModeProvider).valueOrNull ?? ThemeMode.system,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
