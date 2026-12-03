import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_shell.dart';
import '../../../core/config/market_clock.dart';
import '../../../core/error/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/market_controller.dart';

/// 市场页：大盘指数概览（MVP 首屏）。
class MarketPage extends ConsumerWidget {
  const MarketPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final state = ref.watch(marketViewControllerProvider);

    return Scaffold(
      appBar: const TabAppBar(title: '市场'),
      body: RefreshIndicator(
        color: palette.brand,
        onRefresh: () =>
            ref.read(marketViewControllerProvider.notifier).refresh(),
        child: state.when(
          loading: () => const LoadingView(),
          error: (error, _) => ErrorView(
            error: error is AppException ? error.error : const UnknownError(),
            onRetry: () =>
                ref.read(marketViewControllerProvider.notifier).refresh(),
          ),
          data: (view) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            children: [
              _SectionHeader(
                title: '大盘指数',
                subtitle: view.asOf == null
                    ? null
                    : '${Fmt.dateTime(view.asOf)} · ${MarketClock.isTrading() ? '盘中' : '已收盘'}',
              ),
              const SizedBox(height: AppSpacing.md),
              if (view.stale && view.error != null)
                StaleNotice(
                  error: view.error!,
                  onRetry: () =>
                      ref.read(marketViewControllerProvider.notifier).refresh(),
                ),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: view.indices.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: AppSpacing.md,
                  crossAxisSpacing: AppSpacing.md,
                  childAspectRatio: 1.55,
                ),
                itemBuilder: (context, index) =>
                    _IndexCard(index: view.indices[index]),
              ),
              const SizedBox(height: AppSpacing.lg),
              const SectionCard(
                title: '关于数据',
                child: Text(
                  '行情快照来自同花顺金融数据接口，盘中缓存 30 秒、盘后 5 分钟；'
                  '无网络时展示本地缓存并提示时效。自选股列表与个股 K 线在后续里程碑接入。',
                  style: TextStyle(fontSize: 12, height: 1.6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          title,
          style: TextStyle(
            color: palette.text,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        if (subtitle != null)
          Text(subtitle!, style: TextStyle(color: palette.muted, fontSize: 12)),
      ],
    );
  }
}

class _IndexCard extends StatelessWidget {
  const _IndexCard({required this.index});

  final MarketIndex index;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final quote = index.quote;
    final color = palette.riseFall(quote.priceChange);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            index.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: palette.textSecondary, fontSize: 13),
          ),
          const Spacer(),
          Text(
            Fmt.price(quote.lastPrice),
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Text(
                Fmt.change(quote.priceChange),
                style: TextStyle(color: color, fontSize: 12),
              ),
              const SizedBox(width: AppSpacing.sm),
              ChangeBadge(
                change: quote.priceChange,
                pct: quote.priceChangeRatioPct,
                compact: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
