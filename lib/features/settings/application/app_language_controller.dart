import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../l10n/app_language.dart';
import '../data/settings_store.dart';

/// 界面语言（`app_settings.app_language`：system / zh / en）。
///
/// 与主题模式一致：默认跟随系统；写库失败回滚并由设置页提示。
class AppLanguageController extends AsyncNotifier<AppLanguage> {
  @override
  Future<AppLanguage> build() async {
    final store = SettingsStore(ref.watch(appDatabaseProvider));
    final raw = await store.readString(SettingsStore.languageKey);
    return AppLanguage.parse(raw);
  }

  Future<void> setLanguage(AppLanguage language) async {
    final store = SettingsStore(ref.read(appDatabaseProvider));
    final previous = state.valueOrNull ?? AppLanguage.system;
    state = AsyncData(language);
    try {
      await store.writeString(SettingsStore.languageKey, language.code);
    } on Object {
      state = AsyncData(previous);
      rethrow;
    }
  }
}

final appLanguageProvider =
    AsyncNotifierProvider<AppLanguageController, AppLanguage>(
      AppLanguageController.new,
    );
