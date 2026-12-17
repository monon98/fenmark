import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/fund_extra.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/state_views.dart';
import '../../news/application/news_providers.dart';
import '../../news/data/news_marks_store.dart';
import '../../news/presentation/widgets/news_meta_tag.dart';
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
    final l10n = L10n.current;
    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: Text(l10n.fundNewsTitle)),
      body: MaxContentWidth(
        child: ref
            .watch(fundNewsProvider(widget.thscode))
            .when(
              loading: () => LoadingView(message: l10n.fundNewsLoading),
              error: (error, _) => ErrorView(
                error: error is AppError ? error : const NetworkError(),
                onRetry: () => ref.invalidate(fundNewsProvider(widget.thscode)),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return EmptyView(
                    title: l10n.fundNewsEmptyTitle,
                    message: l10n.fundNewsEmptyMessage,
                  );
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

class _FundNewsTile extends ConsumerWidget {
  const _FundNewsTile({required this.item});

  final FundNewsItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final url = item.url ?? '';
    final markId = scopedNewsMarkId('fund_news', item.id ?? '', fallback: url);
    final marks = ref.watch(newsMarksProvider).valueOrNull ?? const NewsMarks();
    final isRead = marks.isRead(markId);
    return InkWell(
      onTap: url.isEmpty
          ? null
          : () {
              ref.read(newsMarksProvider.notifier).markRead(markId);
              context.push(
                '/news/web?url=${Uri.encodeComponent(url)}'
                '&title=${Uri.encodeComponent(item.title ?? '')}',
              );
            },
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
                color: isRead ? palette.muted : palette.text,
                fontWeight: isRead ? FontWeight.w400 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if ((item.source ?? '').isNotEmpty)
                        Text(
                          item.source!,
                          style: TextStyle(
                            fontSize: AppTextStyles.microSize,
                            color: palette.muted,
                          ),
                        ),
                      Text(
                        Fmt.msDateTime(item.createdAtMs),
                        style: TextStyle(
                          fontSize: AppTextStyles.microSize,
                          color: palette.muted,
                        ),
                      ),
                      if (isRead)
                        NewsMetaTag(
                          text: l10n.fundNewsReadTag,
                          color: palette.muted,
                          background: palette.panel2,
                        ),
                    ],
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
