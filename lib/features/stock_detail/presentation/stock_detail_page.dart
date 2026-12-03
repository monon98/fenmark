import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/stock_detail_provider.dart';

/// 个股详情页：行情头部 + 盘口 + K 线占位。
class StockDetailPage extends ConsumerWidget {
  const StockDetailPage({super.key, required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final state = ref.watch(stockDetailProvider(thscode));
    final title = state.valueOrNull?.displayName ?? thscode;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: '刷新',
            onPressed: () => ref.invalidate(stockDetailProvider(thscode)),
            icon: Icon(Icons.refresh_rounded, color: palette.textSecondary),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: RefreshIndicator(
        color: palette.brand,
        onRefresh: () async => ref.invalidate(stockDetailProvider(thscode)),
        child: state.when(
          loading: () => const LoadingView(),
          error: (error, _) => ErrorView(
            error: error is AppException ? error.error : const UnknownError(),
            onRetry: () => ref.invalidate(stockDetailProvider(thscode)),
          ),
          data: (detail) {
            final quote = detail.quote;
            final color = palette.riseFall(quote?.priceChange);
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.md,
                AppSpacing.page,
                AppSpacing.xxl,
              ),
              children: [
                if (detail.stale && detail.error != null)
                  StaleNotice(
                    error: detail.error!,
                    onRetry: () => ref.invalidate(stockDetailProvider(thscode)),
                  ),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        detail.thscode,
                        style: TextStyle(color: palette.muted, fontSize: 12),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            Fmt.price(quote?.lastPrice),
                            style: TextStyle(
                              color: color,
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.xs,
                            ),
                            child: ChangeBadge(
                              change: quote?.priceChange,
                              pct: quote?.priceChangeRatioPct,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        detail.asOf == null
                            ? '数据时间未知'
                            : Fmt.freshness(detail.asOf),
                        style: TextStyle(color: palette.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SectionCard(
                  title: '盘口',
                  child: Column(
                    children: [
                      InfoRow(label: '今开', value: Fmt.price(quote?.openPrice)),
                      InfoRow(label: '最高', value: Fmt.price(quote?.highPrice)),
                      InfoRow(label: '最低', value: Fmt.price(quote?.lowPrice)),
                      InfoRow(label: '昨收', value: Fmt.price(quote?.prevPrice)),
                      InfoRow(label: '成交量', value: Fmt.compact(quote?.volume)),
                      InfoRow(
                        label: '成交额',
                        value: Fmt.compact(quote?.turnover),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                const SectionCard(
                  title: 'K 线',
                  child: Text(
                    '日 K 线（fl_chart 蜡烛图、周期与复权切换）由「工作流 C」实现，'
                    '数据接口已就绪：GET /api/a-share/prices/historical。',
                    style: TextStyle(fontSize: 12, height: 1.6),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SectionCard(
                  title: '自选',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '加入自选与分组管理由「工作流 B」实现（表结构已建好：watchlist / watchlist_items）。',
                        style: TextStyle(fontSize: 12, height: 1.6),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      OutlinedButton.icon(
                        onPressed: null,
                        icon: const Icon(Icons.star_border_rounded, size: 18),
                        label: const Text('加入自选（待工作流 B 接入）'),
                      ),
                    ],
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
