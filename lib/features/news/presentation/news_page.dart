import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/news_article.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/news_providers.dart';

/// 资讯页：要闻 / 公司 / 市场 / 快讯，列表滚动到底自动加载下一页。
class NewsPage extends StatelessWidget {
  const NewsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return DefaultTabController(
      length: NewsTab.values.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('资讯'),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: palette.brand,
            unselectedLabelColor: palette.muted,
            indicatorColor: palette.brand,
            tabs: [for (final tab in NewsTab.values) Tab(text: tab.label)],
          ),
        ),
        body: TabBarView(
          children: [
            for (final tab in NewsTab.values)
              tab.isFlash ? const _FlashList() : _NewsList(tab: tab),
          ],
        ),
      ),
    );
  }
}

class _NewsList extends ConsumerStatefulWidget {
  const _NewsList({required this.tab});

  final NewsTab tab;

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
      ref.read(newsFeedProvider(widget.tab).notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ref
        .watch(newsFeedProvider(widget.tab))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => ErrorView(
            error: error is AppError ? error : const NetworkError(),
            onRetry: () => ref.invalidate(newsFeedProvider(widget.tab)),
          ),
          data: (articles) {
            if (articles.isEmpty) {
              return const EmptyView(title: '暂时没有资讯', message: '稍后下拉或切换标签看看');
            }
            final controller = ref.read(newsFeedProvider(widget.tab).notifier);
            return ListView.separated(
              controller: _controller,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.page,
                vertical: AppSpacing.md,
              ),
              itemCount: articles.length + 1,
              separatorBuilder: (_, _) => Divider(color: palette.line),
              itemBuilder: (context, index) {
                if (index == articles.length) {
                  return controller.loadingMore
                      ? const Padding(
                          padding: EdgeInsets.all(AppSpacing.lg),
                          child: Center(
                            child: SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        )
                      : const SizedBox(height: AppSpacing.xl);
                }
                return _NewsTile(article: articles[index]);
              },
            );
          },
        );
  }
}

class _FlashList extends ConsumerStatefulWidget {
  const _FlashList();

  @override
  ConsumerState<_FlashList> createState() => _FlashListState();
}

class _FlashListState extends ConsumerState<_FlashList> {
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
          error: (error, _) => ErrorView(
            error: error is AppError ? error : const NetworkError(),
            onRetry: () => ref.invalidate(flashFeedProvider),
          ),
          data: (items) {
            if (items.isEmpty) {
              return const EmptyView(title: '暂时没有快讯', message: '稍后再来看看');
            }
            return ListView.separated(
              controller: _controller,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.page,
                vertical: AppSpacing.md,
              ),
              itemCount: items.length + 1,
              separatorBuilder: (_, _) => Divider(color: palette.line),
              itemBuilder: (context, index) {
                if (index == items.length) {
                  return ref.read(flashFeedProvider.notifier).loadingMore
                      ? const Padding(
                          padding: EdgeInsets.all(AppSpacing.lg),
                          child: Center(
                            child: SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        )
                      : const SizedBox(height: AppSpacing.xl);
                }
                return _FlashTile(item: items[index]);
              },
            );
          },
        );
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
      onTap: () => context.push('/news/detail', extra: article),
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
                    margin: const EdgeInsets.only(right: AppSpacing.xs),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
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
                Text(
                  article.sourceCreatedAt,
                  style: textTheme.bodySmall?.copyWith(color: palette.muted),
                ),
              ],
            ),
          ],
        ),
      ),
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
              if (item.tags.isNotEmpty) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(
                  item.tags.first,
                  style: textTheme.labelSmall?.copyWith(color: palette.brand),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            item.title,
            style: textTheme.titleSmall?.copyWith(
              color: palette.text,
              fontWeight: FontWeight.w600,
              height: 1.5,
            ),
          ),
          if (item.content.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              item.content,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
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
