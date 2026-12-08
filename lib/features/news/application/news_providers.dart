import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/fund_extra.dart';
import '../../../core/models/news_article.dart';
import '../../watchlist/application/watchlist_providers.dart';
import '../data/news_tab_prefs.dart';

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

/// 「基金」频道：拉取自选里最多 10 只基金的 `fund/news/article-list`，
/// 按发布时间倒序合并去重；单只基金失败不影响其余基金。
final fundNewsChannelProvider = FutureProvider.autoDispose<List<FundNewsItem>>((
  ref,
) async {
  final codes = await ref.watch(watchlistFundCodesProvider.future);
  if (codes.isEmpty) {
    return const <FundNewsItem>[];
  }
  final client = ref.watch(hithinkClientProvider);
  final batches = await Future.wait([
    for (final code in codes.take(10))
      client
          .fetchFundNews(code, limit: 8)
          .catchError((Object _) => const <FundNewsItem>[]),
  ]);
  final merged = <String, FundNewsItem>{};
  for (final batch in batches) {
    for (final item in batch) {
      final key = item.id ?? item.url ?? item.title ?? '';
      if (key.isNotEmpty) {
        merged.putIfAbsent(key, () => item);
      }
    }
  }
  final items = merged.values.toList()
    ..sort((a, b) => (b.createdAtMs ?? 0).compareTo(a.createdAtMs ?? 0));
  return items;
});

/// 热门话题首屏 / 翻页状态。
class NewsFeedState {
  const NewsFeedState({
    required this.articles,
    this.nextCursor,
    required this.hasMore,
  });

  final List<NewsArticle> articles;

  /// 下一页游标；`hasMore=false` 时为 null。
  final String? nextCursor;
  final bool hasMore;

  bool get canLoadMore => hasMore && nextCursor != null;
}

/// 「热门话题」资讯流：上游已合并成单流，按 `cursor` 翻页。
///
/// 2026-12 起 `hot-list` 拒绝 `tab_id`（传即 `1002`），栏目过滤不可用（U-20）。
class NewsFeedController extends AutoDisposeAsyncNotifier<NewsFeedState> {
  bool _loadingMore = false;

  bool get loadingMore => _loadingMore;

  @override
  Future<NewsFeedState> build() => _fetchFirst();

  Future<NewsFeedState> _fetchFirst() async {
    final page = await ref.read(hithinkClientProvider).fetchHotTopics();
    return NewsFeedState(
      articles: _merge(page.articles),
      nextCursor: page.nextCursor,
      hasMore: page.hasMore,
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
    _loadingMore = true;
    try {
      final page = await ref
          .read(hithinkClientProvider)
          .fetchHotTopics(cursor: current.nextCursor);
      state = AsyncData(
        NewsFeedState(
          articles: _merge(page.articles, base: current.articles),
          nextCursor: page.nextCursor,
          hasMore: page.hasMore,
        ),
      );
    } on Object {
      // 翻页失败保留现有列表，不把页面打回错误态。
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
    extends FamilyAsyncNotifier<List<StockNewsItem>, String> {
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

final stockNewsProvider =
    AsyncNotifierProvider.family<
      StockNewsController,
      List<StockNewsItem>,
      String
    >(StockNewsController.new);
