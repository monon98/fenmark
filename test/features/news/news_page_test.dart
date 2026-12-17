import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/di/providers.dart';
import 'package:fenmark/core/models/news_article.dart';
import 'package:fenmark/core/network/hithink_client.dart';
import 'package:fenmark/features/news/application/news_providers.dart';
import 'package:fenmark/features/news/data/news_marks_store.dart';
import 'package:fenmark/features/news/presentation/news_page.dart';
import 'package:fenmark/l10n/l10n.dart';
import 'package:fenmark/shared/widgets/app_filter_chip.dart';
import 'package:fenmark/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/text_scale.dart';

import 'package:go_router/go_router.dart';

NewsArticle _article(
  String id,
  String title, {
  String time = '2026-12-05 10:00:00',
  String url = 'https://example.com/a',
  bool pinned = false,
  String? pinLabel,
}) => NewsArticle(
  id: id,
  title: title,
  url: url,
  sourceCreatedAt: time,
  pinned: pinned,
  pinLabel: pinLabel,
);

FlashItem _flashItem(String id, String seq) => FlashItem(
  id: id,
  seq: seq,
  title: '快讯标题 $id',
  url: 'https://example.com/f/$id',
  source: '同花顺',
  createdAtMs: 1000,
);

List<NewsArticle> _articles(int count) => [
  for (var i = 0; i < count; i++)
    _article(
      'a$i',
      '文章 $i',
      time: '2026-12-05 10:${(59 - i).toString().padLeft(2, '0')}:00',
      url: 'https://example.com/a$i',
    ),
];

NewsFeedPage _page(
  List<NewsArticle> articles, {
  String? cursor,
  bool more = false,
}) => NewsFeedPage(articles: articles, nextCursor: cursor, hasMore: more);

class _FakeNewsClient extends HithinkFinanceClient {
  _FakeNewsClient() : super(dio: Dio());

  Future<NewsFeedPage> Function(String? cursor, bool importantOnly)? hot;
  Future<List<FlashItem>> Function(int tagId, String seq)? flash;
  Future<List<FlashItem>> Function(String seq, int createTimeMs)? refresh;
  int refreshCalls = 0;
  final List<bool> importantFlags = [];
  final List<int> flashTags = [];

  @override
  Future<NewsFeedPage> fetchHotTopics({
    String? cursor,
    int limit = 10,
    bool importantOnly = false,
  }) {
    importantFlags.add(importantOnly);
    final handler = hot;
    if (handler == null) {
      return Future.value(_page(const []));
    }
    return handler(cursor, importantOnly);
  }

  @override
  Future<List<FlashItem>> fetchFlashList({
    int tagId = 21103,
    String seq = '0',
  }) {
    flashTags.add(tagId);
    final handler = flash;
    if (handler == null) {
      return Future.value(const <FlashItem>[]);
    }
    return handler(tagId, seq);
  }

  @override
  Future<List<FlashItem>> refreshFlash({
    required String seq,
    required int createTimeMs,
    int tagId = 21103,
  }) {
    refreshCalls++;
    final handler = refresh;
    if (handler == null) {
      return Future.value(const <FlashItem>[]);
    }
    return handler(seq, createTimeMs);
  }
}

class _InMemoryChannelController extends NewsChannelController {
  _InMemoryChannelController(this.initial);

  final int initial;

  @override
  Future<int> build() async => initial;

  @override
  Future<void> select(int channel) async {
    state = AsyncData(channel);
  }
}

class _FakeNewsMarksController extends NewsMarksController {
  @override
  Future<NewsMarks> build() async => const NewsMarks();

  @override
  Future<void> markRead(String id) async {
    final current = state.valueOrNull ?? const NewsMarks();
    if (id.isEmpty || current.isRead(id)) return;
    state = AsyncData(
      current.copyWith(readIds: <String>{...current.readIds, id}),
    );
  }

  @override
  Future<void> toggleFavorite(String id) async {
    final current = state.valueOrNull ?? const NewsMarks();
    final favorites = <String>{...current.favoriteIds};
    if (!favorites.remove(id)) favorites.add(id);
    state = AsyncData(current.copyWith(favoriteIds: favorites));
  }
}

