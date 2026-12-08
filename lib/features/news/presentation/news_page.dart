import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/news_article.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/throttle_guard.dart';
import '../../../shared/widgets/throttled_image.dart';
import '../../../core/models/fund_extra.dart';
import '../application/news_providers.dart';
import 'web_page.dart';

/// 资讯页：四个频道——快讯（`flash/list`，下拉 + 60s 定时刷新）、
/// 热门话题（`hot-list` 单流，`cursor` 翻页）、基金（自选基金 `fund/news/article-list`
/// 汇总）与公告。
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
      length: 4,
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
        title: const Text('资讯'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: _ChannelTabBar(controller: _controller),
        ),
      ),
      body: TabBarView(
        controller: _controller,
        children: const [
          _FlashList(key: ValueKey<String>('flash')),
          _NewsList(key: ValueKey<String>('hot')),
          _FundChannelList(key: ValueKey<String>('fund')),
          _NoticeEntry(key: ValueKey<String>('notice')),
        ],
      ),
    );
  }
}

/// 一级频道用 TabBar（快讯/热门话题/公告），与内容区共用同一个
/// `TabController`：点标签与左右滑动都能切频道，选中结果写回偏好。
class _ChannelTabBar extends ConsumerWidget {
  const _ChannelTabBar({required this.controller});

  final TabController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    return TabBar(
      controller: controller,
      onTap: (index) => ref.read(newsChannelProvider.notifier).select(index),
      labelColor: palette.text,
      unselectedLabelColor: palette.muted,
      labelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      unselectedLabelStyle: const TextStyle(fontSize: 15),
      indicatorSize: TabBarIndicatorSize.label,
      indicatorColor: palette.brand,
      dividerColor: palette.line,
      dividerHeight: 1,
      tabs: const [
        Tab(text: '快讯'),
        Tab(text: '热门话题'),
        Tab(text: '基金'),
        Tab(text: '公告'),
      ],
    );
  }
}

/// 「基金」频道：自选基金的资讯汇总（按发布时间倒序）。
class _FundChannelList extends ConsumerWidget {
  const _FundChannelList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    return ref
        .watch(fundNewsChannelProvider)
        .when(
          loading: () => const LoadingView(message: '正在加载基金资讯…'),
          error: (error, _) => ErrorView(
            error: error is AppException ? error.error : const UnknownError(),
            onRetry: () => ref.invalidate(fundNewsChannelProvider),
          ),
          data: (items) {
            if (items.isEmpty) {
              return const EmptyView(
                title: '暂无基金资讯',
                message: '自选里加入基金后，这里会汇总它们的资讯',
              );
            }
            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(fundNewsChannelProvider);
                await ref.read(fundNewsChannelProvider.future);
              },
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                  vertical: AppSpacing.md,
                ),
                itemCount: items.length,
                separatorBuilder: (_, _) =>
                    Divider(height: 1, color: palette.line),
                itemBuilder: (context, index) =>
                    _FundNewsTile(item: items[index]),
              ),
            );
          },
        );
  }
}

class _FundNewsTile extends StatelessWidget {
  const _FundNewsTile({required this.item});

