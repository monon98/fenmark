import 'package:dio/dio.dart';
import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/data/instrument_repository.dart';
import 'package:fenmark/core/data/watchlist_repository.dart';
import 'package:fenmark/core/models/instrument.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/core/models/special_market.dart';
import 'package:fenmark/core/network/hithink_client.dart';
import 'package:fenmark/core/storage/app_database.dart';
import 'package:fenmark/features/market/application/special_data_providers.dart';
import 'package:fenmark/features/watchlist/application/watchlist_providers.dart';
import 'package:fenmark/features/watchlist/presentation/watchlist_page.dart';
import 'package:fenmark/shared/widgets/app_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/text_scale.dart';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _NoopClient extends HithinkFinanceClient {
  _NoopClient() : super(dio: Dio());
}

class _ListData {
  _ListData({
    required this.id,
    required this.name,
    required this.category,
    List<WatchlistEntry>? entries,
  }) : entries = entries ?? <WatchlistEntry>[];

  final int id;
  String name;
  final AssetType category;
  final List<WatchlistEntry> entries;
}

/// 纯内存的自选仓库：widget 测试不依赖 sqflite isolate 的异步调度。
class _MemoryRepository extends WatchlistRepository {
  _MemoryRepository({
    required super.database,
    required super.client,
    required super.instruments,
  });

  final List<_ListData> lists = <_ListData>[];
  int? activeId;
  int _nextId = 1;
  bool failLoad = false;
  int quoteRefreshes = 0;

  @override
  Future<List<WatchlistGroup>> refreshGroupQuotes(
    List<WatchlistGroup> groups,
  ) async {
    quoteRefreshes++;
    return <WatchlistGroup>[
      for (final group in groups)
        group.copyWith(
          entries: <WatchlistEntry>[
            for (final entry in group.entries)
              entry.copyWith(
                quote: Quote(thscode: entry.thscode, lastPrice: 999.5),
              ),
          ],
        ),
    ];
  }

  _ListData? get _active {
    for (final list in lists) {
      if (list.id == activeId) {
        return list;
      }
    }
    return null;
  }

  @override
  Future<void> seedDefaultsIfNeeded() async {
    if (lists.isNotEmpty) {
      return;
    }
    final list = _ListData(
      id: _nextId++,
      name: '指数',
      category: AssetType.marketIndex,
      entries: <WatchlistEntry>[
        for (final (index, code) in <String>[
          '000001.SH',
          '399001.SZ',
          '399006.SZ',
        ].indexed)
          WatchlistEntry(
            thscode: code,
            name: '指数${index + 1}',
            quote: Quote(thscode: code, lastPrice: 4000 + index.toDouble()),
            sortOrder: index,
            category: AssetType.marketIndex,
          ),
      ],
    );
    lists.add(list);
    activeId = list.id;
  }

  @override
  Future<({List<WatchlistSummary> lists, int? activeId})>
  listWatchlists() async => (
    lists: <WatchlistSummary>[
      for (final list in lists)
        WatchlistSummary(
          id: list.id,
          name: list.name,
          count: list.entries.length,
          category: list.category,
        ),
    ],
    activeId: activeId,
  );

  @override
  Future<List<WatchlistEntry>> loadEntries() async {
    if (failLoad) {
      throw StateError('offline');
    }
    final list = _active;
    if (list == null) {
      return const <WatchlistEntry>[];
    }
    return List<WatchlistEntry>.of(list.entries)..sort((a, b) {
      if (a.pinned != b.pinned) {
        return a.pinned ? -1 : 1;
      }
      return a.sortOrder.compareTo(b.sortOrder);
    });
  }

  @override
  Future<List<String>> listCodes() async =>
      (await loadEntries()).map((entry) => entry.thscode).toList();

  @override
  Future<int> createList(
    String name, {
    AssetType category = AssetType.stock,
  }) async {
    final list = _ListData(id: _nextId++, name: name, category: category);
    lists.add(list);
    activeId = list.id;
    return list.id;
  }

  @override
  Future<void> activateList(int id) async {
    activeId = id;
  }

  @override
  Future<void> renameList(int id, String name) async {
    for (final list in lists) {
      if (list.id == id) {
        list.name = name;
      }
    }
  }

  @override
  Future<void> deleteList(int id) async {
    lists.removeWhere((list) => list.id == id);
    if (activeId == id) {
      activeId = lists.isEmpty ? null : lists.first.id;
    }
  }

