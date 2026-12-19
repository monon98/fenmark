import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/news_article.dart';
import '../data/news_marks_store.dart';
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

/// 快讯栏目 `tag_id`（上游共用六个公开栏目）。
final flashTagProvider = StateProvider<int>((_) => 21103);

/// 热门话题「仅重要」开关。
final hotImportantOnlyProvider = StateProvider<bool>((_) => false);

/// 热门话题「只看收藏」开关（会话内切换，不持久化）。
final hotFavoritesOnlyProvider = StateProvider<bool>((_) => false);

/// 热门卡已读 / 收藏标记：首次读取 `app_settings`，改动即时落库。
///
/// 本地写入失败不阻断阅读与收藏状态（仍保留本次会话内的展示）。
class NewsMarksController extends AsyncNotifier<NewsMarks> {
  Future<void> _pending = Future<void>.value();

  @override
  Future<NewsMarks> build() {
    return NewsMarksStore(database: ref.watch(appDatabaseProvider)).read();
  }

  Future<void> markRead(String id) async {
    if (id.isEmpty) return;
    final current = state.valueOrNull;
    if (current == null || current.isRead(id)) return;
    final next = current.copyWith(
      readIds: _trim(<String>{...current.readIds, id}),
    );
    state = AsyncData(next);
    await _persist(next);
  }

  Future<void> toggleFavorite(String id) async {
    if (id.isEmpty) return;
    final current = state.valueOrNull;
    if (current == null) return;
    final favorites = <String>{...current.favoriteIds};
    if (!favorites.remove(id)) {
      favorites.add(id);
    }
    final next = current.copyWith(favoriteIds: _trim(favorites));
    state = AsyncData(next);
    await _persist(next);
  }

  Set<String> _trim(Set<String> ids) {
    if (ids.length <= NewsMarksStore.maxIds) return ids;
    return ids.toList().sublist(ids.length - NewsMarksStore.maxIds).toSet();
  }

  /// 串行写入，避免快速连续点击时旧值覆盖新值。
  Future<void> _persist(NewsMarks marks) {
    final store = NewsMarksStore(database: ref.read(appDatabaseProvider));
    _pending = _pending
        .then((_) => store.write(marks))
        .catchError((Object _) {});
    return _pending;
  }
}

final newsMarksProvider = AsyncNotifierProvider<NewsMarksController, NewsMarks>(
  NewsMarksController.new,
);

/// 热门话题首屏 / 翻页状态。
class NewsFeedState {
  const NewsFeedState({
    required this.articles,
    this.nextCursor,
    required this.hasMore,
    this.loadingMore = false,
    this.loadMoreError,
  });

  final List<NewsArticle> articles;

  /// 下一页游标；`hasMore=false` 时为 null。
  final String? nextCursor;
  final bool hasMore;

  /// 正在加载下一页（底部展示加载态）。
  final bool loadingMore;

  /// 最近一次加载下一页失败的原因；保留现有列表，底部给出重试。
  final Object? loadMoreError;

  bool get canLoadMore => hasMore && nextCursor != null;

  NewsFeedState copyWith({
    bool? loadingMore,
    Object? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return NewsFeedState(
      articles: articles,
      nextCursor: nextCursor,
      hasMore: hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      loadMoreError: clearLoadMoreError
          ? null
          : loadMoreError ?? this.loadMoreError,
    );
  }
}

/// 「热门话题」资讯流：上游已合并成单流，按 `cursor` 翻页。
///
/// 2026-12 起 `hot-list` 拒绝 `tab_id`（传即 `1002`），栏目过滤不可用（U-20）。
class NewsFeedController extends AutoDisposeAsyncNotifier<NewsFeedState> {
  @override
  Future<NewsFeedState> build() {
    // 更换 API Key 会重建 Dio 和客户端；显式依赖客户端，旧 Key 下的 429
    // 错误态才能随新 Key 自动重置并重新请求。
    ref.watch(hithinkClientProvider);
    return _fetchFirst();
  }

  Future<NewsFeedState> _fetchFirst() async {
    final importantOnly = ref.watch(hotImportantOnlyProvider);
    final page = await ref
        .read(hithinkClientProvider)
        .fetchHotTopics(importantOnly: importantOnly);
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

  /// 下拉刷新：保留现有列表（外层展示细进度条），失败才进入错误态。
  Future<void> refresh() async {
    final previous = state;
    state = const AsyncLoading<NewsFeedState>().copyWithPrevious(previous);
    state = await AsyncValue.guard(_fetchFirst);
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null ||
        current.loadingMore ||
        !current.canLoadMore ||
        current.loadMoreError != null) {
      return;
    }
    state = AsyncData(
      current.copyWith(loadingMore: true, clearLoadMoreError: true),
    );
    try {
      final page = await ref
          .read(hithinkClientProvider)
          .fetchHotTopics(
            cursor: current.nextCursor,
            importantOnly: ref.read(hotImportantOnlyProvider),
          );
      final latest = state.valueOrNull;
      if (latest == null || !latest.loadingMore) return;
      state = AsyncData(
        NewsFeedState(
          articles: _merge(page.articles, base: current.articles),
          nextCursor: page.nextCursor,
          hasMore: page.hasMore,
        ),
      );
    } on Object catch (error) {
      // 翻页失败保留现有列表，底部给出重试。
      final latest = state.valueOrNull;
      if (latest != null && latest.loadingMore) {
        state = AsyncData(
          latest.copyWith(loadingMore: false, loadMoreError: error),
        );
      }
    }
  }

