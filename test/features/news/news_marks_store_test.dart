import 'dart:convert';

import 'package:fenmark/core/di/providers.dart';
import 'package:fenmark/core/storage/app_database.dart';
import 'package:fenmark/features/news/application/news_providers.dart';
import 'package:fenmark/features/news/data/news_marks_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(sqfliteFfiInit);

  AppDatabase newDatabase() =>
      AppDatabase(factory: databaseFactoryFfi, path: inMemoryDatabasePath);

  test('parseIds：非法或损坏内容按空集合处理', () {
    expect(NewsMarksStore.parseIds(null), isEmpty);
    expect(NewsMarksStore.parseIds(''), isEmpty);
    expect(NewsMarksStore.parseIds('not-json'), isEmpty);
    expect(NewsMarksStore.parseIds('{"a":1}'), isEmpty);
    expect(NewsMarksStore.parseIds('[1,"a","","b"]'), <String>{'a', 'b'});
  });

  test('已读 / 收藏落库并在新容器读回', () async {
    final database = newDatabase();
    addTearDown(database.close);
    final first = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(database)],
    );
    addTearDown(first.dispose);

    expect(await first.read(newsMarksProvider.future), isNotNull);
    final controller = first.read(newsMarksProvider.notifier);
    await controller.markRead('a');
    await controller.markRead('b');
    await controller.markRead('a');
    await controller.toggleFavorite('x');

    final second = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(database)],
    );
    addTearDown(second.dispose);
    final marks = await second.read(newsMarksProvider.future);
    expect(marks.readIds, <String>{'a', 'b'});
    expect(marks.favoriteIds, <String>{'x'});

    await second.read(newsMarksProvider.notifier).toggleFavorite('x');
    final third = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(database)],
    );
    addTearDown(third.dispose);
    final after = await third.read(newsMarksProvider.future);
    expect(after.favoriteIds, isEmpty);
    expect(after.readIds, <String>{'a', 'b'});
  });

  test('超过上限只保留最近写入的 id', () async {
    final database = newDatabase();
    addTearDown(database.close);
    final store = NewsMarksStore(database: database);
    final ids = <String>{
      for (var i = 0; i < NewsMarksStore.maxIds + 5; i++) 'id$i',
    };
    await store.write(NewsMarks(readIds: ids, favoriteIds: const <String>{}));
    final marks = await store.read();
    expect(marks.readIds, hasLength(NewsMarksStore.maxIds));
    expect(marks.readIds, isNot(contains('id0')));
    expect(marks.readIds, contains('id${NewsMarksStore.maxIds + 4}'));
  });

  test('损坏的 app_settings 值不抛异常', () async {
    final database = newDatabase();
    addTearDown(database.close);
    final db = await database.database;
    await db.insert(DbTables.appSettings, <String, Object?>{
      'key': NewsMarksStore.readKey,
      'value': '{bad json',
      'updated_at': 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    final store = NewsMarksStore(database: database);
    final marks = await store.read();
    expect(marks.readIds, isEmpty);
    expect(marks.favoriteIds, isEmpty);
  });

  test('store.write 写入 JSON 数组', () async {
    final database = newDatabase();
    addTearDown(database.close);
    final store = NewsMarksStore(database: database);
    await store.write(
      const NewsMarks(readIds: <String>{'a'}, favoriteIds: <String>{'b'}),
    );
    final db = await database.database;
    final rows = await db.query(
      DbTables.appSettings,
      where: 'key IN (?, ?)',
      whereArgs: <Object?>[NewsMarksStore.readKey, NewsMarksStore.favoriteKey],
    );
    final values = <String, Object?>{
      for (final row in rows) row['key'] as String: row['value'],
    };
    expect(jsonDecode(values[NewsMarksStore.readKey] as String), ['a']);
    expect(jsonDecode(values[NewsMarksStore.favoriteKey] as String), ['b']);
  });
}