  @override
  Future<void> reorderLists(List<int> orderedIds) async {
    lists.sort(
      (a, b) => orderedIds.indexOf(a.id).compareTo(orderedIds.indexOf(b.id)),
    );
  }

  @override
  Future<void> add(
    String thscode, {
    String? name,
    AssetType category = AssetType.stock,
    int? listId,
  }) async {
    final code = thscode.trim();
    _ListData? target;
    if (listId != null) {
      for (final list in lists) {
        if (list.id == listId) {
          target = list;
        }
      }
    }
    target ??= lists.where((list) => list.category == category).firstOrNull;
    if (target == null) {
      target = _ListData(
        id: _nextId++,
        name: category == AssetType.fund ? '基金' : 'A 股',
        category: category,
      );
      lists.add(target);
    }
    activeId = target.id;
    if (target.entries.any((entry) => entry.thscode == code)) {
      return;
    }
    target.entries.add(
      WatchlistEntry(
        thscode: code,
        name: name ?? '',
        sortOrder: target.entries.length,
        category: target.category,
      ),
    );
  }

  @override
  Future<void> remove(String thscode) async {
    for (final list in lists) {
      list.entries.removeWhere((entry) => entry.thscode == thscode);
    }
  }

  @override
  Future<int> restoreEntry(WatchlistEntry entry, {int? listId}) async {
    var target = _active;
    if (listId != null) {
      for (final list in lists) {
        if (list.id == listId) {
          target = list;
        }
      }
    }
    target ??= _ListData(
      id: _nextId++,
      name: entry.category == AssetType.fund ? '基金' : 'A 股',
      category: entry.category,
    );
    if (!lists.contains(target)) {
      lists.add(target);
    }
    if (target.entries.every((item) => item.thscode != entry.thscode)) {
      target.entries.add(entry);
    }
    return target.id;
  }

  @override
  Future<void> reorder(List<String> orderedCodes) async {
    final list = _active;
    if (list == null) {
      return;
    }
    final byCode = <String, WatchlistEntry>{
      for (final entry in list.entries) entry.thscode: entry,
    };
    final ordered = <WatchlistEntry>[];
    for (final code in orderedCodes) {
      final entry = byCode[code];
      if (entry != null) {
        ordered.add(entry);
      }
    }
    for (var i = 0; i < ordered.length; i++) {
      final entry = ordered[i];
      final index = list.entries.indexWhere((e) => e.thscode == entry.thscode);
      if (index >= 0) {
        list.entries[index] = entry.copyWith(sortOrder: i);
      }
    }
  }

  @override
  Future<void> setPinned(String thscode, bool pinned) async {
    for (final list in lists) {
      for (var i = 0; i < list.entries.length; i++) {
        final entry = list.entries[i];
        if (entry.thscode == thscode) {
          list.entries[i] = entry.copyWith(pinned: pinned);
        }
      }
    }
  }

  @override
  Future<bool> contains(String thscode) async => lists.any(
    (list) => list.entries.any((entry) => entry.thscode == thscode),
  );

  @override
  Future<List<WatchlistGroup>> loadGroups() async {
    if (failLoad) {
      throw StateError('offline');
    }
    return <WatchlistGroup>[
      for (final list in lists)
        WatchlistGroup(
          id: list.id,
          name: list.name,
          category: list.category,
          entries: List<WatchlistEntry>.of(list.entries)
            ..sort((a, b) {
              if (a.pinned != b.pinned) {
                return a.pinned ? -1 : 1;
              }
              return a.sortOrder.compareTo(b.sortOrder);
            }),
        ),
    ];
  }

  @override
  Future<void> removeFromList(int listId, String thscode) async {
    for (final list in lists) {
      if (list.id == listId) {
        list.entries.removeWhere((entry) => entry.thscode == thscode);
      }
    }
  }

  @override
  Future<void> setPinnedInList(int listId, String thscode, bool pinned) async {
    for (final list in lists) {
      if (list.id != listId) {
        continue;
      }
      for (var i = 0; i < list.entries.length; i++) {
        final entry = list.entries[i];
        if (entry.thscode == thscode) {
          list.entries[i] = entry.copyWith(pinned: pinned);
        }
      }
    }
  }

  @override
  Future<void> reorderInList(int listId, List<String> orderedCodes) async {
    for (final list in lists) {
      if (list.id != listId) {
        continue;
      }
      final byCode = <String, WatchlistEntry>{
        for (final entry in list.entries) entry.thscode: entry,
      };
      final ordered = <WatchlistEntry>[];
      for (final code in orderedCodes) {
        final entry = byCode[code];
        if (entry != null) {
          ordered.add(entry);
        }
      }
      for (var i = 0; i < ordered.length; i++) {
        final index = list.entries.indexWhere(
          (entry) => entry.thscode == ordered[i].thscode,
        );
        if (index >= 0) {
          list.entries[index] = ordered[i].copyWith(sortOrder: i);
        }
      }
    }
  }

