import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../data/settings_store.dart';

/// 外观主题模式（`app_settings.theme_mode`：system / light / dark）。
///
/// 语义：默认跟随系统；写入发生在用户显式选择时，写库失败要回滚并提示，
/// 不能让「看起来切了、重启又变回去」。
class ThemeModeController extends AsyncNotifier<ThemeMode> {
  @override
  Future<ThemeMode> build() async {
    final store = SettingsStore(ref.watch(appDatabaseProvider));
    final raw = await store.readString(SettingsStore.themeModeKey);
    return _parse(raw);
  }

  /// 切换主题：先更新 UI，写库失败时回滚并抛出，由调用方提示。
  Future<void> setMode(ThemeMode mode) async {
    final store = SettingsStore(ref.read(appDatabaseProvider));
    final previous = state.valueOrNull ?? ThemeMode.system;
    state = AsyncData(mode);
    try {
      await store.writeString(SettingsStore.themeModeKey, mode.name);
    } on Object {
      state = AsyncData(previous);
      rethrow;
    }
  }

  static ThemeMode _parse(String? raw) => switch (raw) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
}

final themeModeProvider = AsyncNotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);
