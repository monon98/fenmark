import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../shared/tokens/tokens.dart';
import '../data/settings_store.dart';

/// 主题色（`app_settings.theme_accent`：blue / teal / violet / amber / slate / rose）。
///
/// 只影响品牌色（按钮、选中态、链接），涨跌色与图表色不随主题色变化。
/// 与 [ThemeModeController] 相同：先更新 UI，写库失败回滚并抛出，由调用方提示。
class ThemeAccentController extends AsyncNotifier<AppAccent> {
  @override
  Future<AppAccent> build() async {
    final store = SettingsStore(ref.watch(appDatabaseProvider));
    return AppAccent.fromWire(
      await store.readString(SettingsStore.themeAccentKey),
    );
  }

  Future<void> setAccent(AppAccent accent) async {
    final store = SettingsStore(ref.read(appDatabaseProvider));
    final previous = state.valueOrNull ?? AppAccent.blue;
    state = AsyncData(accent);
    try {
      await store.writeString(SettingsStore.themeAccentKey, accent.wire);
    } on Object {
      state = AsyncData(previous);
      rethrow;
    }
  }
}

final themeAccentProvider =
    AsyncNotifierProvider<ThemeAccentController, AppAccent>(
      ThemeAccentController.new,
    );
