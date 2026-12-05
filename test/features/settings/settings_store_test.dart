import 'package:fin_pulse/core/di/providers.dart';
import 'package:fin_pulse/core/storage/app_database.dart';
import 'package:fin_pulse/features/settings/application/refresh_prefs.dart';
import 'package:fin_pulse/features/settings/application/throttle_prefs.dart';
import 'package:fin_pulse/features/settings/data/settings_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(sqfliteFfiInit);

  /// 用内存库 + 真实 provider 图验证「设置开关真的落库」。
  ProviderContainer createContainer(AppDatabase database) {
    return ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(database)],
    );
  }

  test('仅 Wi-Fi 刷新：默认关闭，切换后写入 app_settings', () async {
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(database.close);
    final container = createContainer(database);
    addTearDown(container.dispose);

    expect(await container.read(wifiOnlyRefreshProvider.future), isFalse);

    await container.read(wifiOnlyRefreshProvider.notifier).setEnabled(true);
    expect(container.read(wifiOnlyRefreshProvider).valueOrNull, isTrue);

    final store = SettingsStore(database);
    expect(await store.readBool(SettingsStore.wifiOnlyRefreshKey), isTrue);
    expect(
      await store.readBool(
        SettingsStore.wifiOnlyRefreshKey,
        defaultValue: false,
      ),
      isTrue,
    );
  });

  test('仅 Wi-Fi 刷新：新容器（模拟重启）能读回上次的值', () async {
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(database.close);

    final first = createContainer(database);
    await first.read(wifiOnlyRefreshProvider.future);
    await first.read(wifiOnlyRefreshProvider.notifier).setEnabled(true);
    first.dispose();

    final second = createContainer(database);
    addTearDown(second.dispose);
    expect(await second.read(wifiOnlyRefreshProvider.future), isTrue);
  });

  test('网络节流：默认关闭，切换后写入 app_settings 且重启可读回', () async {
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(database.close);

    final first = createContainer(database);
    addTearDown(first.dispose);
    expect(await first.read(throttleModeProvider.future), isFalse);

    await first.read(throttleModeProvider.notifier).setEnabled(true);
    final store = SettingsStore(database);
    expect(await store.readBool(SettingsStore.throttleModeKey), isTrue);

    final second = createContainer(database);
    addTearDown(second.dispose);
    expect(await second.read(throttleModeProvider.future), isTrue);
  });
}
