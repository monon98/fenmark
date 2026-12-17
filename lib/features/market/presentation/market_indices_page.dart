import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/market_indices.dart';
import '../../../core/error/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/numeric.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/market_controller.dart';
import '../../../shared/widgets/top_toast.dart';
import '../../../shared/widgets/max_content_width.dart';
import '../../../l10n/l10n.dart';

/// 「全部大盘指数」：首页网格只展示勾选的一部分，这里永远展示全量。
class MarketIndicesPage extends ConsumerWidget {
  const MarketIndicesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final state = ref.watch(marketViewControllerProvider);

    Future<void> refresh() async {
      final error = await ref
          .read(marketViewControllerProvider.notifier)
          .refresh();
      if (error != null && context.mounted) {
        showAppNotice(context, error.userMessage, success: false);
      }
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(L10n.current.marketSpecialAllMarketIndices),
      ),
      body: MaxContentWidth(
        child: RefreshIndicator(
          color: palette.brand,
          onRefresh: refresh,
          child: state.when(
            loading: () => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [SizedBox(height: 120), LoadingView()],
            ),
            error: (error, _) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                ErrorView(
                  error: error is AppException
                      ? error.error
                      : const UnknownError(),
                  onRetry: refresh,
                ),
              ],
            ),
            data: (view) {
              final byCode = <String, MarketIndex>{
                for (final item in view.indices) item.thscode: item,
              };
              final items = [
                for (final def in kMarketIndices)
                  if (byCode[def.code] != null) byCode[def.code]!,
              ];
              return ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  AppSpacing.xxl,
                ),
                itemCount: items.length + 1,
                separatorBuilder: (_, _) =>
                    Divider(height: 1, color: palette.line),
                itemBuilder: (context, index) {
                  if (index == items.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.lg),
                      child: Text(
                        L10n.current.marketSpecialMarketIndicesFootnote(
                          items.length,
                        ),
                        style: textTheme.bodySmall?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                    );
                  }
                  final item = items[index];
                  final quote = item.quote;
                  return InkWell(
                    onTap: () => context.push('/stock/${item.thscode}'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: palette.text,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.thscode,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: palette.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                Fmt.price(quote.lastPrice),
                                style: tabular(
                                  textTheme.titleMedium?.copyWith(
                                    color: palette.riseFall(quote.priceChange),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              ChangeBadge(
                                change: quote.priceChange,
                                pct: quote.priceChangeRatioPct,
                                compact: true,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
