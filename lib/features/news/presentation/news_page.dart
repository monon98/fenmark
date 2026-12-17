import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/error/app_error.dart';
import '../../../core/models/news_article.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/app_tab_bar.dart';
import '../../../shared/widgets/auto_refresh.dart';
import '../../../shared/widgets/max_content_width.dart';
import '../../../shared/widgets/staggered_entry.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/throttle_guard.dart';
import '../../../shared/widgets/throttled_image.dart';
import '../application/news_providers.dart';
import '../data/news_marks_store.dart';
import 'widgets/news_meta_tag.dart';
import 'web_page.dart';

/// 资讯页：两个频道——快讯（`flash/list`，下拉 + 60s 定时刷新）、
/// 热门话题（`hot-list` 单流，`cursor` 翻页）。
///
/// 公告以个股为维度（`/api/news/notice/list` 必须带 `thscode`），已迁到
/// 个股详情「资讯」Tab，资讯页不再保留公告频道。
///
/// 上游 2026-12 起 `hot-list` 不再接受 `tab_id`，栏目过滤不可用（U-20）。
class NewsPage extends ConsumerStatefulWidget {
  const NewsPage({super.key});

  @override
  ConsumerState<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends ConsumerState<NewsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _controller;

  @override
  void initState() {
    super.initState();
    // 默认快讯；偏好加载完成前也先展示快讯，避免闪一下热门。
    _controller = TabController(
      length: 2,
      vsync: this,
      initialIndex: ref.read(newsChannelProvider).valueOrNull ?? 0,
    )..addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    if (_controller.indexIsChanging) {
      return;
    }
    final channel = ref.read(newsChannelProvider).valueOrNull ?? 0;
    if (channel != _controller.index) {
      ref.read(newsChannelProvider.notifier).select(_controller.index);
    }
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onControllerChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final channel = ref.watch(newsChannelProvider).valueOrNull ?? 0;
    if (_controller.index != channel) {
      _controller.index = channel;
    }
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: AppLayout.appBarHeight,
        title: Text(L10n.current.newsTitle),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(AppLayout.tabBarHeight),
          child: SizedBox(
            height: AppLayout.tabBarHeight,
            child: _ChannelTabBar(controller: _controller),
          ),
        ),
      ),
      body: TabBarView(
        controller: _controller,
        children: const [
          MaxContentWidth(child: _FlashList(key: ValueKey<String>('flash'))),
          MaxContentWidth(child: _NewsList(key: ValueKey<String>('hot'))),
        ],
      ),
    );
  }
}

/// 一级频道用 TabBar（快讯/热门话题），与内容区共用同一个
/// `TabController`：点标签与左右滑动都能切频道，选中结果写回偏好。
class _ChannelTabBar extends ConsumerWidget {
  const _ChannelTabBar({required this.controller});

  final TabController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppTabBar(
      controller: controller,
      onTap: (index) => ref.read(newsChannelProvider.notifier).select(index),
      labels: [L10n.current.newsTabFlash, L10n.current.newsTabHot],
    );
  }
}

class _NewsList extends ConsumerStatefulWidget {
  const _NewsList({super.key});

  @override
  ConsumerState<_NewsList> createState() => _NewsListState();
}