Future<void> _pump(
  WidgetTester tester,
  _FakeNewsClient client, {
  int channel = 0,
  Size size = const Size(400, 640),
  bool tickerEnabled = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        hithinkClientProvider.overrideWithValue(client),
        newsChannelProvider.overrideWith(
          () => _InMemoryChannelController(channel),
        ),
        newsMarksProvider.overrideWith(_FakeNewsMarksController.new),
      ],
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: TickerMode(enabled: tickerEnabled, child: const NewsPage()),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

Future<void> _dispose(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

List<Rect> _chipRects(WidgetTester tester) => [
  for (final chip in tester.widgetList(find.byType(AppFilterChip)))
    tester.getRect(find.byWidget(chip)),
];

ScrollableState _listScrollable(WidgetTester tester) =>
    tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );

void main() {
  testWidgets('快讯：窄屏 280 下六个栏目胶囊自动换行左对齐且不溢出', (tester) async {
    final client = _FakeNewsClient()
      ..flash = (tagId, seq) async => [_flashItem('f1', '1')];
    await _pump(tester, client, size: const Size(280, 640));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(AppFilterChip), findsNWidgets(6));
    final rects = _chipRects(tester);
    expect(rects.first.left, closeTo(16, 0.01));
    expect(rects.any((r) => r.top > rects.first.top + 1), isTrue);
    expect(rects.last.left, closeTo(16, 0.01));
    for (final rect in rects) {
      expect(rect.right, lessThanOrEqualTo(280 - 16 + 0.01));
    }
    expect(find.text('快讯标题 f1'), findsOneWidget);
    await _dispose(tester);
  });

  testWidgets('顶栏紧凑：标题与频道标签的间距不超过 26', (tester) async {
    final client = _FakeNewsClient()
      ..flash = (tagId, seq) async => [_flashItem('f1', '1')];
    await _pump(tester, client, size: const Size(390, 640));
    await tester.pumpAndSettle();

    final title = tester.getRect(find.text('资讯'));
    final tab = tester.getRect(find.text('快讯'));
    expect(tab.top - title.bottom, lessThanOrEqualTo(26));
    expect(tester.getRect(find.byType(AppBar)).height, 88);
    await _dispose(tester);
  });

  testWidgets('快讯：常规宽度 390 下六个栏目等宽铺满一整行', (tester) async {
    final client = _FakeNewsClient()
      ..flash = (tagId, seq) async => [_flashItem('f1', '1')];
    await _pump(tester, client, size: const Size(390, 640));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final rects = _chipRects(tester);
    expect(rects.map((r) => r.top.round()).toSet().length, 1);
    const perChip = (390 - 32 - 5 * 4) / 6;
    for (final rect in rects) {
      expect(rect.width, closeTo(perChip, 0.6));
    }
    expect(rects.first.left, closeTo(16, 0.01));
    expect(rects.last.right, closeTo(390 - 16, 0.6));
    for (final label in const ['A股', '港股', '美股', '期货', '异动', '公告']) {
      final chip = tester.getRect(
        find.ancestor(
          of: find.text(label),
          matching: find.byType(AppFilterChip),
        ),
      );
      final text = tester.getRect(find.text(label));
      expect(text.center.dx, closeTo(chip.center.dx, 0.6), reason: label);
    }
    await _dispose(tester);
  });

  testWidgets('英文：快讯栏目筛选可横向滑动', (tester) async {
    L10n.use(const Locale('en'));
    addTearDown(() => L10n.use(const Locale('zh')));
    final client = _FakeNewsClient()
      ..flash = (tagId, seq) async => [_flashItem('f1', '1')];
    await _pump(tester, client, size: const Size(320, 640));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final scrollView = find.byKey(const Key('news-flash-filter-scroll'));
    expect(scrollView, findsOneWidget);
    expect(
      tester.widget<SingleChildScrollView>(scrollView).scrollDirection,
      Axis.horizontal,
    );
    final scrollable = find.descendant(
      of: scrollView,
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(scrollable).position;
    expect(position.maxScrollExtent, greaterThan(0));
    expect(
      find.byKey(const ValueKey('news-flash-filter-34843')),
      findsOneWidget,
    );

    await tester.drag(scrollView, const Offset(-160, 0));
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(0));
    await _dispose(tester);
  });

  testWidgets('热门：切换仅重要时保留旧列表、显示细进度条并回到顶部', (tester) async {
    final pending = Completer<NewsFeedPage>();
    final client = _FakeNewsClient()
      ..hot = (cursor, importantOnly) {
        if (!importantOnly) {
          return Future.value(_page(_articles(20), more: false));
        }
        return pending.future;
      };
    await _pump(tester, client, channel: 1);
    await tester.pumpAndSettle();
    expect(find.text('文章 0'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(_listScrollable(tester).position.pixels, greaterThan(0));

    await tester.tap(find.text('仅重要'));
    await tester.pump();
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(ErrorView), findsNothing);
    expect(find.byType(LoadingView), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('文章 0'), findsOneWidget);
    expect(_listScrollable(tester).position.pixels, 0);
    expect(client.importantFlags, [false, true]);

    pending.complete(_page([_article('imp', '重要文章')], more: false));
    await tester.pumpAndSettle();
    expect(find.text('重要文章'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await _dispose(tester);
  });

  testWidgets('热门：翻页失败保留列表并展示底部重试，重试后合并新文章', (tester) async {
    var cursorCalls = 0;
    final client = _FakeNewsClient()
      ..hot = (cursor, importantOnly) async {
        if (cursor == null) {
          return _page(_articles(12), cursor: 'c1', more: true);
        }
        cursorCalls++;
        if (cursorCalls == 1) throw StateError('翻页失败');
        return _page([
          for (var j = 0; j < 3; j++)
            _article(
              'n$j',
              '新文章 $j',
              time: '2026-12-06 10:0$j:00',
              url: 'https://example.com/n$j',
            ),
        ], more: false);
      };
    await _pump(tester, client, channel: 1);
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -1500));
    await tester.pumpAndSettle();
    expect(find.text('加载更多失败'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
    expect(find.text('没有更多了'), findsNothing);

    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('加载更多失败'), findsNothing);

    await tester.drag(find.byType(ListView), const Offset(0, -1500));
    await tester.pumpAndSettle();
    expect(find.text('没有更多了'), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(NewsPage)),
      listen: false,
    );
    final feed = container.read(newsFeedProvider).valueOrNull!;
    expect(feed.articles, hasLength(15));
    expect(feed.articles.first.title, '新文章 2');
    expect(feed.loadMoreError, isNull);

    await tester.drag(find.byType(ListView), const Offset(0, 2500));
    await tester.pumpAndSettle();
    expect(find.text('新文章 2'), findsOneWidget);
    await _dispose(tester);
  });

  testWidgets('热门：首屏失败时显示错误态，可下拉刷新恢复', (tester) async {
    var calls = 0;
    final client = _FakeNewsClient()
      ..hot = (cursor, importantOnly) async {
        calls++;
        if (calls == 1) throw StateError('请求失败');
        return _page([_article('r1', '恢复文章')]);
      };
    await _pump(tester, client, channel: 1);
    await tester.pumpAndSettle();
    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text('恢复文章'), findsNothing);

    await tester.fling(find.byType(ListView), const Offset(0, 320), 1000);
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('恢复文章'), findsOneWidget);
    expect(find.byType(ErrorView), findsNothing);
    await _dispose(tester);
  });

  testWidgets('热门：空列表显示空态，可下拉刷新恢复', (tester) async {
    var calls = 0;
    final client = _FakeNewsClient()
      ..hot = (cursor, importantOnly) async {
        calls++;
        if (calls == 1) return _page(const []);
        return _page([_article('r1', '空态恢复文章')]);
      };
    await _pump(tester, client, channel: 1);
    await tester.pumpAndSettle();
    expect(find.byType(EmptyView), findsOneWidget);

    await tester.fling(find.byType(ListView), const Offset(0, 320), 1000);
    await tester.pumpAndSettle();
    expect(find.text('空态恢复文章'), findsOneWidget);
    expect(find.byType(EmptyView), findsNothing);
    await _dispose(tester);
  });

  testWidgets('热门：置顶标识优先于自定义标签，非 http 链接不可点击', (tester) async {
    final client = _FakeNewsClient()
      ..hot = (cursor, importantOnly) async => _page([
        _article('a', '置顶文章', url: 'https://example.com/a', pinned: true),
        _article('b', '独家文章', url: 'not-a-url', pinned: true, pinLabel: '独家'),
        _article('c', '普通文章', url: 'https://example.com/c'),
      ]);
    await _pump(tester, client, channel: 1);
    await tester.pumpAndSettle();

    expect(find.text('置顶'), findsOneWidget);
    expect(find.text('独家'), findsOneWidget);
    InkWell tileInkWell(String title) => tester.widget<InkWell>(
      find.ancestor(of: find.text(title), matching: find.byType(InkWell)).first,
    );
    expect(tileInkWell('置顶文章').onTap, isNotNull);
    expect(tileInkWell('独家文章').onTap, isNull);
    expect(tileInkWell('普通文章').onTap, isNotNull);
    await _dispose(tester);
  });

  testWidgets('快讯：TickerMode 不可见时不启动定时刷新', (tester) async {
    final client = _FakeNewsClient();
    client.flash = (tagId, seq) async => [_flashItem('f1', '1')];
    client.refresh = (seq, createTimeMs) async => const <FlashItem>[];
    await _pump(tester, client, tickerEnabled: false);
    await tester.pumpAndSettle();
    expect(find.text('快讯标题 f1'), findsOneWidget);
    expect(client.refreshCalls, 0);

    await tester.pump(const Duration(seconds: 121));
    expect(client.refreshCalls, 0);
    await _dispose(tester);
  });

  testWidgets('快讯：可见时每 60 秒触发一次新快讯刷新', (tester) async {
    final client = _FakeNewsClient();
    client.flash = (tagId, seq) async => [_flashItem('f1', '1')];
    client.refresh = (seq, createTimeMs) async => const <FlashItem>[];
    await _pump(tester, client);
    await tester.pumpAndSettle();
    final baseline = client.refreshCalls;

    await tester.pump(const Duration(seconds: 61));
    await tester.pump();
    expect(client.refreshCalls, baseline + 1);
    await _dispose(tester);
  });

  testWidgets('热门：收藏切换、只看收藏过滤与空收藏提示', (tester) async {
    final client = _FakeNewsClient()
      ..hot = (cursor, importantOnly) async => _page(_articles(2));
    await _pump(tester, client, channel: 1);
    await tester.pumpAndSettle();
    expect(find.text('文章 0'), findsOneWidget);
    expect(find.text('文章 1'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('newsFavorite-a1')));
    await tester.pump();
    expect(find.byTooltip('取消收藏'), findsOneWidget);
    expect(find.text('已读'), findsNothing);

    await tester.tap(find.text('只看收藏'));
    await tester.pump();
    expect(find.text('文章 1'), findsOneWidget);
    expect(find.text('文章 0'), findsNothing);

    await tester.tap(find.byKey(const ValueKey<String>('newsFavorite-a1')));
    await tester.pump();
    expect(find.text('暂无收藏'), findsOneWidget);
    expect(find.text('点击资讯卡片上的收藏图标，收藏后在这里查看'), findsOneWidget);

    await tester.tap(find.text('只看收藏'));
    await tester.pump();
    expect(find.text('文章 0'), findsOneWidget);
    expect(find.text('文章 1'), findsOneWidget);
    await _dispose(tester);
  });

  testWidgets('热门：点击卡片进入正文时记录已读并显示已读标签', (tester) async {
    final client = _FakeNewsClient()
      ..hot = (cursor, importantOnly) async => _page([
        _article('a0', '可读文章', url: 'https://example.com/abc123.shtml'),
        _article('a1', '未读文章', url: 'https://example.com/other.shtml'),
      ]);
    tester.view.physicalSize = const Size(400, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (context, state) => const NewsPage()),
        GoRoute(
          path: '/news/view',
          builder: (context, state) => const Scaffold(body: Text('资讯正文页')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hithinkClientProvider.overrideWithValue(client),
          newsChannelProvider.overrideWith(() => _InMemoryChannelController(1)),
          newsMarksProvider.overrideWith(_FakeNewsMarksController.new),
        ],
        child: MaterialApp.router(theme: AppTheme.dark(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('已读'), findsNothing);

    await tester.tap(find.text('可读文章'));
    await tester.pumpAndSettle();
    expect(find.text('资讯正文页'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('已读'), findsOneWidget);
    expect(find.text('未读文章'), findsOneWidget);
    await _dispose(tester);
  });

  testWidgets('快讯：点击进入外链时记录已读，id 带 flash 命名空间', (tester) async {
    final client = _FakeNewsClient()
      ..flash = (tagId, seq) async => [_flashItem('f1', '1')];
    tester.view.physicalSize = const Size(400, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (context, state) => const NewsPage()),
        GoRoute(
          path: '/news/web',
          builder: (context, state) => const Scaffold(body: Text('外链正文页')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hithinkClientProvider.overrideWithValue(client),
          newsChannelProvider.overrideWith(() => _InMemoryChannelController(0)),
          newsMarksProvider.overrideWith(_FakeNewsMarksController.new),
        ],
        child: MaterialApp.router(theme: AppTheme.dark(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('已读'), findsNothing);

    await tester.tap(find.text('快讯标题 f1'));
    await tester.pumpAndSettle();
    expect(find.text('外链正文页'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('已读'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(NewsPage)),
      listen: false,
    );
    final marks = container.read(newsMarksProvider).valueOrNull!;
    expect(marks.isRead('flash:f1'), isTrue);
    expect(marks.isRead('f1'), isFalse);
    await _dispose(tester);
  });

  testWidgets('大字体（1.3×）资讯页窄屏不溢出', (tester) async {
    useTextScale13(tester);
    final client = _FakeNewsClient()
      ..flash = (tagId, seq) async => [_flashItem('f1', '1')];
    await _pump(tester, client, size: const Size(320, 640));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await _dispose(tester);
  });
}
