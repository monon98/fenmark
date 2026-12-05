import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/news_article.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/news_providers.dart';
import 'news_detail_page.dart';
import '../../../shared/widgets/throttle_guard.dart';
import 'web_page.dart';

/// 个股详情页里的「新闻」卡片：最近 3 条 + 查看全部。
class StockNewsSection extends ConsumerWidget {
  const StockNewsSection({super.key, required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(stockNewsProvider(thscode)).valueOrNull;
    if (items == null || items.isEmpty) {
      return const SizedBox.shrink();
    }
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SectionCard(
      title: '个股新闻',
      trailing: TextButton(
        onPressed: () => context.push('/stock/$thscode/news'),
        child: const Text('查看全部'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, item) in items.take(3).indexed) ...[
            if (index > 0) Divider(color: palette.line),
            InkWell(
              onTap: () => _open(context, item),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: palette.text,
                          height: 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      Fmt.msDateTime(item.publishTimeMs),
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 个股新闻全量列表，滚动到底自动加载下一页。
class StockNewsPage extends ConsumerStatefulWidget {
  const StockNewsPage({super.key, required this.thscode});

  final String thscode;

  @override
  ConsumerState<StockNewsPage> createState() => _StockNewsPageState();
}

class _StockNewsPageState extends ConsumerState<StockNewsPage> {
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
      ref.read(stockNewsProvider(widget.thscode).notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final displayName =
        ref.watch(stockDisplayNameProvider(widget.thscode)).valueOrNull ??
        widget.thscode;
    return Scaffold(
      appBar: AppBar(title: Text('$displayName 个股新闻')),
      body: ref
          .watch(stockNewsProvider(widget.thscode))
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => ErrorView(
              error: error is AppError ? error : const NetworkError(),
              onRetry: () => ref.invalidate(stockNewsProvider(widget.thscode)),
            ),
            data: (items) {
              if (items.isEmpty) {
                return const EmptyView(title: '暂时没有新闻', message: '稍后再来看看');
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
                    return ref
                            .read(stockNewsProvider(widget.thscode).notifier)
                            .loadingMore
                        ? const Padding(
                            padding: EdgeInsets.all(AppSpacing.lg),
                            child: Center(
                              child: SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          )
                        : const SizedBox(height: AppSpacing.xl);
                  }
                  return _StockNewsTile(item: items[index]);
                },
              );
            },
          ),
    );
  }
}

class _StockNewsTile extends StatefulWidget {
  const _StockNewsTile({required this.item});

  final StockNewsItem item;

  @override
  State<_StockNewsTile> createState() => _StockNewsTileState();
}

class _StockNewsTileState extends State<_StockNewsTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final item = widget.item;
    return InkWell(
      onTap: () {
        if (_open(context, item)) return;
        setState(() => _expanded = !_expanded);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.title,
              style: textTheme.titleSmall?.copyWith(
                color: palette.text,
                fontWeight: FontWeight.w600,
                height: 1.45,
              ),
            ),
            if (item.summary.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                item.summary,
                maxLines: _expanded ? null : 2,
                overflow: _expanded ? null : TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: palette.muted,
                  height: 1.6,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                if (item.source.isNotEmpty) ...[
                  Text(
                    item.source,
                    style: textTheme.bodySmall?.copyWith(color: palette.muted),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Text(
                  Fmt.msDateTime(item.publishTimeMs),
                  style: textTheme.bodySmall?.copyWith(color: palette.muted),
                ),
                const Spacer(),
                if (NewsDetailPage.encodedSeqOf(item.url) != null)
                  Text(
                    '阅读正文 ›',
                    style: textTheme.bodySmall?.copyWith(color: palette.brand),
                  )
                else if (item.summary.isNotEmpty)
                  Text(
                    _expanded ? '收起' : '展开',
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

/// 打开正文：密文走 `article/detail`，可加载的 http(s) 链接走 App 内 WebView；
/// 两者都不满足时返回 false（留在列表就地展开摘要）。
bool _open(BuildContext context, StockNewsItem item) {
  final encoded = NewsDetailPage.encodedSeqOf(item.url);
  if (encoded == null) {
    if (!isHttpUrl(item.url)) return false;
    if (blockWebUnderThrottle(context)) return false;
    context.push('/news/web', extra: item.url);
    return true;
  }
  context.push(
    '/news/view',
    extra: NewsArticle(
      id: item.id,
      title: item.title,
      url: item.url,
      sourceCreatedAt: Fmt.msDateTime(item.publishTimeMs),
    ),
  );
  return true;
}
