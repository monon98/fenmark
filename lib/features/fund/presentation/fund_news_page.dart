import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/fund_extra.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/fund_extra_providers.dart';
import '../../../shared/widgets/max_content_width.dart';

/// 单只基金的全量资讯列表，滚动到底自动加载下一页。
///
/// 数据源 `GET /api/fund/news/article-list`，`offset` 为不透明游标。
class FundNewsListPage extends ConsumerStatefulWidget {
  const FundNewsListPage({super.key, required this.thscode});

  final String thscode;

  @override
  ConsumerState<FundNewsListPage> createState() => _FundNewsPageState();
}

class _FundNewsPageState extends ConsumerState<FundNewsListPage> {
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
      ref.read(fundNewsProvider(widget.thscode).notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('基金资讯')),
      body: MaxContentWidth(
        child: ref
            .watch(fundNewsProvider(widget.thscode))
            .when(
              loading: () => const LoadingView(message: '正在加载基金资讯…'),
              error: (error, _) => ErrorView(
                error: error is AppError ? error : const NetworkError(),
                onRetry: () => ref.invalidate(fundNewsProvider(widget.thscode)),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const EmptyView(title: '暂无基金资讯', message: '稍后再来看看');
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(fundNewsProvider(widget.thscode));
                    await ref.read(fundNewsProvider(widget.thscode).future);
                  },
                  child: ListView.separated(
                    controller: _controller,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.page,
                      vertical: AppSpacing.md,
                    ),
                    itemCount: items.length + 1,
                    separatorBuilder: (_, _) => Divider(color: palette.line),
                    itemBuilder: (context, index) {
                      if (index == items.length) {
                        return ref
                                .read(fundNewsProvider(widget.thscode).notifier)
                                .loadingMore
                            ? const Padding(
                                padding: EdgeInsets.all(AppSpacing.lg),
                                child: Center(child: AppSpinner()),
                              )
                            : const SizedBox(height: AppSpacing.xl);
                      }
                      return _FundNewsTile(item: items[index]);
                    },
                  ),
                );
              },
            ),
      ),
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
      onTap: url.isEmpty
          ? null
          : () => context.push(
              '/news/web?url=${Uri.encodeComponent(url)}'
              '&title=${Uri.encodeComponent(item.title ?? '')}',
            ),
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
                    style: TextStyle(
                      fontSize: AppTextStyles.microSize,
                      color: palette.muted,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Text(
                  Fmt.msDateTime(item.createdAtMs),
                  style: TextStyle(
                    fontSize: AppTextStyles.microSize,
                    color: palette.muted,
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
