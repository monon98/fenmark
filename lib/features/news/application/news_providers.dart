import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/news_article.dart';
import '../data/news_tab_prefs.dart';

/// 热门资讯栏目：`tab_id` 语义未公开，标签按实测内容近似命名。
const List<(int, String)> newsTabs = <(int, String)>[
  (1, '要闻'),
  (2, '政策'),
  (3, '市场'),
  (4, '科技'),
  (5, '专题'),
  (6, '个股'),
  (7, '海外'),
  (8, '财报'),
  (9, 'IPO'),
];

/// 资讯页当前频道：0 = 快讯，1–9 = 热门栏目 id。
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

/// 单个热门栏目的资讯流（切换频道时重新调用接口，不做跨栏目合并）。
class NewsFeedState {
  const NewsFeedState({
    required this.articles,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<NewsArticle> articles;
  final String? nextCursor;
  final bool hasMore;
}

class NewsFeedController
    extends AutoDisposeFamilyAsyncNotifier<NewsFeedState, int> {
  bool _loadingMore = false;

  bool get loadingMore => _loadingMore;

  @override
  Future<NewsFeedState> build(int tabId) async {
    final page = await ref
        .watch(hithinkClientProvider)
        .fetchHotTopics(tabId: tabId);
    return NewsFeedState(
      articles: page.articles,
      nextCursor: page.nextCursor,
      hasMore: page.hasMore,
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => build(arg));
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    final cursor = current?.nextCursor;
    if (current == null ||
        _loadingMore ||
        !current.hasMore ||
        cursor == null ||
        cursor.isEmpty) {
      return;
    }
    _loadingMore = true;
    try {
      final page = await ref
          .read(hithinkClientProvider)
          .fetchHotTopics(tabId: arg, cursor: cursor);
      state = AsyncData(
        NewsFeedState(
          articles: <NewsArticle>[...current.articles, ...page.articles],
          nextCursor: page.nextCursor,
          hasMore: page.hasMore,
        ),
      );
    } finally {
      _loadingMore = false;
    }
  }
}

final newsFeedProvider = AsyncNotifierProvider.autoDispose
    .family<NewsFeedController, NewsFeedState, int>(NewsFeedController.new);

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
