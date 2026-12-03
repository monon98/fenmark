import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_shell.dart';
import '../../../core/config/market_clock.dart';
import '../../../core/error/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/market_controller.dart';

/// 市场页：大盘指数概览（MVP 首屏）。
class MarketPage extends ConsumerWidget {
  const MarketPage({super.key});

  /// 下拉刷新：失败时保留旧数据，只用 SnackBar 提示，避免整页变成错误页。
  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    final error = await ref
        .read(marketViewControllerProvider.notifier)
        .refresh();
    if (error == null || !context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error.userMessage)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final state = ref.watch(marketViewControllerProvider);

    return Scaffold(
      appBar: const TabAppBar(title: '市场'),
      body: RefreshIndicator(
        color: palette.brand,
        onRefresh: () => _refresh(context, ref),
        child: state.when(
          loading: () => ListView(
            // 骨架也要可下拉：首屏加载时用户照样能触发刷新。
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            children: const [
              _SkeletonHeader(),
              SizedBox(height: AppSpacing.md),
              SkeletonIndexGrid(),
            ],
          ),
          error: (error, _) => ErrorView(
            error: error is AppException ? error.error : const UnknownError(),
            onRetry: () => _refresh(context, ref),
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
              _SectionHeader(title: '大盘指数', subtitle: _statusLine(view.asOf)),
              const SizedBox(height: AppSpacing.md),
              if (view.stale && view.error != null)
                StaleNotice(
                  error: view.error!,
                  onRetry: () => _refresh(context, ref),
                ),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: view.indices.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: AppSpacing.md,
                  crossAxisSpacing: AppSpacing.md,
                  // 卡片宽高比：2 列时约为 3:2，保证指数名/价格/涨跌三段不换行。
                  childAspectRatio: 1.55,
                ),
                itemBuilder: (context, index) {
                  final item = view.indices[index];
                  return _IndexCard(
                    index: item,
                    // 指数代码同样走个股详情路由：详情页会按 asset_type 解析名称。
                    onTap: () => context.push('/stock/${item.thscode}'),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              SectionCard(
                title: '关于数据',
                child: Text(
                  '点击指数卡片查看详情。行情快照来自同花顺金融数据接口，'
                  '盘中缓存 30 秒、盘后 5 分钟；无网络时展示本地缓存并提示时效。',
                  style: textTheme.bodySmall?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 顶部数据时间：`MM-dd HH:mm · 盘中/已收盘`（本地交易时钟，不含节假日日历）。
  String _statusLine(DateTime? asOf) {
    final time = Fmt.msDateTime(asOf?.millisecondsSinceEpoch);
    final phase = MarketClock.isTrading() ? '盘中' : '已收盘';
    return '$time · $phase';
  }
}

/// 首屏骨架标题行：左侧「大盘指数」，右侧数据时间。
class _SkeletonHeader extends StatelessWidget {
  const _SkeletonHeader();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        SkeletonBox(width: 88, height: 16),
        Spacer(),
        SkeletonBox(width: 132, height: 12),
      ],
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
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          title,
          style: textTheme.titleMedium?.copyWith(
            color: palette.text,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        if (subtitle != null)
          Text(
            subtitle!,
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
      ],
    );
  }
}

class _IndexCard extends StatelessWidget {
  const _IndexCard({required this.index, required this.onTap});

  final MarketIndex index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final quote = index.quote;
    final color = palette.riseFall(quote.priceChange);
    // 外层只负责阴影，内层 Material 承担裁剪与点击水波纹；
    // 阴影用 token（shadowSm 对应的 AppShadow.card），避免与 SectionCard 视觉割裂。
    return Container(
      decoration: BoxDecoration(
        borderRadius: AppRadius.lgAll,
        boxShadow: AppShadow.card(palette),
      ),
      child: Material(
        color: palette.panel,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: BorderSide(color: palette.line),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  index.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                const Spacer(),
                Text(
                  Fmt.price(quote.lastPrice),
                  style: textTheme.titleLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ChangeBadge(
                  change: quote.priceChange,
                  pct: quote.priceChangeRatioPct,
                  compact: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