  final FundNewsItem item;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final url = item.url ?? '';
    return InkWell(
      onTap: url.isEmpty ? null : () => _openFundNews(context, item),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.title ?? '--',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                height: 1.4,
                color: palette.text,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                if ((item.source ?? '').isNotEmpty) ...[
                  Text(
                    item.source!,
                    style: TextStyle(fontSize: 11, color: palette.muted),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Text(
                  Fmt.msDateTime(item.createdAtMs),
                  style: TextStyle(fontSize: 11, color: palette.muted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

void _openFundNews(BuildContext context, FundNewsItem item) {
  final url = item.url ?? '';
  if (url.isEmpty) {
    return;
  }
  context.push(
    '/news/web?url=${Uri.encodeComponent(url)}'
    '&title=${Uri.encodeComponent(item.title ?? '')}',
  );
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

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ref
        .watch(newsFeedProvider)
        .when(
          loading: () => const LoadingView(message: '正在加载资讯…'),
          error: (error, _) => ErrorView(
            error: error is AppException ? error.error : const UnknownError(),
            onRetry: () => ref.invalidate(newsFeedProvider),
          ),
          data: (feed) {
            final articles = feed.articles;
            if (articles.isEmpty) {
              return const EmptyView(title: '暂无资讯', message: '下拉刷新，或稍后再来看看');
            }
            return RefreshIndicator(
              onRefresh: () => ref.read(newsFeedProvider.notifier).refresh(),
              child: ListView.separated(
                controller: _controller,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                  vertical: AppSpacing.md,
                ),
                itemCount: articles.length + 1,
                separatorBuilder: (_, _) =>
                    Divider(height: 1, color: palette.line),
                itemBuilder: (context, index) {
                  if (index == articles.length) {
                    return _ListFooter(
                      loading: ref.read(newsFeedProvider.notifier).loadingMore,
                      hasMore: feed.canLoadMore,
                    );
                  }
                  return _NewsTile(article: articles[index]);
                },
              ),
            );
          },
        );
  }
}

class _ListFooter extends StatelessWidget {
  const _ListFooter({required this.loading, required this.hasMore});

  final bool loading;
  final bool hasMore;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(child: AppSpinner()),
      );
    }
    if (!hasMore) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: Text(
            '没有更多了',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: palette.muted),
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
    return InkWell(
      borderRadius: AppRadius.mdAll,
      onTap: () {
        if (newsEncodedSeqOf(article.url) != null) {
          context.push('/news/view', extra: article);
        } else if (isHttpUrl(article.url)) {
          if (!blockWebUnderThrottle(context)) {
            context.push('/news/web', extra: article.url);
          }
        }
      },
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
                      if (article.pinLabel != null)
                        _MetaTag(
                          text: article.pinLabel!,
                          color: palette.brand,
                          background: palette.brandSoft,
                        ),
                      if (article.important)
                        _MetaTag(
                          text: '重要',
                          color: palette.warning,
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller.addListener(_onScroll);
    _startTimer();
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
    if (state == AppLifecycleState.resumed) {
      _startTimer();
      ref.read(flashFeedProvider.notifier).refreshNewest();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _startTimer() {
    _timer?.cancel();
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

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ref
        .watch(flashFeedProvider)
        .when(
          loading: () => const LoadingView(message: '正在加载资讯…'),
          error: (error, _) => RefreshIndicator(
            onRefresh: () => ref.read(flashFeedProvider.notifier).refresh(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.5,
                  child: ErrorView(
                    error: error is AppError ? error : const UnknownError(),
                    onRetry: () =>
                        ref.read(flashFeedProvider.notifier).refresh(),
                  ),
                ),
              ],
            ),
          ),
          data: (items) {
            if (items.isEmpty) {
              return RefreshIndicator(
                onRefresh: () => ref.read(flashFeedProvider.notifier).refresh(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(
                      height: 320,
                      child: EmptyView(title: '暂无快讯', message: '下拉刷新试试'),
                    ),
                  ],
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: () => ref.read(flashFeedProvider.notifier).refresh(),
              child: ListView.separated(
                controller: _controller,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                  vertical: AppSpacing.md,
                ),
                itemCount: items.length,
                separatorBuilder: (_, _) =>
                    Divider(height: 1, color: palette.line),
                itemBuilder: (context, index) => _FlashTile(item: items[index]),
              ),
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
                color: palette.warning,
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

class _NoticeEntry extends ConsumerStatefulWidget {
  const _NoticeEntry({super.key});

  @override
  ConsumerState<_NoticeEntry> createState() => _NoticeEntryState();
}

class _NoticeEntryState extends ConsumerState<_NoticeEntry> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open() {
    final input = _controller.text.trim();
    if (input.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('请先粘贴公告序号或链接')));
      return;
    }
    final seq =
        RegExp(r'[?&]seq=([^&]+)').firstMatch(input)?.group(1) ??
        input.split('/').last;
    if (seq.isEmpty) return;
    FocusScope.of(context).unfocus();
    context.push('/news/notice', extra: seq);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        AppSpacing.xxl,
      ),
      children: [
        Text(
          '公告解读',
          style: textTheme.titleLarge?.copyWith(
            color: palette.text,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '平台暂未提供公告列表接口（U-9）。可粘贴公告链接或序号，查看公告要点与结构化解读。',
          style: textTheme.bodyMedium?.copyWith(
            color: palette.muted,
            height: 1.6,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        TextField(
          controller: _controller,
          textInputAction: TextInputAction.go,
          onSubmitted: (_) => _open(),
          decoration: const InputDecoration(
            labelText: '公告序号或链接',
            hintText: '如 1224738 或 https://…?seq=1224738',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton.icon(
          onPressed: _open,
          icon: const Icon(Icons.article_outlined),
          label: const Text('查看公告解读'),
        ),
      ],
    );
  }
}
