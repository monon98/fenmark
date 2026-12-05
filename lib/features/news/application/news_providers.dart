import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/news_article.dart';
import '../data/news_tab_prefs.dart';

/// 热门话题合并的栏目 id：实测 1–9 都有数据、10 为空，
/// 这里固定 1–10 一次拉首屏后在本地合并去重（官方无「全量」参数）。
const List<int> kNewsHotTabs = <int>[1, 2, 3, 4, 5, 6, 7, 8, 9, 10];

/// 栏目名称：官方未公开语义，按实测内容近似命名（10 号栏目实测为空）。
const Map<int, String> kNewsHotTabLabels = <int, String>{
  1: '要闻',
  2: '政策',
  3: '市场',
  4: '科技',
  5: '专题',
  6: '个股',
  7: '海外',
  8: '财报',
  9: 'IPO',
  10: '其他',
};

/// 热门话题的本地栏目过滤（默认「要闻」= 1）：只影响展示，不触发额外请求；
/// 选择结果写入 `app_settings.news_hot_tab`，下次进入沿用。
class NewsHotFilterController extends AsyncNotifier<int> {
  @override
  Future<int> build() {
    return NewsTabPrefs(database: ref.watch(appDatabaseProvider)).readHotTab();
  }

  Future<void> select(int tab) async {
    state = AsyncData(tab);
    await NewsTabPrefs(database: ref.read(appDatabaseProvider))
        .writeHotTab(tab);
  }
}

final newsHotFilterProvider =
    AsyncNotifierProvider<NewsHotFilterController, int>(
      NewsHotFilterController.new,
    );

/// 资讯页当前频道：0 = 快讯，1 = 热门话题。
///
/// 选择结果写入 [NewsTabPrefs]，下次启动按上次选择初始化。
class NewsChannelController extends AsyncNotifier<int> {
  @override
  Future<int> build() {
    return NewsTabPrefs(database: ref.watch(appDatabaseProvider)).read();
  }

  Future<void> select(int channel) async {
    state = AsyncData(channel);
    await NewsTabPrefs(database: ref.read(appDatabaseProvider)).write(channel);
  }
}

final newsChannelProvider = AsyncNotifierProvider<NewsChannelController, int>(
  NewsChannelController.new,
);

/// 「热门话题」资讯流：一次并发拉 [kNewsHotTabs] 首屏，按 id 去重、按时间倒序；
/// 翻页时对仍有游标的栏目继续拉下一页后合并。
class NewsFeedState {
  const NewsFeedState({
    required this.articles,
    required this.cursors,
    required this.hasMore,
  });

  final List<NewsArticle> articles;
  final Map<int, String?> cursors;
  final Map<int, bool> hasMore;

  bool get canLoadMore => hasMore.values.any((value) => value);
}

class NewsFeedController extends AutoDisposeAsyncNotifier<NewsFeedState> {
  bool _loadingMore = false;

  bool get loadingMore => _loadingMore;

  @override
  Future<NewsFeedState> build() => _fetchFirst();

  Future<NewsFeedState> _fetchFirst() async {
    final client = ref.read(hithinkClientProvider);
    Object? firstError;
    final pages = <int, NewsFeedPage>{};
    await Future.wait(<Future<void>>[
      for (final tab in kNewsHotTabs)
        () async {
          try {
            pages[tab] = await client.fetchHotTopics(tabId: tab);
          } on Object catch (error) {
            firstError ??= error;
          }
        }(),
    ]);
    if (pages.isEmpty) {
      throw firstError ?? const FormatException('资讯加载失败');
    }
    final cursors = <int, String?>{};
    final hasMore = <int, bool>{};
    for (final entry in pages.entries) {
      cursors[entry.key] = entry.value.nextCursor;
      hasMore[entry.key] = entry.value.hasMore;
    }
    return NewsFeedState(
      articles: _merge(<NewsArticle>[
        for (final page in pages.values) ...page.articles,
      ]),
      cursors: cursors,
      hasMore: hasMore,
    );
  }

  List<NewsArticle> _merge(
    List<NewsArticle> incoming, {
    List<NewsArticle>? base,
  }) {
    final merged = <NewsArticle>[...?base];
    final seen = <String>{for (final article in merged) _keyOf(article)};
    for (final article in incoming) {
      if (seen.add(_keyOf(article))) merged.add(article);
    }
    merged.sort((a, b) => b.sourceCreatedAt.compareTo(a.sourceCreatedAt));
    return merged;
  }

  static String _keyOf(NewsArticle article) =>
      article.id.isNotEmpty ? article.id : article.url;

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetchFirst);
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || _loadingMore || !current.canLoadMore) return;
    final tabs = <int>[
      for (final tab in kNewsHotTabs)
        if (current.hasMore[tab] == true && current.cursors[tab] != null) tab,
    ];
    if (tabs.isEmpty) return;
    _loadingMore = true;
    try {
      final client = ref.read(hithinkClientProvider);
      final pages = <int, NewsFeedPage>{};
      await Future.wait(<Future<void>>[
        for (final tab in tabs)
          () async {
            try {
              pages[tab] = await client.fetchHotTopics(
                tabId: tab,
                cursor: current.cursors[tab],
              );
            } on Object {
              // 单栏目翻页失败不影响其余栏目。
            }
          }(),
      ]);
      final cursors = Map<int, String?>.of(current.cursors);
      final hasMore = Map<int, bool>.of(current.hasMore);
      for (final entry in pages.entries) {
        cursors[entry.key] = entry.value.nextCursor;
        hasMore[entry.key] = entry.value.hasMore;
      }
      state = AsyncData(
        NewsFeedState(
          articles: _merge(<NewsArticle>[
            for (final page in pages.values) ...page.articles,
          ], base: current.articles),
          cursors: cursors,
          hasMore: hasMore,
        ),
      );
    } finally {
      _loadingMore = false;
    }
  }
}

