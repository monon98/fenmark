import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/news_article.dart';
import '../../../core/error/app_error.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/news_providers.dart';

/// 资讯页：三个标签（要闻 / 公司 / 市场），点条目进详情（站内）。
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
            labelColor: palette.brand,
            unselectedLabelColor: palette.muted,
            indicatorColor: palette.brand,
            tabs: [for (final tab in NewsTab.values) Tab(text: tab.label)],
          ),
        ),
        body: TabBarView(
          children: [for (final tab in NewsTab.values) _NewsList(tab: tab)],
        ),
      ),
    );
  }
}

class _NewsList extends ConsumerWidget {
  const _NewsList({required this.tab});

  final NewsTab tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    return ref
        .watch(newsFeedProvider(tab))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => ErrorView(
            error: error is AppError ? error : const NetworkError(),
            onRetry: () => ref.invalidate(newsFeedProvider(tab)),
          ),
          data: (articles) {
            if (articles.isEmpty) {
              return const EmptyView(title: '暂时没有资讯', message: '稍后下拉或切换标签看看');
            }
            return ListView.separated(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.page,
                vertical: AppSpacing.md,
              ),
              itemCount: articles.length,
              separatorBuilder: (_, _) => Divider(color: palette.line),
              itemBuilder: (context, index) =>
                  _NewsTile(article: articles[index]),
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