class _NewsListState extends ConsumerState<_NewsList> {
  final _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_controller.hasClients) return;
    if (_controller.position.extentAfter < 240) {
      ref.read(newsFeedProvider.notifier).loadMore();
    }
  }

  void _jumpToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      _controller.jumpTo(0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    ref.listen<bool>(hotImportantOnlyProvider, (_, _) => _jumpToTop());
    ref.listen<bool>(hotFavoritesOnlyProvider, (_, _) => _jumpToTop());
    final favoritesOnly = ref.watch(hotFavoritesOnlyProvider);
    final marks = ref.watch(newsMarksProvider).valueOrNull ?? const NewsMarks();
    final feedAsync = ref.watch(newsFeedProvider);
    return feedAsync.when(
      skipLoadingOnReload: true,
      loading: () => LoadingView(message: L10n.current.newsLoading),
      error: (error, _) => _RefreshableBox(
        onRefresh: () => ref.read(newsFeedProvider.notifier).refresh(),
        child: ErrorView(
          error: error is AppException ? error.error : const UnknownError(),
          onRetry: () => ref.read(newsFeedProvider.notifier).refresh(),
        ),
      ),
      data: (feed) {
        final articles = feed.articles;
        if (articles.isEmpty) {
          return _RefreshableBox(
            onRefresh: () => ref.read(newsFeedProvider.notifier).refresh(),
            child: EmptyView(
              title: L10n.current.newsEmptyTitle,
              message: L10n.current.newsEmptyMessage,
            ),
          );
        }
        final visible = favoritesOnly
            ? articles.where((a) => marks.isFavorite(a.id)).toList()
            : articles;
        if (visible.isEmpty) {
          return Column(
            children: [
              const _HotFilterBar(),
              Expanded(
                child: _RefreshableBox(
                  onRefresh: () =>
                      ref.read(newsFeedProvider.notifier).refresh(),
                  child: EmptyView(
                    title: L10n.current.newsNoFavoritesTitle,
                    message: L10n.current.newsNoFavoritesMessage,
                  ),
                ),
              ),
            ],
          );
        }
        return Column(
          children: [
            const _HotFilterBar(),
            if (feedAsync.isLoading) const _ReloadBar(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => ref.read(newsFeedProvider.notifier).refresh(),
                child: ListView.separated(
                  controller: _controller,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.page,
                    vertical: AppSpacing.sm,
                  ),
                  itemCount: visible.length + 1,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: palette.line),
                  itemBuilder: (context, index) {
                    if (index == visible.length) {
                      return _LoadMoreFooter(
                        loading: feed.loadingMore,
                        hasMore: feed.canLoadMore,
                        error: feed.loadMoreError,
                        onRetry: () =>
                            ref.read(newsFeedProvider.notifier).retryLoadMore(),
                      );
                    }
                    return StaggeredEntry(
                      index: index,
                      child: _NewsTile(article: visible[index]),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// 刷新 / 重新加载期间的细进度条：保留旧列表，不整屏切 Loading。
class _ReloadBar extends StatelessWidget {
  const _ReloadBar();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return LinearProgressIndicator(
      minHeight: 2,
      color: palette.brand,
      backgroundColor: palette.line,
    );
  }
}

/// 错误态 / 空态的可下拉刷新容器：占满视口高度且可下拉。
class _RefreshableBox extends StatelessWidget {
  const _RefreshableBox({required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [SizedBox(height: constraints.maxHeight, child: child)],
        ),
      ),
    );
  }
}

/// 列表底部翻页状态：加载中 / 失败重试 / 没有更多 / 占位。
class _LoadMoreFooter extends StatelessWidget {
  const _LoadMoreFooter({
    required this.loading,
    required this.hasMore,
    required this.error,
    required this.onRetry,
  });

  final bool loading;
  final bool hasMore;
  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(child: AppSpinner()),
      );
    }
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded, size: 16, color: palette.muted),
            const SizedBox(width: AppSpacing.xs),
            Text(
              L10n.current.newsLoadMoreFailed,
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
            TextButton(
              onPressed: onRetry,
              child: Text(L10n.current.commonRetry),
            ),
          ],
        ),
      );
    }
    if (!hasMore) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: Text(
            L10n.current.newsNoMore,
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
        ),
      );
    }
    return const SizedBox(height: AppSpacing.xl);
  }
}

class _NewsTile extends ConsumerWidget {
  const _NewsTile({required this.article});

