import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/news_article.dart';

/// 资讯标签：要闻 / 公司 / 市场 / 快讯（快讯走独立的 `flash/list`）。
enum NewsTab {
  headlines('要闻', 1),
  company('公司', 2),
  market('市场', 3),
  flash('快讯', 0);

  const NewsTab(this.label, this.tabId);

  final String label;
  final int tabId;

  bool get isFlash => this == NewsTab.flash;
}

/// 单个标签下的资讯列表，cursor 逐页累加。
class NewsFeedController
    extends AutoDisposeFamilyAsyncNotifier<List<NewsArticle>, NewsTab> {
  String? _cursor;
  bool _hasMore = false;
  bool _loadingMore = false;

  @override
  Future<List<NewsArticle>> build(NewsTab arg) async {
    final page = await ref
        .watch(hithinkClientProvider)
        .fetchHotTopics(tabId: arg.tabId);
    _cursor = page.nextCursor;
    _hasMore = page.hasMore;
    return page.articles;
  }

  bool get hasMore => _hasMore;
  bool get loadingMore => _loadingMore;

  /// 拉下一页并追加；失败静默（页面可再次触发）。
  Future<void> loadMore() async {
    final cursor = _cursor;
    if (_loadingMore || !_hasMore || cursor == null) return;
    _loadingMore = true;
    try {
      final page = await ref
          .read(hithinkClientProvider)
          .fetchHotTopics(tabId: arg.tabId, cursor: cursor);
      _cursor = page.nextCursor;
      _hasMore = page.hasMore;
      final current = state.valueOrNull ?? const <NewsArticle>[];
      state = AsyncData([...current, ...page.articles]);
    } catch (_) {
      // 保留已加载内容；下一次滚动会重试。
    } finally {
      _loadingMore = false;
    }
  }
}

/// 资讯列表（按标签）；[NewsTab.flash] 请用 [flashFeedProvider]。
final newsFeedProvider = AsyncNotifierProvider.autoDispose
    .family<NewsFeedController, List<NewsArticle>, NewsTab>(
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
      return ref.watch(hithinkClientProvider).fetchArticleDetail(encodedSeq);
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
