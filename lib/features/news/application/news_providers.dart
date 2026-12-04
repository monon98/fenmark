import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/news_article.dart';

/// 合并的多标签资讯流：一次拉 tab 1–5 首屏，本地按 `tabId` 过滤。
///
/// 实测 `hot-list` 的 `tab_id` 必须显式传（不传 `1001`），且 1–9 都可用；
/// 标签语义未公开，这里只取 1–5 并以「要闻/公司/市场/科技/专题」近似展示。
class NewsFeedState {
  const NewsFeedState({
    required this.articles,
    required this.cursors,
    required this.hasMore,
  });

  final List<NewsArticle> articles;

  /// 每个标签的下一页游标。
  final Map<int, String?> cursors;
  final Map<int, bool> hasMore;

  bool get canLoadMore => hasMore.values.any((value) => value);
}

class NewsFeedController extends AutoDisposeAsyncNotifier<NewsFeedState> {
  static const tabs = [1, 2, 3, 4, 5];

  bool _loadingMore = false;

  bool get loadingMore => _loadingMore;

  @override
  Future<NewsFeedState> build() => _fetchFirstPages();

  Future<NewsFeedState> _fetchFirstPages() async {
    final client = ref.read(hithinkClientProvider);
    final pages = await Future.wait([
      for (final tab in tabs) client.fetchHotTopics(tabId: tab),
    ]);
    final cursors = <int, String?>{};
    final hasMore = <int, bool>{};
    for (var i = 0; i < tabs.length; i++) {
      cursors[tabs[i]] = pages[i].nextCursor;
      hasMore[tabs[i]] = pages[i].hasMore;
    }
    return NewsFeedState(
      articles: _merge([for (final page in pages) ...page.articles]),
      cursors: cursors,
      hasMore: hasMore,
    );
  }

  List<NewsArticle> _merge(
    List<NewsArticle> incoming, {
    List<NewsArticle>? base,
  }) {
    final merged = <NewsArticle>[...?base];
    final seen = {for (final article in merged) _keyOf(article)};
    for (final article in incoming) {
      if (seen.add(_keyOf(article))) merged.add(article);
    }
    merged.sort((a, b) => b.sourceCreatedAt.compareTo(a.sourceCreatedAt));
    return merged;
  }

  static String _keyOf(NewsArticle article) =>
      article.id.isNotEmpty ? article.id : article.url;

  /// 重新拉 1–5 的首屏（下拉刷新）。
  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetchFirstPages);
  }

  /// 各标签分别翻页后合并去重。
  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || _loadingMore || !current.canLoadMore) return;
    _loadingMore = true;
    try {
      final client = ref.read(hithinkClientProvider);
      final tabs = [
        for (final tab in NewsFeedController.tabs)
          if (current.hasMore[tab] == true && current.cursors[tab] != null) tab,
      ];
      if (tabs.isEmpty) return;
      final pages = await Future.wait([
        for (final tab in tabs)
          client.fetchHotTopics(tabId: tab, cursor: current.cursors[tab]),
      ]);
      final cursors = Map<int, String?>.of(current.cursors);
      final hasMore = Map<int, bool>.of(current.hasMore);
      for (var i = 0; i < tabs.length; i++) {
        cursors[tabs[i]] = pages[i].nextCursor;
        hasMore[tabs[i]] = pages[i].hasMore;
      }
      state = AsyncData(
        NewsFeedState(
          articles: _merge([
            for (final page in pages) ...page.articles,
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

  /// 定时/下拉刷新：从首屏重新拉取。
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
