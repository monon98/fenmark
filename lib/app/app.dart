import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../features/settings/application/theme_mode_controller.dart';
import 'router.dart';
import 'theme/app_theme.dart';

/// 应用根组件（`docs/architecture-spec.md` §4 入口层）。
class FinPulseApp extends ConsumerWidget {
  const FinPulseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      // 外观由设置页的 ThemeModeController 决定；读取完成前跟随系统，
      // 避免首帧闪烁成浅色再跳暗色。
      themeMode: ref.watch(themeModeProvider).valueOrNull ?? ThemeMode.system,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
