import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/fund.dart';
import '../../../core/models/quote.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/models/instrument.dart';
import '../../../shared/tokens/tokens.dart';
import '../../watchlist/presentation/widgets/watchlist_toggle_button.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/fund_providers.dart';

/// 基金详情：快照涨跌 + 档案 + 前十大持仓。
class FundDetailPage extends ConsumerWidget {
  const FundDetailPage({super.key, required this.thscode, this.name});

  final String thscode;
  final String? name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quote = ref.watch(fundSnapshotProvider(thscode));
    final profile = ref.watch(fundProfileProvider(thscode));
    final holdings = ref.watch(fundHoldingsProvider(thscode));
    final displayName = profile.valueOrNull?.name ?? name ?? thscode;

    return Scaffold(
      appBar: AppBar(
        title: Text(displayName),
        actions: [
          IconButton(
            tooltip: '刷新',
            onPressed: () {
              ref.invalidate(fundSnapshotProvider(thscode));
              ref.invalidate(fundProfileProvider(thscode));
              ref.invalidate(fundHoldingsProvider(thscode));
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
          WatchlistToggleButton(
            thscode: thscode,
            name: displayName,
            compact: true,
            assetType: AssetType.fund,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(fundSnapshotProvider(thscode));
          ref.invalidate(fundProfileProvider(thscode));
          ref.invalidate(fundHoldingsProvider(thscode));
        },
        child: ListView(
          padding: EdgeInsets.all(AppSpacing.lg),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _Header(
              name: displayName,
              thscode: thscode,
              quote: quote,
              unitNav: profile.valueOrNull?.unitNav,
            ),
            SizedBox(height: AppSpacing.md),
            _ProfileCard(profile: profile),
            SizedBox(height: AppSpacing.md),
            _HoldingsCard(holdings: holdings),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.thscode,
    required this.quote,
    this.unitNav,
  });

  final String name;
  final String thscode;
  final AsyncValue<Quote?> quote;

  /// 场外基金没有行情快照时的净值兜底。
  final double? unitNav;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final snapshot = quote.valueOrNull;
    final price = snapshot?.lastPrice ?? unitNav;
    final String note;
    if (snapshot != null) {
      note = snapshot.timestamp == null
          ? '数据时间 --'
          : '数据时间 ${Fmt.msDateTime(snapshot.timestamp!)}';
    } else if (quote.hasError) {
      note = '实时行情暂不可用，展示最新单位净值';
    } else if (unitNav != null) {
      note = '场外基金无实时行情，展示最新单位净值';
    } else {
      note = '数据时间 --';
    }
    return Container(
      padding: EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: AppRadius.lgAll,
        boxShadow: AppShadow.card(palette),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: palette.text,
                  ),
                ),
              ),
              Text(
                thscode,
                style: TextStyle(fontSize: 12, color: palette.muted),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                price == null ? '--' : Fmt.price(price),
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: palette.text,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (snapshot != null) ...[
                SizedBox(width: AppSpacing.sm),
                Padding(
                  padding: EdgeInsets.only(bottom: 6),
                  child: ChangeBadge(
                    change: snapshot.priceChange,
                    pct: snapshot.priceChangeRatioPct,
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: AppSpacing.xs),
          Text(note, style: TextStyle(fontSize: 12, color: palette.muted)),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.profile});

  final AsyncValue<FundProfile?> profile;

  @override
  Widget build(BuildContext context) {
    final data = profile.valueOrNull;
    return SectionCard(
      title: '基金档案',
      child: Column(
        children: [
          InfoRow(label: '基金公司', value: data?.management ?? '--'),
          InfoRow(
            label: '基金经理',
            value:
                data?.managerName ?? data?.managers.firstOrNull?.name ?? '--',
          ),
          InfoRow(
            label: '成立日期',
            value: data?.estabDateMs == null
                ? '--'
                : Fmt.date(
                    DateTime.fromMillisecondsSinceEpoch(data!.estabDateMs!),
                  ),
          ),
          InfoRow(
            label: '最新规模',
            value: data?.scale == null ? '--' : Fmt.amount(data!.scale),
          ),
          InfoRow(
            label: '单位净值',
            value: data?.unitNav == null ? '--' : Fmt.price(data!.unitNav),
          ),
        ],
      ),
    );
  }
}

class _HoldingsCard extends StatelessWidget {
  const _HoldingsCard({required this.holdings});

  final AsyncValue<FundHoldings> holdings;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final data = holdings.valueOrNull;
    return SectionCard(
      title: '前十大持仓',
      child: data == null || !data.hasData
          ? Text(
              holdings.isLoading ? '加载中…' : '暂无持仓数据',
              style: TextStyle(color: palette.muted),
            )
          : Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '股票仓位 ${data.stockRatioPct?.toStringAsFixed(2) ?? '--'}% · 集中在${data.mainIndustry ?? '--'}',
                        style: TextStyle(fontSize: 12, color: palette.muted),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: AppSpacing.sm),
                for (final item in data.items)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.name ?? item.ticker ?? item.thscode,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: palette.text),
                          ),
                        ),
                        SizedBox(width: AppSpacing.sm),
                        Text(
                          item.ratio == null
                              ? '--'
                              : '${item.ratio!.toStringAsFixed(2)}%',
                          style: TextStyle(
                            color: palette.text,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        SizedBox(width: AppSpacing.md),
                        SizedBox(
                          width: 56,
                          child: Text(
                            item.changePct == null
                                ? '--'
                                : '${item.changePct! >= 0 ? '+' : ''}${item.changePct!.toStringAsFixed(2)}%',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              color: item.changePct == null
                                  ? palette.muted
                                  : palette.riseFall(item.changePct!),
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