final newsFeedProvider =
    AsyncNotifierProvider.autoDispose<NewsFeedController, NewsFeedState>(
      NewsFeedController.new,
    );

/// 快讯列表，seq 逐页累加。
class FlashFeedController extends AutoDisposeAsyncNotifier<List<FlashItem>> {
  String _seq = '0';
  bool _hasMore = true;
  bool _loadingMore = false;

  @override
  Future<List<FlashItem>> build() async {
    final items = await ref.watch(hithinkClientProvider).fetchFlashList();
    _seq = items.isEmpty ? '0' : items.last.seq;
    _hasMore = items.length >= 20;
    return items;
  }

  /// 无感刷新：只拉「已知最新之后」的增量，静默前置到列表，不切 Loading。
  ///
  /// 失败静默（保留现有列表），不会把页面打回错误态。
  Future<void> refreshNewest() async {
    final current = state.valueOrNull;
    if (current == null || current.isEmpty) return;
    final first = current.first;
    if (first.seq.isEmpty || first.createdAtMs == null) return;
    final base = first.createdAtMs! - first.createdAtMs! % 1000;
    try {
      final fresh = await ref
          .read(hithinkClientProvider)
          .refreshFlash(seq: first.seq, createTimeMs: base);
      if (fresh.isEmpty) return;
      final known = {for (final item in current) item.seq};
      final added = <FlashItem>[
        for (final item in fresh)
          if (!known.contains(item.seq)) item,
      ];
      if (added.isEmpty) return;
      state = AsyncData([...added, ...current]);
    } catch (_) {
      // 无感刷新失败不改状态。
    }
  }

  /// 下拉刷新：从首屏重新拉取。
  Future<void> refresh() async {
    _seq = '0';
    _hasMore = true;
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }

  bool get hasMore => _hasMore;
  bool get loadingMore => _loadingMore;

  Future<void> loadMore() async {
    if (_loadingMore || !_hasMore) return;
    _loadingMore = true;
    try {
      final items = await ref
          .read(hithinkClientProvider)
          .fetchFlashList(seq: _seq);
      if (items.isEmpty) {
        _hasMore = false;
      } else {
        _seq = items.last.seq;
        _hasMore = items.length >= 20;
        final current = state.valueOrNull ?? const <FlashItem>[];
        state = AsyncData([...current, ...items]);
      }
    } catch (_) {
      // 保留已加载内容。
    } finally {
      _loadingMore = false;
    }
  }
}

final flashFeedProvider =
    AsyncNotifierProvider.autoDispose<FlashFeedController, List<FlashItem>>(
      FlashFeedController.new,
    );

/// 个股新闻页标题：优先个股名称，名称不可得时退回代码。
final stockDisplayNameProvider = FutureProvider.autoDispose
    .family<String, String>((ref, thscode) async {
      try {
        final instruments = await ref
            .watch(instrumentRepositoryProvider)
            .resolve([thscode]);
        final name = instruments[thscode]?.name.trim();
        return (name == null || name.isEmpty) ? thscode : name;
      } catch (_) {
        return thscode;
      }
    });

/// 公告详情与解读（需调用方提供公告序号 `seq`）。
final noticeDetailProvider = FutureProvider.autoDispose
    .family<NewsNoticeDetail, String>((ref, seq) {
      return ref.watch(hithinkClientProvider).fetchNoticeDetail(seq);
    });

/// 资讯正文（按 URL 末段密文）。
final articleDetailProvider = FutureProvider.autoDispose
    .family<NewsArticleDetail, String>((ref, encodedSeq) {
      return ref
          .watch(hithinkClientProvider)
          .fetchArticleDetailWithFallback(encodedSeq);
    });

/// 个股新闻，offset 逐页累加。
class StockNewsController
    extends AutoDisposeFamilyAsyncNotifier<List<StockNewsItem>, String> {
  String? _offset;
  bool _hasMore = false;
  bool _loadingMore = false;

  @override
  Future<List<StockNewsItem>> build(String arg) async {
    final page = await ref.watch(hithinkClientProvider).fetchStockTimeline(arg);
    _offset = page.nextOffset;
    _hasMore = page.hasMore;
    return page.items;
  }

  bool get hasMore => _hasMore;
  bool get loadingMore => _loadingMore;

  Future<void> loadMore() async {
    final offset = _offset;
    if (_loadingMore || !_hasMore || offset == null) return;
    _loadingMore = true;
    try {
      final page = await ref
          .read(hithinkClientProvider)
          .fetchStockTimeline(arg, offset: offset);
      _offset = page.nextOffset;
      _hasMore = page.hasMore;
      final current = state.valueOrNull ?? const <StockNewsItem>[];
      state = AsyncData([...current, ...page.items]);
    } catch (_) {
      // 保留已加载内容。
    } finally {
      _loadingMore = false;
    }
  }
}

final stockNewsProvider = AsyncNotifierProvider.autoDispose
    .family<StockNewsController, List<StockNewsItem>, String>(
      StockNewsController.new,
    );