  @override
  Future<Set<int>> loadCollapsedListIds() async => const <int>{};

  @override
  Future<void> saveCollapsedListIds(Set<int> ids) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(sqfliteFfiInit);

  Finder listText(String text) => find.descendant(
    of: find.byType(CustomScrollView),
    matching: find.text(text),
  );

  late AppDatabase database;
  late _MemoryRepository repository;

  setUp(() {
    database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    final client = _NoopClient();
    repository = _MemoryRepository(
      database: database,
      client: client,
      instruments: InstrumentRepository(client: client, database: database),
    );
  });

  tearDown(() => database.close());

  Future<void> pumpPage(
    WidgetTester tester, {
    DateTime Function()? now,
    bool tickerEnabled = true,
    Size size = const Size(390, 844),
    WatchlistDetailBuilder? detailBuilder,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          watchlistRepositoryProvider.overrideWithValue(repository),
          anomalyAnalysisStockProvider.overrideWith(
            (ref, key) async => const <AnomalyItem>[],
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: TickerMode(
            enabled: tickerEnabled,
            child: WatchlistPage(now: now, detailBuilder: detailBuilder),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('下拉刷新失败保留上次列表并提示，重试后恢复', (tester) async {
    await pumpPage(tester);
    expect(find.text('共 3 只'), findsOneWidget);

    repository.failLoad = true;
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, 300),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.text('刷新失败，显示上次数据'), findsOneWidget);
    expect(find.text('共 3 只'), findsOneWidget);

    repository.failLoad = false;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('刷新失败，显示上次数据'), findsNothing);
    expect(find.text('共 3 只'), findsOneWidget);
  });

  testWidgets('分组管理入口：新建分组、重命名与删除当前分组', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.byTooltip('管理分组'));
    await tester.pumpAndSettle();
    expect(find.byType(AppSheetTitle), findsOneWidget);
    expect(find.text('新建分组'), findsOneWidget);
    expect(find.text('排序分组'), findsOneWidget);
    expect(find.text('重命名「指数」'), findsOneWidget);
    expect(find.text('删除「指数」'), findsOneWidget);

    await tester.tap(find.text('新建分组'));
    await tester.pumpAndSettle();
    expect(find.text('选择分组类别'), findsOneWidget);
    await tester.tap(find.text('A 股'));
    await tester.pumpAndSettle();
    expect(find.text('新建A 股分组'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '科技');
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();

    expect(find.text('科技'), findsOneWidget);
    expect(repository.lists.map((list) => list.name), contains('科技'));
  });

  testWidgets('侧滑删除后撤销恢复原分组与计数', (tester) async {
    await pumpPage(tester);
    expect(find.text('共 3 只'), findsOneWidget);

    await tester.drag(find.byType(Dismissible).first, const Offset(-400, 0));
    await tester.pumpAndSettle();

    expect(find.text('共 2 只'), findsOneWidget);
    expect(find.textContaining('已移出自选'), findsOneWidget);

    await tester.tap(find.text('撤销'));
    await tester.pumpAndSettle();

    expect(find.text('共 3 只'), findsOneWidget);
    expect((await repository.listCodes()).length, 3);
    final lists = (await repository.listWatchlists()).lists;
    expect(lists.single.count, 3);
  });

  testWidgets('交易时段自选页自动刷新行情（仅刷有行情接口的类型）', (tester) async {
    await pumpPage(tester, now: () => DateTime(2026, 12, 16, 10, 0));
    expect(repository.quoteRefreshes, 0);

    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    expect(repository.quoteRefreshes, 1);
    expect(find.text('999.50'), findsWidgets);

    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    expect(repository.quoteRefreshes, 2);
  });

  testWidgets('非交易时段自选页不自动刷新', (tester) async {
    await pumpPage(tester, now: () => DateTime(2026, 12, 19, 10, 0));
    expect(repository.quoteRefreshes, 0);

    await tester.pump(const Duration(seconds: 25));
    await tester.pump();
    expect(repository.quoteRefreshes, 0);
  });

