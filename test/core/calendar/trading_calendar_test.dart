import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fin_pulse/core/calendar/trading_calendar.dart';
import 'package:fin_pulse/core/network/hithink_client.dart';
import 'package:fin_pulse/core/storage/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/stub_adapter.dart';

Map<String, Object?> _ok(List<Map<String, Object?>> items) => <String, Object?>{
  'code': 0,
  'message': 'ok',
  'data': {'item': items},
};

HithinkFinanceClient _client(StubAdapter adapter) => HithinkFinanceClient(
  dio: Dio(BaseOptions(baseUrl: 'https://api.example.com'))
    ..httpClientAdapter = adapter,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  late AppDatabase database;
  late TradingCalendarStore store;

  setUp(() {
    database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    store = TradingCalendarStore(database);
  });

  tearDown(() => database.close());

  group('TradingCalendar', () {
    TradingCalendar build({DateTime? fetchedAt}) => TradingCalendar(
      days: {
        TradingCalendar.keyOf(DateTime(2026, 12, 1)),
        TradingCalendar.keyOf(DateTime(2026, 12, 2)),
        TradingCalendar.keyOf(DateTime(2026, 12, 4)),
      },
      start: DateTime(2026, 12, 1),
      end: DateTime(2026, 12, 31),
      fetchedAt: fetchedAt ?? DateTime(2026, 12, 4, 9),
    );

    test('覆盖范围内可判定交易日，节假日返回 false', () {
      final calendar = build();
      expect(calendar.isTradingDay(DateTime(2026, 12, 1)), isTrue);
      // 2026-12-03 在覆盖范围内但不在 day 集合里 = 休市。
      expect(calendar.isTradingDay(DateTime(2026, 12, 3)), isFalse);
    });

    test('覆盖范围外返回 null（交给调用方回退）', () {
      final calendar = build();
      expect(calendar.isTradingDay(DateTime(2026, 11, 30)), isNull);
      expect(calendar.isTradingDay(DateTime(2027, 1, 1)), isNull);
    });

    test('覆盖不到「今天 + 7 天」或超过 3 天视为过期', () {
      final calendar = build();
      expect(calendar.isStale(DateTime(2026, 12, 4)), isFalse);
      expect(calendar.isStale(DateTime(2026, 12, 9)), isTrue);
      expect(
        build(fetchedAt: DateTime(2026, 11, 1)).isStale(DateTime(2026, 12, 4)),
        isTrue,
      );
      expect(
        const TradingCalendar.empty().isStale(DateTime(2026, 12, 4)),
        isTrue,
      );
    });

    test('JSON 往返保留交易日与时间戳', () {
      final calendar = build();
      final restored = TradingCalendar.fromJson(
        jsonDecode(jsonEncode(calendar.toJson())) as Map<String, Object?>,
      );
      expect(restored.days, calendar.days);
      expect(restored.start, calendar.start);
      expect(restored.end, calendar.end);
      expect(restored.fetchedAt, calendar.fetchedAt);
    });
  });

  group('TradingCalendarStore', () {
    test('空库读出 null；写入后可读回', () async {
      expect(await store.load(), isNull);
      final calendar = TradingCalendar(
        days: {20261201, 20261202},
        start: DateTime(2026, 12, 1),
        end: DateTime(2026, 12, 2),
        fetchedAt: DateTime(2026, 12, 2, 10),
      );
      await store.save(calendar);
      final loaded = await store.load();
      expect(loaded, isNotNull);
      expect(loaded!.days, calendar.days);
    });

    test('脏 JSON 视为无缓存，不抛异常', () async {
      final db = await database.database;
      await db.insert('app_settings', {
        'key': TradingCalendarStore.cacheKey,
        'value': '{oops',
        'updated_at': 0,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      expect(await store.load(), isNull);
    });
  });

  group('TradingCalendarService', () {
    test('缓存新鲜时不发请求，直接返回缓存', () async {
      var requests = 0;
      final adapter = StubAdapter((_) async {
        requests += 1;
        return ResponseBody.fromString(jsonEncode(_ok(const [])), 200);
      });
      final service = TradingCalendarService(
        client: _client(adapter),
        store: store,
      );
      final now = DateTime(2026, 12, 4, 10);
      await store.save(
        TradingCalendar(
          days: {20261201, 20261202, 20261204},
          start: DateTime(2026, 12, 1),
          end: DateTime(2026, 12, 31),
          fetchedAt: now,
        ),
      );

      final calendar = await service.load(now: now);
      expect(calendar.days, hasLength(3));
      expect(requests, 0);
    });

    test('缓存过期时按 [今天-400 天, 今天+400 天] 请求并落库', () async {
      final adapter = StubAdapter((options) async {
        final query = options.queryParameters;
        final start = DateTime.parse(
          '${query['start_date'].toString().substring(0, 4)}-'
          '${query['start_date'].toString().substring(4, 6)}-'
          '${query['start_date'].toString().substring(6, 8)}',
        );
        final end = DateTime.parse(
          '${query['end_date'].toString().substring(0, 4)}-'
          '${query['end_date'].toString().substring(4, 6)}-'
          '${query['end_date'].toString().substring(6, 8)}',
        );
        final now = DateTime(2026, 12, 4);
        expect(start, now.subtract(const Duration(days: 400)));
        expect(end, now.add(const Duration(days: 400)));
        return ResponseBody.fromString(
          jsonEncode(
            _ok([
              {'date': '20261202'},
              {'date': '20261203'},
              {'date': '20261204'},
            ]),
          ),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final service = TradingCalendarService(
        client: _client(adapter),
        store: store,
      );
      final calendar = await service.load(now: DateTime(2026, 12, 4, 10));
      expect(calendar.days, hasLength(3));
      expect(calendar.start, DateTime(2026, 12, 2));
      expect(calendar.end, DateTime(2026, 12, 4));
      // 已落库：下次启动可直接命中。
      expect((await store.load())!.days, hasLength(3));
    });

    test('请求失败时退回旧缓存；无缓存则返回空日历', () async {
      final adapter = StubAdapter(
        (options) async => throw DioException.connectionError(
          requestOptions: options,
          reason: 'offline',
        ),
      );
      final service = TradingCalendarService(
        client: _client(adapter),
        store: store,
      );
      final now = DateTime(2026, 12, 4, 10);

      final empty = await service.load(now: now);
      expect(empty.isEmpty, isTrue);

      await store.save(
        TradingCalendar(
          days: {20261201},
          start: DateTime(2026, 12, 1),
          end: DateTime(2026, 12, 2),
          fetchedAt: DateTime(2026, 11, 1),
        ),
      );
      final fallback = await service.load(now: now);
      expect(fallback.days, hasLength(1));
    });
  });
}