  /// 清掉翻页错误并重新请求下一页。
  Future<void> retryLoadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.loadMoreError == null) return;
    state = AsyncData(current.copyWith(clearLoadMoreError: true));
    await loadMore();
  }
}

final newsFeedProvider =
    AsyncNotifierProvider.autoDispose<NewsFeedController, NewsFeedState>(
      NewsFeedController.new,
    );

/// 快讯列表状态：列表 + 翻页状态。
class FlashFeedState {
  const FlashFeedState({
    required this.items,
    required this.hasMore,
    this.loadingMore = false,
    this.loadMoreError,
  });

  final List<FlashItem> items;
  final bool hasMore;

  /// 正在加载下一页（底部展示加载态）。
  final bool loadingMore;

  /// 最近一次加载下一页失败的原因；保留现有列表，底部给出重试。
  final Object? loadMoreError;

  FlashFeedState copyWith({
    List<FlashItem>? items,
    bool? hasMore,
    bool? loadingMore,
    Object? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return FlashFeedState(
      items: items ?? this.items,
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      loadMoreError: clearLoadMoreError
          ? null
          : loadMoreError ?? this.loadMoreError,
    );
  }
}

/// 快讯列表，`seq` 逐页累加。
class FlashFeedController extends AutoDisposeAsyncNotifier<FlashFeedState> {
  static const int _pageSize = 20;

  String _seq = '0';

  @override
  Future<FlashFeedState> build() async {
    _seq = '0';
    final tagId = ref.watch(flashTagProvider);
    final items = await ref
        .watch(hithinkClientProvider)
        .fetchFlashList(tagId: tagId);
    _seq = items.isEmpty ? '0' : items.last.seq;
    return FlashFeedState(items: items, hasMore: items.length >= _pageSize);
  }

  /// 无感刷新：只拉「已知最新之后」的增量，静默前置到列表，不切 Loading。
  ///
  /// 失败静默（保留现有列表），不会把页面打回错误态。
  Future<void> refreshNewest() async {
    final current = state.valueOrNull;
    if (current == null || current.items.isEmpty) return;
    final items = current.items;
    final first = items.first;
    if (first.seq.isEmpty || first.createdAtMs == null) return;
    final base = first.createdAtMs! - first.createdAtMs! % 1000;
    try {
      final fresh = await ref
          .read(hithinkClientProvider)
          .refreshFlash(seq: first.seq, createTimeMs: base);
      if (fresh.isEmpty) return;
      // 等待期间页面可能已切栏目 / 下拉刷新，旧结果不再写入。
      if (!identical(state.valueOrNull, current)) return;
      final known = <String>{
        for (final item in items) ...[item.seq, item.id],
      };
      final added = <FlashItem>[
        for (final item in fresh)
          if (!known.contains(item.seq) && !known.contains(item.id)) item,
      ];
      if (added.isEmpty) return;
      state = AsyncData(current.copyWith(items: [...added, ...items]));
    } catch (_) {
      // 无感刷新失败不改状态。
    }
  }

  /// 下拉刷新：从首屏重新拉取；保留旧列表并展示细进度条。
  Future<void> refresh() async {
    _seq = '0';
    final previous = state;
    state = const AsyncLoading<FlashFeedState>().copyWithPrevious(previous);
    state = await AsyncValue.guard(build);
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null ||
        current.loadingMore ||
        current.loadMoreError != null ||
        !current.hasMore) {
      return;
    }
    final tagId = ref.read(flashTagProvider);
    state = AsyncData(
      current.copyWith(loadingMore: true, clearLoadMoreError: true),
    );
    try {
      final items = await ref
          .read(hithinkClientProvider)
          .fetchFlashList(tagId: tagId, seq: _seq);
      final latest = state.valueOrNull;
      // 等待期间切了栏目或下拉刷新：旧栏目结果丢弃。
      if (latest == null || !latest.loadingMore) return;
      if (items.isEmpty) {
        state = AsyncData(latest.copyWith(hasMore: false, loadingMore: false));
        return;
      }
      _seq = items.last.seq;
      final hasMore = items.length >= _pageSize;
      final known = <String>{for (final item in latest.items) item.id};
      state = AsyncData(
        FlashFeedState(
          items: [
            ...latest.items,
            for (final item in items)
              if (known.add(item.id)) item,
          ],
          hasMore: hasMore,
        ),
      );
    } on Object catch (error) {
      // 翻页失败保留现有列表，底部给出重试。
      final latest = state.valueOrNull;
      if (latest != null && latest.loadingMore) {
        state = AsyncData(
          latest.copyWith(loadingMore: false, loadMoreError: error),
        );
      }
    }
  }

  /// 清掉翻页错误并重新请求下一页。
  Future<void> retryLoadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.loadMoreError == null) return;
    state = AsyncData(current.copyWith(clearLoadMoreError: true));
    await loadMore();
  }
}

final flashFeedProvider =
    AsyncNotifierProvider.autoDispose<FlashFeedController, FlashFeedState>(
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
