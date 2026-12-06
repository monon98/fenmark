import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/models/special_market.dart';
import '../../../../shared/tokens/tokens.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../market/application/special_data_providers.dart';

/// 自选页「异动解读」：当日自选股里触发异动的股票与原因。
///
/// 只做增强展示：加载中、接口失败或当日无异动时整块隐藏，不影响自选行情。
class WatchlistAnomalyCard extends ConsumerWidget {
  const WatchlistAnomalyCard({super.key, required this.codes});

  /// 已过滤的 A 股代码（批量接口对非法格式整体返回 1002）。
  final List<String> codes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (codes.isEmpty) {
      return const SizedBox.shrink();
    }
    final async = ref.watch(anomalyAnalysisStockProvider(codes.join(',')));
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (error, _) => const SizedBox.shrink(),
      data: (items) =>
          items.isEmpty ? const SizedBox.shrink() : _AnomalyList(items: items),
    );
  }
}

class _AnomalyList extends StatelessWidget {
  const _AnomalyList({required this.items});

  final List<AnomalyItem> items;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.sm,
      ),
      child: SectionCard(
        title: '异动解读',
        trailing: Text(
          '${items.length} 只',
          style: textTheme.labelSmall?.copyWith(color: palette.muted),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) Divider(color: palette.line, height: AppSpacing.lg),
              _AnomalyRow(item: items[i]),
            ],
          ],
        ),
      ),
    );
  }
}

class _AnomalyRow extends StatelessWidget {
  const _AnomalyRow({required this.item});

  final AnomalyItem item;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final title = item.stockName.isEmpty ? item.thscode : item.stockName;
    return InkWell(
      borderRadius: AppRadius.mdAll,
      onTap: () => context.push('/stock/${item.thscode}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _AnomalyTag(label: item.tagName),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      color: palette.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: palette.muted,
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              item.analysisContent,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: palette.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnomalyTag extends StatelessWidget {
  const _AnomalyTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final color = label.contains('跌')
        ? palette.down
        : (label.contains('涨') || label.contains('拉升')
              ? palette.up
              : palette.brand);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.smAll,
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
