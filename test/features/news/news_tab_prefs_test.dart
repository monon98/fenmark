import 'package:fin_pulse/core/di/providers.dart';
import 'package:fin_pulse/core/storage/app_database.dart';
import 'package:fin_pulse/features/news/application/news_providers.dart';
import 'package:fin_pulse/features/news/data/news_tab_prefs.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(sqfliteFfiInit);

  ProviderContainer createContainer(AppDatabase database) => ProviderContainer(
    overrides: [appDatabaseProvider.overrideWithValue(database)],
  );

  group('NewsTabPrefs.parse', () {
    test('空值回到默认频道 0（快讯）', () {
      expect(NewsTabPrefs.parse(null), NewsTabPrefs.defaultChannel);
      expect(NewsTabPrefs.parse(''), 0);
      expect(NewsTabPrefs.parse('   '), 0);
    });

    test('flash/hot 与旧版单栏目值', () {
      expect(NewsTabPrefs.parse('flash'), 0);
      expect(NewsTabPrefs.parse('hot'), 1);
      for (var i = 1; i <= 9; i++) {
        expect(NewsTabPrefs.parse('$i'), 1);
      }
    });

    test('越界/非法值回到默认频道', () {
      expect(NewsTabPrefs.parse('0'), 0);
      expect(NewsTabPrefs.parse('10'), 0);
      expect(NewsTabPrefs.parse('abc'), 0);
      expect(NewsTabPrefs.parse('-1'), 0);
    });
  });

  group('NewsTabPrefs.parseHotTab', () {
    test('1–10 合法，其余退回默认 1', () {
      for (var i = 1; i <= 10; i++) {
        expect(NewsTabPrefs.parseHotTab('$i'), i);
      }
      expect(NewsTabPrefs.parseHotTab(null), 1);
      expect(NewsTabPrefs.parseHotTab('0'), 1);
      expect(NewsTabPrefs.parseHotTab('11'), 1);
      expect(NewsTabPrefs.parseHotTab('abc'), 1);
    });
  });

  test('默认频道是快讯；热门栏目选择落库并能在新容器读回', () async {
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(database.close);

    final first = createContainer(database);
    addTearDown(first.dispose);
    expect(await first.read(newsChannelProvider.future), 0);
    expect(await first.read(newsHotFilterProvider.future), 1);

    await first.read(newsChannelProvider.notifier).select(1);
    await first.read(newsHotFilterProvider.notifier).select(3);

    final second = createContainer(database);
    addTearDown(second.dispose);
    expect(await second.read(newsChannelProvider.future), 1);
    expect(await second.read(newsHotFilterProvider.future), 3);
  });
}
