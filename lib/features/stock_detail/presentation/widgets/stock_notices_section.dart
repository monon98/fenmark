import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/app_error.dart';
import '../../../../core/models/stock_notice.dart';
import '../../../../shared/tokens/tokens.dart';
import '../../../../shared/widgets/app_filter_chip.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../application/stock_notice_providers.dart';

/// 个股详情「资讯」Tab 里的公告列表：分类筛选 + 分页加载。
///
/// 分类来自接口 `types[]`（全部/业绩/重大事项/其他），`value` 原样回传
/// `classify`；点击条目进入现成的公告详情解读页（`/news/notice`）。
class StockNoticesSection extends ConsumerStatefulWidget {
  const StockNoticesSection({super.key, required this.thscode});

  final String thscode;

  @override
  ConsumerState<StockNoticesSection> createState() =>
      _StockNoticesSectionState();
}

class _StockNoticesSectionState extends ConsumerState<StockNoticesSection> {
  String _classify = 'all';

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final query = (thscode: widget.thscode, classify: _classify);
    final async = ref.watch(stockNoticesProvider(query));
    return SectionCard(
      title: '公告',
      child: async.when(
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
          child: Center(child: AppSpinner()),
        ),
        error: (error, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              error is AppError ? error.userMessage : '公告加载失败，稍后重试。',
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
            TextButton(
              onPressed: () => ref.invalidate(stockNoticesProvider(query)),
              child: const Text('重新加载'),
            ),
          ],
        ),
        data: (feed) {
          if (feed.items.isEmpty) {
            return Text(
              '暂无公告',
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (feed.types.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final type in feed.types)
                        AppFilterChip(
                          label: type.name,
                          selected: type.value == _classify,
                          fontSize: 11,
                          onTap: () => setState(() => _classify = type.value),
                        ),
                    ],
                  ),
                ),
              for (final (index, item) in feed.items.indexed) ...[
                if (index > 0) Divider(color: palette.line),
                _NoticeRow(item: item),
              ],
              if (feed.hasMore)
                Center(
                  child: TextButton(
                    onPressed: feed.loadingMore
                        ? null
                        : () => ref
                              .read(stockNoticesProvider(query).notifier)
                              .loadMore(),
                    child: feed.loadingMore
                        ? const AppSpinner(size: 16)
                        : const Text('加载更多'),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({required this.item});

  final StockNotice item;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => context.push('/news/notice', extra: item.seq),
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
              item.date,
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
          ],
        ),
      ),
    );
  }
}
