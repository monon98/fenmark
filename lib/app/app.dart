import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/settings/application/app_language_controller.dart';
import '../features/settings/application/color_prefs.dart';
import '../features/settings/application/theme_accent_controller.dart';
import '../features/settings/application/theme_mode_controller.dart';
import '../features/settings/presentation/app_update_panel.dart';
import '../l10n/app_language.dart';
import '../l10n/l10n.dart';
import '../shared/tokens/tokens.dart';
import 'router.dart';
import 'theme/app_theme.dart';

/// 应用根组件（`docs/architecture-spec.md` §4 入口层）。
class FenmarkApp extends ConsumerStatefulWidget {
  const FenmarkApp({super.key});

  @override
  ConsumerState<FenmarkApp> createState() => _FenmarkAppState();
}

class _FenmarkAppState extends ConsumerState<FenmarkApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 「跟随系统」时系统语言变化需要重新解析 Locale。
  @override
  void didChangeLocales(List<Locale>? locales) {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final language =
        ref.watch(appLanguageProvider).valueOrNull ?? AppLanguage.system;
    final locale = language.resolve(
      WidgetsBinding.instance.platformDispatcher.locale,
    );
    L10n.use(locale);
    // 涨跌配色：只替换 palette 扩展里的 up/down，不重算整份主题。
    final inverted = ref.watch(riseFallInvertedProvider).valueOrNull ?? false;
    final accent = ref.watch(themeAccentProvider).valueOrNull ?? AppAccent.blue;
    ThemeData themeOf(ThemeData base, AppPalette palette) => base.copyWith(
      extensions: <ThemeExtension<dynamic>>[
        inverted ? palette.invertedRiseFall : palette,
      ],
    );
    return MaterialApp.router(
      onGenerateTitle: (context) => L10n.current.appName,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) => AppUpdateStartup(
        child: KeyedSubtree(key: ValueKey(locale), child: child!),
      ),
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