  testWidgets('自选页不可见（TickerMode 关闭）时不自动刷新', (tester) async {
    await pumpPage(
      tester,
      now: () => DateTime(2026, 12, 16, 10, 0),
      tickerEnabled: false,
    );
    expect(repository.quoteRefreshes, 0);

    await tester.pump(const Duration(seconds: 25));
    await tester.pump();
    expect(repository.quoteRefreshes, 0);
  });

  testWidgets('搜索自选：按名称与代码过滤，清空后恢复', (tester) async {
    await pumpPage(tester);
    expect(find.text('指数1'), findsOneWidget);
    expect(find.byIcon(Icons.drag_handle_rounded), findsNWidgets(3));

    await tester.tap(find.byTooltip('搜索自选'));
    await tester.pump();
    expect(find.byType(TextField), findsOneWidget);

    await tester.enterText(find.byType(TextField), '指数2');
    await tester.pump();
    expect(find.text('匹配 1 / 共 3 只'), findsOneWidget);
    expect(listText('指数2'), findsOneWidget);
    expect(listText('指数1'), findsNothing);
    expect(listText('指数3'), findsNothing);
    // 过滤态下不可拖拽排序（避免过滤下标与真实顺序错位）。
    expect(find.byIcon(Icons.drag_handle_rounded), findsNothing);

    await tester.tap(find.byTooltip('清空'));
    await tester.pump();
    expect(find.text('共 3 只'), findsOneWidget);
    expect(listText('指数1'), findsOneWidget);
    expect(find.byIcon(Icons.drag_handle_rounded), findsNWidgets(3));

    await tester.enterText(find.byType(TextField), '399006');
    await tester.pump();
    expect(find.text('匹配 1 / 共 3 只'), findsOneWidget);
    expect(listText('指数3'), findsOneWidget);
    expect(listText('指数1'), findsNothing);

    await tester.enterText(find.byType(TextField), '不存在');
    await tester.pump();
    expect(find.text('没有匹配的自选'), findsOneWidget);

    await tester.tap(find.byTooltip('关闭搜索'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('共 3 只'), findsOneWidget);
  });

  testWidgets('搜索时不改动分组折叠状态，展开匹配项后可恢复折叠', (tester) async {
    await pumpPage(tester);
    // 先收起唯一分组。
    await tester.tap(find.text('指数'));
    await tester.pumpAndSettle();
    expect(listText('指数1'), findsNothing);

    await tester.tap(find.byTooltip('搜索自选'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '指数1');
    await tester.pump();
    expect(listText('指数1'), findsOneWidget);
    expect(listText('指数2'), findsNothing);

    await tester.tap(find.byTooltip('关闭搜索'));
    await tester.pumpAndSettle();
    // 关闭搜索后恢复原来的折叠状态。
    expect(listText('指数1'), findsNothing);
    expect(listText('指数3'), findsNothing);
  });
  testWidgets('大字体（1.3×）自选页窄屏不溢出', (tester) async {
    useTextScale13(tester);
    await pumpPage(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('宽屏双栏：左列表右详情，点选切换详情且列表仍可折叠', (tester) async {
    await pumpPage(
      tester,
      size: const Size(1280, 800),
      tickerEnabled: false,
      detailBuilder: (context, entry) => Scaffold(
        appBar: AppBar(title: Text('详情 ${entry.label}')),
        body: Text('detail-${entry.category.name}-${entry.thscode}'),
      ),
    );

    expect(find.text('选择 thscode 查看详情'), findsOneWidget);
    expect(find.text('共 3 只'), findsOneWidget);

    await tester.tap(find.text('指数2'));
    await tester.pump();
    expect(find.text('详情 指数2'), findsOneWidget);
    expect(find.text('detail-marketIndex-399001.SZ'), findsOneWidget);
    expect(find.text('选择 thscode 查看详情'), findsNothing);

    await tester.tap(find.text('指数3'));
    await tester.pump();
    expect(find.text('详情 指数3'), findsOneWidget);
    expect(find.text('detail-marketIndex-399006.SZ'), findsOneWidget);
    expect(find.text('详情 指数2'), findsNothing);

    // 双栏下左列表仍可折叠分组。
    await tester.tap(find.text('指数'));
    await tester.pumpAndSettle();
    expect(find.text('指数1'), findsNothing);
    expect(find.text('详情 指数3'), findsOneWidget);
  });

  testWidgets('宽度低于双栏断点时不显示详情引导', (tester) async {
    await pumpPage(tester, size: const Size(900, 800));
    expect(find.text('选择 thscode 查看详情'), findsNothing);
    expect(find.text('共 3 只'), findsOneWidget);
  });
}
