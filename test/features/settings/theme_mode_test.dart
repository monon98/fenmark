import 'package:fin_pulse/core/di/providers.dart';
import 'package:fin_pulse/core/storage/app_database.dart';
import 'package:fin_pulse/features/settings/application/color_prefs.dart';
import 'package:fin_pulse/features/settings/application/theme_accent_controller.dart';
import 'package:fin_pulse/features/settings/application/theme_mode_controller.dart';
import 'package:fin_pulse/features/settings/data/settings_store.dart';
import 'package:fin_pulse/shared/tokens/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(sqfliteFfiInit);

  ProviderContainer createContainer(AppDatabase database) {
    return ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(database)],
    );
  }

  test('主题：默认跟随系统，切换后写入 app_settings 并可回读', () async {
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(database.close);

    final first = createContainer(database);
    expect(await first.read(themeModeProvider.future), ThemeMode.system);

    await first.read(themeModeProvider.notifier).setMode(ThemeMode.dark);
    expect(first.read(themeModeProvider).valueOrNull, ThemeMode.dark);
    first.dispose();

    final store = SettingsStore(database);
    expect(await store.readString(SettingsStore.themeModeKey), 'dark');

    // 新容器模拟重启：从库里读回上次选择。
    final second = createContainer(database);
    addTearDown(second.dispose);
    expect(await second.read(themeModeProvider.future), ThemeMode.dark);
  });

  test('主题：无法识别的历史值回落到跟随系统', () async {
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(database.close);

    final store = SettingsStore(database);
    await store.writeString(SettingsStore.themeModeKey, 'amoled');

    final container = createContainer(database);
    addTearDown(container.dispose);
    expect(await container.read(themeModeProvider.future), ThemeMode.system);
  });

  test('主题色：默认金融蓝，切换后写入 app_settings 并可回读', () async {
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(database.close);

    final first = createContainer(database);
    expect(await first.read(themeAccentProvider.future), AppAccent.blue);

    await first.read(themeAccentProvider.notifier).setAccent(AppAccent.violet);
    expect(first.read(themeAccentProvider).valueOrNull, AppAccent.violet);
    first.dispose();

    final store = SettingsStore(database);
    expect(await store.readString(SettingsStore.themeAccentKey), 'violet');

    final second = createContainer(database);
    addTearDown(second.dispose);
    expect(await second.read(themeAccentProvider.future), AppAccent.violet);
  });

  test('主题色：无法识别的历史值回落到金融蓝', () async {
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(database.close);

    final store = SettingsStore(database);
    await store.writeString(SettingsStore.themeAccentKey, 'pink');

    final container = createContainer(database);
    addTearDown(container.dispose);
    expect(await container.read(themeAccentProvider.future), AppAccent.blue);
  });

  test('涨跌配色：默认 A 股红涨绿跌，切换后持久化国际配色', () async {
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(database.close);

    final container = createContainer(database);
    addTearDown(container.dispose);

    expect(await container.read(riseFallInvertedProvider.future), isFalse);
    await container.read(riseFallInvertedProvider.notifier).setInverted(true);
    expect(container.read(riseFallInvertedProvider).valueOrNull, isTrue);

    final store = SettingsStore(database);
    expect(await store.readBool(SettingsStore.riseFallInvertedKey), isTrue);
  });
}
