import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/app_error.dart';
import '../../../../core/models/stock_notice.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/tokens/tokens.dart';
import '../../../../shared/widgets/app_filter_chip.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../news/application/news_providers.dart';
import '../../../news/data/news_marks_store.dart';
import '../../../news/presentation/widgets/news_meta_tag.dart';
import '../../application/stock_notice_providers.dart';
import '../../../../shared/widgets/max_content_width.dart';

/// 个股详情「资讯」Tab 里的「公告」卡片：最近 4 条 + 查看全部。
///
/// 全量列表在 [StockNoticesPage]（分类筛选 + 游标分页），点条目进入公告解读页。
class StockNoticesSection extends ConsumerWidget {
  const StockNoticesSection({super.key, required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final query = (thscode: thscode, classify: 'all');
    final async = ref.watch(stockNoticesProvider(query));
    return SectionCard(
      title: L10n.current.stockNoticesTitle,
      trailing: SectionActionButton(
        label: L10n.current.commonViewAll,
        onPressed: () => context.push('/stock/$thscode/notices'),
      ),
      child: async.when(
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
          child: Center(child: AppSpinner()),
        ),
        error: (error, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              error is AppError
                  ? error.userMessage
                  : L10n.current.stockNoticesLoadFailed,
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
            TextButton(
              onPressed: () => ref.invalidate(stockNoticesProvider(query)),
              child: Text(L10n.current.stockNoticesReload),
            ),
          ],
        ),
        data: (feed) {
          if (feed.items.isEmpty) {
            return Text(
              L10n.current.stockNoticesEmpty,
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (index, item) in feed.items.take(4).indexed) ...[
                if (index > 0) Divider(color: palette.line),
                _NoticeRow(item: item),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _NoticeRow extends ConsumerWidget {
  const _NoticeRow({required this.item});

  final StockNotice item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final fallback = (item.guid ?? '').isNotEmpty
        ? item.guid!
        : (item.pcUrl ?? '');
    final markId = scopedNewsMarkId('notice', item.seq, fallback: fallback);
    final marks = ref.watch(newsMarksProvider).valueOrNull ?? const NewsMarks();
    final isRead = marks.isRead(markId);
    return InkWell(
      onTap: () {
        ref.read(newsMarksProvider.notifier).markRead(markId);
        context.push('/news/notice', extra: item.seq);
      },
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
                  color: isRead ? palette.muted : palette.text,
                  fontWeight: isRead ? FontWeight.w500 : null,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  item.date,
                  style: textTheme.bodySmall?.copyWith(color: palette.muted),
                ),
                if (isRead)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: NewsMetaTag(
                      text: L10n.current.stockNoticesRead,
                      color: palette.muted,
                      background: palette.panel2,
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

/// 公告全量列表：分类 chips + 游标分页。
class StockNoticesPage extends ConsumerStatefulWidget {
  const StockNoticesPage({super.key, required this.thscode});

  final String thscode;

  @override
  ConsumerState<StockNoticesPage> createState() => _StockNoticesPageState();
}

class _StockNoticesPageState extends ConsumerState<StockNoticesPage> {
  final _controller = ScrollController();
  String _classify = 'all';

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
      ref
          .read(
            stockNoticesProvider((thscode: widget.thscode, classify: _classify))
                .notifier,
          )
          .loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final query = (thscode: widget.thscode, classify: _classify);
    final async = ref.watch(stockNoticesProvider(query));
    return Scaffold(
      appBar: AppBar(title: Text(L10n.current.stockNoticesTitle)),
      body: MaxContentWidth(
        child: async.when(
          loading: () => LoadingView(message: L10n.current.stockNoticesLoading),
          error: (error, _) => ErrorView(
            error: error is AppError ? error : const UnknownError(),
            onRetry: () => ref.invalidate(stockNoticesProvider(query)),
          ),
          data: (feed) {
            final types = feed.types;
            return Column(
              children: [
                if (types.isNotEmpty)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.page,
                      vertical: AppSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        for (final type in types)
                          Padding(
                            padding: const EdgeInsets.only(
                              right: AppSpacing.xs,
                            ),
                            child: AppFilterChip(
                              label: type.name,
                              fontSize: 11,
                              selected: type.value == _classify,
                              onTap: () =>
                                  setState(() => _classify = type.value),
                            ),
                          ),
                      ],
                    ),
                  ),
                Expanded(
                  child: feed.items.isEmpty
                      ? EmptyView(
                          title: L10n.current.stockNoticesEmpty,
                          message: L10n.current.stockNoticesEmptyFilterHint,
                        )
                      : ListView.separated(
                          controller: _controller,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.page,
                            vertical: AppSpacing.md,
                          ),
                          itemCount: feed.items.length + (feed.hasMore ? 1 : 0),
                          separatorBuilder: (_, _) =>
                              Divider(height: 1, color: palette.line),
                          itemBuilder: (context, index) {
                            if (index >= feed.items.length) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.lg,
                                ),
                                child: Center(
                                  child: feed.loadingMore
                                      ? const AppSpinner()
                                      : const SizedBox.shrink(),
                                ),
                              );
                            }
                            return _NoticeRow(item: feed.items[index]);
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
