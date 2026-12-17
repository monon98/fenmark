import 'package:fenmark/core/di/providers.dart';
import 'package:fenmark/core/storage/app_database.dart';
import 'package:fenmark/features/settings/application/app_language_controller.dart';
import 'package:fenmark/features/settings/data/settings_store.dart';
import 'package:fenmark/l10n/app_language.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  test('默认跟随系统，选择后写入 app_settings 并能回读', () async {
    final db = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    expect(
      await container.read(appLanguageProvider.future),
      AppLanguage.system,
    );

    await container
        .read(appLanguageProvider.notifier)
        .setLanguage(AppLanguage.en);
    expect(container.read(appLanguageProvider).valueOrNull, AppLanguage.en);
    expect(await SettingsStore(db).readString(SettingsStore.languageKey), 'en');
  });

  test('写库失败时回滚到原语言并抛出错误', () async {
    final db = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);
    expect(
      await container.read(appLanguageProvider.future),
      AppLanguage.system,
    );
    final raw = await db.database;
    await raw.execute('DROP TABLE app_settings');

    await expectLater(
      container.read(appLanguageProvider.notifier).setLanguage(AppLanguage.en),
      throwsA(isA<Object>()),
    );
    expect(container.read(appLanguageProvider).valueOrNull, AppLanguage.system);
  });
}
