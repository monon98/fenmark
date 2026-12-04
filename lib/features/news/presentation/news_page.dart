import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/news_article.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/news_providers.dart';

/// 资讯页：两个频道——快讯（`flash/list`，下拉 + 60s 定时刷新）与
/// 热门话题（合并 `hot-list` 的 tab 1–10，本地去重排序）。
///
/// 实测 `hot-list` 的 `tab_id` 必填、无「全量」参数，所以热门话题只能并发
/// 拉各栏目首屏后合并；选择结果写入 `app_settings`，下次启动沿用。
class NewsPage extends ConsumerWidget {
  const NewsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final channel = ref.watch(newsChannelProvider).valueOrNull ?? 1;
    return Scaffold(
      appBar: AppBar(
        title: const Text('资讯'),
        bottom: _channelBar(ref, palette, channel),
      ),
      body: channel == 0
          ? const _FlashList(key: ValueKey<String>('flash'))
          : const Column(
              children: [
                _HotFilterBar(),
                Expanded(child: _NewsList(key: ValueKey<String>('hot'))),
              ],
            ),
    );
  }

  PreferredSizeWidget _channelBar(
    WidgetRef ref,
    AppPalette palette,
    int selected,
  ) {
    return PreferredSize(
      preferredSize: const Size.fromHeight(48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        child: Row(
          children: [
            _channelChip(
              ref,
              palette,
              label: '快讯',
              channel: 0,
              selected: selected == 0,
            ),
            const SizedBox(width: AppSpacing.sm),
            _channelChip(
              ref,
              palette,
              label: '热门话题',
              channel: 1,
              selected: selected != 0,
            ),
          ],
        ),
      ),
    );
  }

  Widget _channelChip(
    WidgetRef ref,
    AppPalette palette, {
    required String label,
    required int channel,
    required bool selected,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => ref.read(newsChannelProvider.notifier).select(channel),
      labelStyle: TextStyle(
        color: selected ? palette.brand : palette.muted,
        fontWeight: FontWeight.w600,
      ),
      selectedColor: palette.brandSoft,
      showCheckmark: false,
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

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ref
        .watch(newsFeedProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => ErrorView(
            error: error is AppError ? error : const UnknownError(),
            onRetry: () => ref.invalidate(newsFeedProvider),
          ),
          data: (feed) {
            final filter = ref.watch(newsHotFilterProvider);
            final articles = filter == null
                ? feed.articles
                : <NewsArticle>[
                    for (final article in feed.articles)
                      if (article.tabId == filter) article,
                  ];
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

/// 热门话题的栏目过滤条：全部 + 10 个栏目，本地过滤已合并的资讯流。
class _HotFilterBar extends ConsumerWidget {
  const _HotFilterBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final selected = ref.watch(newsHotFilterProvider);
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        children: [
          _chip(
            ref,
            palette,
            label: '全部',
            value: null,
            selected: selected == null,
          ),
          for (final tab in kNewsHotTabs)
            _chip(
              ref,
              palette,
              label: kNewsHotTabLabels[tab] ?? '栏目$tab',
              value: tab,
              selected: selected == tab,
            ),
        ],
      ),
    );
  }

  Widget _chip(
    WidgetRef ref,
    AppPalette palette, {
    required String label,
    required int? value,
    required bool selected,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.xs),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) =>
            ref.read(newsHotFilterProvider.notifier).state = value,
        labelStyle: TextStyle(
          fontSize: 12,
          color: selected ? palette.brand : palette.muted,
        ),
        selectedColor: palette.brandSoft,
        backgroundColor: palette.panel2,
        side: BorderSide(color: selected ? palette.brand : palette.line),
        showCheckmark: false,
        visualDensity: VisualDensity.compact,
      ),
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
        child: Center(
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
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
    return InkWell(
      borderRadius: AppRadius.mdAll,
      onTap: () => context.push('/news/view', extra: article),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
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
                style: textTheme.bodySmall?.copyWith(color: palette.brand),
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                if (article.pinLabel != null)
                  Container(
                    margin: const EdgeInsets.only(right: AppSpacing.sm),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: palette.brandSoft,
                      borderRadius: AppRadius.smAll,
                    ),
                    child: Text(
                      article.pinLabel!,
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.brand,
                      ),
                    ),
                  ),
                Expanded(
                  child: Text(
                    article.sourceCreatedAt,
                    style: textTheme.bodySmall?.copyWith(color: palette.muted),
                  ),
                ),
              ],
            ),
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

class _FlashListState extends ConsumerState<_FlashList> {
  final _controller = ScrollController();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
    _timer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (!mounted) return;
      ref.read(flashFeedProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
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

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ref
        .watch(flashFeedProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Column(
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
                Text(
                  item.source,
                  style: textTheme.bodySmall?.copyWith(color: palette.muted),
                ),
              ],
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
          if (item.content.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              item.content,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodyMedium?.copyWith(
                color: palette.muted,
                height: 1.6,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
