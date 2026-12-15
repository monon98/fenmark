import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/news_article.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/max_content_width.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/throttle_guard.dart';
import '../../../shared/widgets/throttled_image.dart';
import '../application/news_providers.dart';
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
        title: const Text('资讯'),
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
    return TabBar(
      controller: controller,
      onTap: (index) => ref.read(newsChannelProvider.notifier).select(index),
      tabs: const [
        Tab(text: '快讯'),
        Tab(text: '热门深度专题'),
      ],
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
    final feedAsync = ref.watch(newsFeedProvider);
    return feedAsync.when(
      skipLoadingOnReload: true,
      loading: () => const LoadingView(message: '正在加载资讯…'),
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
            child: const EmptyView(title: '暂无资讯', message: '下拉刷新，或稍后再来看看'),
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
                  itemCount: articles.length + 1,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: palette.line),
                  itemBuilder: (context, index) {
                    if (index == articles.length) {
                      return _LoadMoreFooter(
                        loading: feed.loadingMore,
                        hasMore: feed.canLoadMore,
                        error: feed.loadMoreError,
                        onRetry: () =>
                            ref.read(newsFeedProvider.notifier).retryLoadMore(),
                      );
                    }
                    return _NewsTile(article: articles[index]);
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
              '加载更多失败',
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
            TextButton(onPressed: onRetry, child: const Text('重试')),
          ],
        ),
      );
    }
    if (!hasMore) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: Text(
            '没有更多了',
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
        ),
      );
    }
    return const SizedBox(height: AppSpacing.xl);
  }
}

class _NewsTile extends StatelessWidget {
  const _NewsTile({required this.article});

  final NewsArticle article;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final meta = article.source.isEmpty
        ? article.sourceCreatedAt
        : '${article.source} · ${article.sourceCreatedAt}';
    final seq = newsEncodedSeqOf(article.url);
    final pinLabel = article.pinLabel;
    return InkWell(
      borderRadius: AppRadius.mdAll,
      onTap: seq != null
          ? () => context.push('/news/view', extra: article)
          : (isHttpUrl(article.url)
                ? () {
                    if (!blockWebUnderThrottle(context)) {
                      context.push('/news/web', extra: article.url);
                    }
                  }
                : null),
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
                      color: palette.text,
                      fontWeight: FontWeight.w600,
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
                        _MetaTag(
                          text: pinLabel,
                          color: palette.brand,
                          background: palette.brandSoft,
                        ),
                      if (article.pinned &&
                          (pinLabel == null || pinLabel.isEmpty))
                        _MetaTag(
                          text: '置顶',
                          color: palette.brand,
                          background: palette.brandSoft,
                        ),
                      if (article.important)
                        _MetaTag(
                          text: '重要',
                          color: palette.warningText,
                          background: palette.warning.withValues(alpha: 0.14),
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

class _MetaTag extends StatelessWidget {
  const _MetaTag({
    required this.text,
    required this.color,
    required this.background,
  });

  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: AppSpacing.xs),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: 1,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.smAll,
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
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
    with WidgetsBindingObserver {
  final _controller = ScrollController();
  Timer? _timer;
  bool _visible = false;
  bool _appResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // go_router 的 StatefulNavigationShell 用 TickerMode/Offstage 控制非活跃
    // 分支；左侧 Tab 都还挂着，只有当前可见的资讯 Tab 才允许跑定时刷新。
    final visible = TickerMode.valuesOf(context).enabled;
    if (_visible == visible) return;
    _visible = visible;
    _syncTimer();
    if (visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(flashFeedProvider.notifier).refreshNewest();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _controller
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (resumed == _appResumed) return;
    _appResumed = resumed;
    _syncTimer();
    if (resumed && _visible) {
      ref.read(flashFeedProvider.notifier).refreshNewest();
    }
  }

  /// 只有页面可见（当前在快讯 Tab 且 App 在前台）时才运行 60s 定时刷新。
  void _syncTimer() {
    _timer?.cancel();
    _timer = null;
    if (!_visible || !_appResumed) return;
    _timer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (!mounted) return;
      ref.read(flashFeedProvider.notifier).refreshNewest();
    });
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
      loading: () => const LoadingView(message: '正在加载资讯…'),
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
            child: const EmptyView(title: '暂无快讯', message: '下拉刷新试试'),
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
                    return _FlashTile(item: feed.items[index]);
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

class _FlashTile extends StatelessWidget {
  const _FlashTile({required this.item});

  final FlashItem item;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final summary = item.displaySummary;
    final seq = newsEncodedSeqOf(item.url);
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
              _MetaTag(
                text: '重要',
                color: palette.warningText,
                background: palette.warning.withValues(alpha: 0.14),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          item.title,
          style: textTheme.bodyLarge?.copyWith(
            color: palette.text,
            fontWeight: FontWeight.w600,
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
      onTap: seq != null
          ? () => context.push(
              '/news/view',
              extra: NewsArticle(
                id: item.id,
                title: item.title,
                url: item.url,
                source: item.source,
                sourceCreatedAt: Fmt.msDateTime(item.createdAtMs),
              ),
            )
          : (isHttpUrl(item.url)
                ? () {
                    if (!blockWebUnderThrottle(context)) {
                      context.push('/news/web', extra: item.url);
                    }
                  }
                : null),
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

  static const List<(int, String)> _tags = <(int, String)>[
    (21103, 'A股'),
    (21105, '港股'),
    (21107, '美股'),
    (33775, '期货'),
    (21111, '异动'),
    (34843, '公告'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(flashTagProvider);
    final chips = <Widget>[
      for (final (tagId, label) in _tags)
        AppFilterChip(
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
    return _FilterPillBar(
      children: [
        AppFilterChip(
          label: '仅重要',
          fontSize: 13,
          selected: importantOnly,
          onTap: () {
            ref.read(hotImportantOnlyProvider.notifier).state = !importantOnly;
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