  final NewsArticle article;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final marks = ref.watch(newsMarksProvider).valueOrNull ?? const NewsMarks();
    final isRead = marks.isRead(article.id);
    final isFavorite = marks.isFavorite(article.id);
    final meta = article.source.isEmpty
        ? article.sourceCreatedAt
        : '${article.source} · ${article.sourceCreatedAt}';
    final seq = newsEncodedSeqOf(article.url);
    final pinLabel = article.pinLabel;
    void open() {
      if (seq != null) {
        ref.read(newsMarksProvider.notifier).markRead(article.id);
        context.push('/news/view', extra: article);
      } else if (isHttpUrl(article.url) && !blockWebUnderThrottle(context)) {
        ref.read(newsMarksProvider.notifier).markRead(article.id);
        context.push('/news/web', extra: article.url);
      }
    }

    final canOpen = seq != null || isHttpUrl(article.url);
    return InkWell(
      borderRadius: AppRadius.mdAll,
      onTap: canOpen ? open : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      color: isRead ? palette.muted : palette.text,
                      fontWeight: isRead ? FontWeight.w500 : FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                  if (article.propagationChain != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      article.propagationChain!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.brand,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      if (pinLabel != null && pinLabel.isNotEmpty)
                        NewsMetaTag(
                          text: pinLabel,
                          color: palette.brand,
                          background: palette.brandSoft,
                        ),
                      if (article.pinned &&
                          (pinLabel == null || pinLabel.isEmpty))
                        NewsMetaTag(
                          text: L10n.current.newsPinned,
                          color: palette.brand,
                          background: palette.brandSoft,
                        ),
                      if (article.important)
                        NewsMetaTag(
                          text: L10n.current.newsImportant,
                          color: palette.warningText,
                          background: palette.warning.withValues(alpha: 0.14),
                        ),
                      if (isRead)
                        NewsMetaTag(
                          text: L10n.current.newsRead,
                          color: palette.muted,
                          background: palette.panel2,
                        ),
                      Expanded(
                        child: Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: palette.muted,
                          ),
                        ),
                      ),
                      IconButton(
                        key: ValueKey<String>('newsFavorite-${article.id}'),
                        tooltip: isFavorite
                            ? L10n.current.newsUnfavorite
                            : L10n.current.newsFavorite,
                        onPressed: () => ref
                            .read(newsMarksProvider.notifier)
                            .toggleFavorite(article.id),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: AppSpacing.xxl,
                          minHeight: AppSpacing.xl,
                        ),
                        visualDensity: VisualDensity.compact,
                        iconSize: 18,
                        color: isFavorite ? palette.brand : palette.muted,
                        icon: Icon(
                          isFavorite
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (article.cover.isNotEmpty) ...[
              const SizedBox(width: AppSpacing.sm),
              ThrottledImage(
                url: article.cover,
                width: 96,
                height: 64,
                borderRadius: AppRadius.mdAll,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FlashList extends ConsumerStatefulWidget {
  const _FlashList({super.key});

  @override
  ConsumerState<_FlashList> createState() => _FlashListState();
}

class _FlashListState extends ConsumerState<_FlashList>
    with AutoRefreshMixin<_FlashList> {
  final _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  @override
  Duration get autoRefreshInterval => AppConfig.newsAutoRefreshInterval;

  /// 快讯全天更新，不限定交易时段。
  @override
  bool get autoRefreshEnabled => true;

  /// 与旧实现一致：首次变为可见时也立即拉一次最新快讯。
  @override
  bool get autoRefreshOnFirstVisible => true;

  @override
  Future<void> onAutoRefresh() =>
      ref.read(flashFeedProvider.notifier).refreshNewest();

  @override
  void dispose() {
    _controller
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_controller.hasClients) return;
    if (_controller.position.extentAfter < 240) {
      ref.read(flashFeedProvider.notifier).loadMore();
    }
  }

  void _jumpToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      _controller.jumpTo(0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    ref.listen<int>(flashTagProvider, (_, _) => _jumpToTop());
    final flashAsync = ref.watch(flashFeedProvider);
    return flashAsync.when(
      skipLoadingOnReload: true,
      loading: () => LoadingView(message: L10n.current.newsLoading),
      error: (error, _) => _RefreshableBox(
        onRefresh: () => ref.read(flashFeedProvider.notifier).refresh(),
        child: ErrorView(
          error: error is AppError ? error : const UnknownError(),
          onRetry: () => ref.read(flashFeedProvider.notifier).refresh(),
        ),
      ),
      data: (feed) {
        if (feed.items.isEmpty) {
          return _RefreshableBox(
            onRefresh: () => ref.read(flashFeedProvider.notifier).refresh(),
            child: EmptyView(
              title: L10n.current.newsFlashEmptyTitle,
              message: L10n.current.newsFlashEmptyMessage,
            ),
          );
        }
        return Column(
          children: [
            const _FlashTagBar(),
            if (flashAsync.isLoading) const _ReloadBar(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => ref.read(flashFeedProvider.notifier).refresh(),
                child: ListView.separated(
                  controller: _controller,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.page,
                    vertical: AppSpacing.sm,
                  ),
                  itemCount: feed.items.length + 1,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: palette.line),
                  itemBuilder: (context, index) {
                    if (index == feed.items.length) {
                      return _LoadMoreFooter(
                        loading: feed.loadingMore,
                        hasMore: feed.hasMore,
                        error: feed.loadMoreError,
                        onRetry: () => ref
                            .read(flashFeedProvider.notifier)
                            .retryLoadMore(),
                      );
                    }
                    return StaggeredEntry(
                      index: index,
                      child: _FlashTile(item: feed.items[index]),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FlashTile extends ConsumerWidget {
  const _FlashTile({required this.item});

  final FlashItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final summary = item.displaySummary;
    final seq = newsEncodedSeqOf(item.url);
    final markId = scopedNewsMarkId(
      'flash',
      item.id,
      fallback: item.seq.isNotEmpty ? item.seq : item.url,
    );
    final marks = ref.watch(newsMarksProvider).valueOrNull ?? const NewsMarks();
    final isRead = marks.isRead(markId);
    void open() {
      if (seq != null) {
        ref.read(newsMarksProvider.notifier).markRead(markId);
        context.push(
          '/news/view',
          extra: NewsArticle(
            id: item.id,
            title: item.title,
            url: item.url,
            source: item.source,
            sourceCreatedAt: Fmt.msDateTime(item.createdAtMs),
          ),
        );
      } else if (isHttpUrl(item.url) && !blockWebUnderThrottle(context)) {
        ref.read(newsMarksProvider.notifier).markRead(markId);
        context.push('/news/web', extra: item.url);
      }
    }

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              Fmt.msDateTime(item.createdAtMs),
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
            if (item.source.isNotEmpty) ...[
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  item.source,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(color: palette.muted),
                ),
              ),
            ] else
              const Spacer(),
            if (item.important)
              NewsMetaTag(
                text: L10n.current.newsImportant,
                color: palette.warningText,
                background: palette.warning.withValues(alpha: 0.14),
              ),
            if (isRead)
              NewsMetaTag(
                text: L10n.current.newsRead,
                color: palette.muted,
                background: palette.panel2,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          item.title,
          style: textTheme.bodyLarge?.copyWith(
            color: isRead ? palette.muted : palette.text,
            fontWeight: isRead ? FontWeight.w500 : FontWeight.w600,
            height: 1.5,
          ),
        ),
        if (summary.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            summary,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyMedium?.copyWith(
              color: palette.muted,
              height: 1.6,
            ),
          ),
        ],
        if (item.tags.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final tag in item.tags)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: palette.panel2,
                    borderRadius: AppRadius.smAll,
                  ),
                  child: Text(
                    tag,
                    style: textTheme.labelSmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
    return InkWell(
      onTap: (seq != null || isHttpUrl(item.url)) ? open : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: body),
            if (item.picUrl.isNotEmpty) ...[
              const SizedBox(width: AppSpacing.sm),
              ThrottledImage(
                url: item.picUrl,
                width: 88,
                height: 64,
                borderRadius: AppRadius.mdAll,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 快讯栏目切换：A 股 / 港股 / 美股 / 期货 / 异动 / 公告。
class _FlashTagBar extends ConsumerWidget {
  const _FlashTagBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(flashTagProvider);
    final l10n = L10n.current;
    final tags = <(int, String)>[
      (21103, l10n.newsFlashTagAShare),
      (21105, l10n.newsFlashTagHk),
      (21107, l10n.newsFlashTagUs),
      (33775, l10n.newsFlashTagFutures),
      (21111, l10n.newsFlashTagAnomaly),
      (34843, l10n.newsFlashTagNotice),
    ];
    final chips = <Widget>[
      for (final (tagId, label) in tags)
        AppFilterChip(
          key: ValueKey('news-flash-filter-$tagId'),
          label: label,
          fontSize: 13,
          horizontalPadding: AppSpacing.sm,
          selected: tagId == current,
          onTap: () {
            ref.read(flashTagProvider.notifier).state = tagId;
          },
        ),
    ];
    return _FilterPillBar(justify: true, children: chips);
  }
}

/// 热门话题「仅重要」开关。
class _HotFilterBar extends ConsumerWidget {
  const _HotFilterBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final importantOnly = ref.watch(hotImportantOnlyProvider);
    final favoritesOnly = ref.watch(hotFavoritesOnlyProvider);
    final l10n = L10n.current;
    return _FilterPillBar(
      children: [
        AppFilterChip(
          label: l10n.newsImportantOnly,
          fontSize: 13,
          selected: importantOnly,
          onTap: () {
            ref.read(hotImportantOnlyProvider.notifier).state = !importantOnly;
          },
        ),
        AppFilterChip(
          label: l10n.newsFavoritesOnly,
          fontSize: 13,
          selected: favoritesOnly,
          onTap: () {
            ref.read(hotFavoritesOnlyProvider.notifier).state = !favoritesOnly;
          },
        ),
      ],
    );
  }
}

/// 子筛选胶囊行：统一左对齐，左右边距与标题、卡片内容一致。
class _FilterPillBar extends StatelessWidget {
  const _FilterPillBar({required this.children, this.justify = false});

  final List<Widget> children;

  /// 两端对齐：等宽排布并铺满整行（快讯六个栏目）；普通筛选保持左对齐气泡。
  final bool justify;

  @override
  Widget build(BuildContext context) {
    final wrap = Wrap(
      alignment: WrapAlignment.start,
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: children,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.sm,
        AppSpacing.page,
        AppSpacing.xs,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (!justify || children.isEmpty) {
            return SizedBox(width: double.infinity, child: wrap);
          }
          final isEnglish = L10n.current.localeName.toLowerCase().startsWith(
            'en',
          );
          if (isEnglish) {
            return SingleChildScrollView(
              key: const Key('news-flash-filter-scroll'),
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.xs),
                    children[i],
                  ],
                ],
              ),
            );
          }
          final count = children.length;
          final perChip =
              (constraints.maxWidth - AppSpacing.xs * (count - 1)) / count;
          final textScale = MediaQuery.textScalerOf(context).scale(1);
          // 每项仍有足够点击宽度且未放大字体时才等宽铺满；窄屏（≤320）
          // 或大字体下改为左对齐自动换行，避免胶囊被挤扁或溢出。
          if (perChip < AppSpacing.tapTarget || textScale > 1.1) {
            return SizedBox(width: double.infinity, child: wrap);
          }
          return SizedBox(
            width: double.infinity,
            child: Row(
              children: [
                for (var i = 0; i < count; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.xs),
                  Expanded(child: children[i]),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
