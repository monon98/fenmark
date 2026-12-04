import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/fund_providers.dart';

/// 场内基金涨跌幅排行（ETF/LOF，数据来自代码表 + 批量快照）。
class FundRankingPage extends ConsumerStatefulWidget {
  const FundRankingPage({super.key});

  @override
  ConsumerState<FundRankingPage> createState() => _FundRankingPageState();
}

class _FundRankingPageState extends ConsumerState<FundRankingPage> {
  bool _descending = true;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final ranking = ref.watch(fundRankingProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('基金排行'),
        actions: [
          IconButton(
            tooltip: '重新拉取',
            onPressed: () => ref.invalidate(fundRankingProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ranking.when(
        loading: () => Column(
          children: [
            const LinearProgressIndicator(),
            Expanded(
              child: Center(
                child: Text(
                  '正在拉取场内基金行情…',
                  style: TextStyle(color: palette.muted),
                ),
              ),
            ),
          ],
        ),
        error: (error, _) => ErrorView(
          error: error is AppError ? error : const NetworkError(),
          onRetry: () => ref.invalidate(fundRankingProvider),
        ),
        data: (entries) {
          if (entries.isEmpty) {
            return const EmptyView(
              title: '暂无排行数据',
              message: '稍后重试，或先检查网络与 API Key。',
            );
          }
          final ordered = _descending
              ? entries
              : entries.reversed.toList(growable: false);
          return Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: true, label: Text('涨幅榜')),
                        ButtonSegment(value: false, label: Text('跌幅榜')),
                      ],
                      selected: {_descending},
                      onSelectionChanged: (value) =>
                          setState(() => _descending = value.first),
                    ),
                    const Spacer(),
                    Text(
                      '${entries.length} 只',
                      style: TextStyle(color: palette.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  itemCount: ordered.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: palette.line),
                  itemBuilder: (context, index) =>
                      _RankRow(entry: ordered[index], rank: index + 1),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({required this.entry, required this.rank});

  final FundRankEntry entry;
  final int rank;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return InkWell(
      onTap: () =>
          context.push('/fund/${entry.fund.thscode}', extra: entry.fund.name),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '$rank',
                style: TextStyle(
                  color: rank <= 3 ? palette.brand : palette.muted,
                  fontWeight: rank <= 3 ? FontWeight.w700 : FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.fund.name.isEmpty
                        ? entry.fund.thscode
                        : entry.fund.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: palette.text),
                  ),
                  Text(
                    entry.fund.thscode,
                    style: TextStyle(color: palette.muted, fontSize: 11),
                  ),
                ],
              ),
            ),
            SizedBox(width: AppSpacing.sm),
            Text(
              Fmt.price(entry.quote.lastPrice),
              style: TextStyle(
                color: palette.text,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            SizedBox(width: AppSpacing.sm),
            ChangeBadge(
              change: entry.quote.priceChange,
              pct: entry.quote.priceChangeRatioPct,
              compact: true,
            ),
          ],
        ),
      ),
    );
  }
}
