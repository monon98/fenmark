import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/fund.dart';
import '../../../core/models/instrument.dart';
import '../../../core/models/quote.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/state_views.dart';
import '../../watchlist/presentation/widgets/watchlist_toggle_button.dart';
import '../application/fund_extra_providers.dart';
import '../application/fund_providers.dart';
import 'fund_extra_sections.dart';
import 'fund_compare_page.dart';

/// 基金详情：快照 + 概览（收益/回撤/净值走势）/ 持仓（十大/资产/行业/持有人）
/// / 评价（诊断/韧性/指标历史）/ 资料（档案/经理/公司/财务/分红/资讯）。
class FundDetailPage extends ConsumerWidget {
  const FundDetailPage({super.key, required this.thscode, this.name});

  final String thscode;
  final String? name;

  void _invalidateAll(WidgetRef ref) {
    ref.invalidate(fundSnapshotProvider(thscode));
    ref.invalidate(fundProfileProvider(thscode));
    ref.invalidate(fundHoldingsProvider(thscode));
    ref.invalidate(fundReturnsProvider(thscode));
    ref.invalidate(fundDrawdownsProvider(thscode));
    ref.invalidate(fundAssetAllocationProvider(thscode));
    ref.invalidate(fundIndustryAllocationProvider(thscode));
    ref.invalidate(fundDiagnosticsProvider(thscode));
    ref.invalidate(fundNavProvider);
    ref.invalidate(fundPriceHistoryProvider(thscode));
    ref.invalidate(fundDividendsProvider(thscode));
    ref.invalidate(fundNewsProvider(thscode));
    ref.invalidate(fundHolderSummaryProvider(thscode));
    ref.invalidate(fundTopHoldersProvider(thscode));
    ref.invalidate(fundReportDatesProvider);
    ref.invalidate(fundHoldingHistoryProvider);
    ref.invalidate(fundFinancialsProvider(thscode));
    ref.invalidate(fundIncomeStatementProvider(thscode));
    ref.invalidate(fundBalanceSheetProvider(thscode));
    ref.invalidate(fundIndicatorHistoryProvider(thscode));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final quote = ref.watch(fundSnapshotProvider(thscode));
    final profile = ref.watch(fundProfileProvider(thscode));
    final displayName = profile.valueOrNull?.name ?? name ?? thscode;

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Text(displayName),
          actions: [
            IconButton(
              tooltip: '基金对比',
              onPressed: () => context.push(
                '/fund-compare',
                extra: FundCompareArgs(
                  codes: <String>[thscode],
                  names: <String, String>{thscode: displayName},
                ),
              ),
              icon: const Icon(Icons.compare_arrows_rounded),
            ),
            IconButton(
              tooltip: '在线回测',
              onPressed: () => context.push('/fund/$thscode/backtest'),
              icon: const Icon(Icons.insights_rounded),
            ),
            IconButton(
              tooltip: '刷新',
              onPressed: () => _invalidateAll(ref),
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
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: _Header(
                name: displayName,
                thscode: thscode,
                quote: quote,
                unitNav: profile.valueOrNull?.unitNav,
              ),
            ),
            TabBar(
              labelColor: palette.brand,
              unselectedLabelColor: palette.muted,
              indicatorColor: palette.brand,
              dividerColor: palette.line,
              tabs: const [
                Tab(text: '概览'),
                Tab(text: '持仓'),
                Tab(text: '评价'),
                Tab(text: '财务'),
                Tab(text: '资料'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _OverviewTab(
                    thscode: thscode,
                    onRefresh: () => _invalidateAll(ref),
                  ),
                  _HoldingTab(thscode: thscode),
                  _RatingTab(thscode: thscode),
                  _FinanceTab(thscode: thscode),
                  _InfoTab(thscode: thscode),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverviewTab extends ConsumerWidget {
  const _OverviewTab({required this.thscode, required this.onRefresh});

  final String thscode;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () async {
        onRefresh();
        try {
          await ref.read(fundReturnsProvider(thscode).future);
        } catch (_) {
          // 错误由卡片自身展示。
        }
      },
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _ReturnsCard(returns: ref.watch(fundReturnsProvider(thscode))),
          const SizedBox(height: AppSpacing.md),
          _DrawdownsCard(drawdowns: ref.watch(fundDrawdownsProvider(thscode))),
          const SizedBox(height: AppSpacing.md),
          FundNavSection(thscode: thscode),
        ],
      ),
    );
  }
}

class _HoldingTab extends ConsumerWidget {
  const _HoldingTab({required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        _HoldingsCard(holdings: ref.watch(fundHoldingsProvider(thscode))),
        const SizedBox(height: AppSpacing.md),
        _AssetAllocationCard(
          allocation: ref.watch(fundAssetAllocationProvider(thscode)),
        ),
        const SizedBox(height: AppSpacing.md),
        _IndustryCard(
          industry: ref.watch(fundIndustryAllocationProvider(thscode)),
        ),
        const SizedBox(height: AppSpacing.md),
        FundHoldingHistorySection(thscode: thscode),
        const SizedBox(height: AppSpacing.md),
        FundHoldersSection(thscode: thscode),
      ],
    );
  }
}

class _RatingTab extends ConsumerWidget {
  const _RatingTab({required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        _DiagnosticsCard(
          diagnostics: ref.watch(fundDiagnosticsProvider(thscode)),
        ),
        const SizedBox(height: AppSpacing.md),
        FundResilienceSection(
          diagnostics: ref.watch(fundDiagnosticsProvider(thscode)),
        ),
        const SizedBox(height: AppSpacing.md),
        FundIndicatorHistorySection(thscode: thscode),
      ],
    );
  }
}

/// 资料：档案、经理、公司、财务、分红、资讯。
class _InfoTab extends ConsumerWidget {
  const _InfoTab({required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(fundProfileProvider(thscode));
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        _ProfileCard(profile: profile),
        const SizedBox(height: AppSpacing.md),
        FundTradeAndRateSection(profile: profile),
        const SizedBox(height: AppSpacing.md),
        FundNewsSection(thscode: thscode),
      ],
    );
  }
}

class _FinanceTab extends ConsumerWidget {
  const _FinanceTab({required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        FundFinancialsSection(thscode: thscode),
        const SizedBox(height: AppSpacing.md),
        FundIncomeStatementSection(thscode: thscode),
        const SizedBox(height: AppSpacing.md),
        FundBalanceSheetSection(thscode: thscode),
        const SizedBox(height: AppSpacing.md),
        FundDividendsSection(thscode: thscode),
      ],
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
    final changePct = snapshot?.priceChangeRatioPct;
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
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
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
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                price == null ? '--' : Fmt.price(price),
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: changePct == null
                      ? palette.text
                      : changePct > 0
                      ? palette.up
                      : changePct < 0
                      ? palette.down
                      : palette.flat,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (snapshot != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: ChangeBadge(
                    change: snapshot.priceChange,
                    pct: snapshot.priceChangeRatioPct,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(note, style: TextStyle(fontSize: 12, color: palette.muted)),
        ],
      ),
    );
  }
}

class _ReturnsCard extends StatelessWidget {
  const _ReturnsCard({required this.returns});

  final AsyncValue<FundReturns> returns;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final data = returns.valueOrNull;
    return SectionCard(
      title: '区间收益',
      child: _tableOrPlaceholder(
        context,
        isLoading: returns.isLoading,
        hasData: data?.hasData ?? false,
        header: const ['周期', '本基金', '同类均值', '排名'],
        rows: [
          for (final metric in data?.periods ?? const <FundPeriodMetric>[])
            [
              metric.label,
              _pct(metric.value),
              _pct(metric.peerAverage),
              metric.rank == null ? '--' : '${metric.rank}',
            ],
        ],
        signedValues: [
          for (final metric in data?.periods ?? const <FundPeriodMetric>[])
            [null, metric.value, metric.peerAverage, null],
        ],
        palette: palette,
      ),
    );
  }

  static String _pct(double? value) =>
      value == null ? '--' : Fmt.percent(value);
}

class _DrawdownsCard extends StatelessWidget {
  const _DrawdownsCard({required this.drawdowns});

  final AsyncValue<FundDrawdowns> drawdowns;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final data = drawdowns.valueOrNull;
    return SectionCard(
      title: '最大回撤',
      child: _tableOrPlaceholder(
        context,
        isLoading: drawdowns.isLoading,
        hasData: data?.hasData ?? false,
        header: const ['区间', '回撤'],
        rows: [
          for (final metric in data?.periods ?? const <FundPeriodMetric>[])
            [
              metric.label,
              metric.value == null ? '--' : Fmt.percent(metric.value),
            ],
        ],
        signedValues: [
          for (final metric in data?.periods ?? const <FundPeriodMetric>[])
            [null, metric.value],
        ],
        palette: palette,
      ),
    );
  }
}

class _DiagnosticsCard extends StatelessWidget {
  const _DiagnosticsCard({required this.diagnostics});

  final AsyncValue<FundDiagnostics> diagnostics;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final data = diagnostics.valueOrNull;
    return SectionCard(
      title: '基金诊断',
      child: diagnostics.isLoading
          ? Text('加载中…', style: TextStyle(color: palette.muted))
          : !(data?.hasData ?? false)
          ? Text('暂无诊断数据', style: TextStyle(color: palette.muted))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 36,
                      child: Text('周期', style: _caption(palette)),
                    ),
                    for (final label in const [
                      '收益',
                      '抗风险',
                      '基本面',
                      '公司',
                      '经理',
                      '综合',
                    ])
                      Expanded(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: _caption(palette),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                for (final year in data!.years) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 36,
                          child: Text(
                            '${year.year}年',
                            style: textTheme.bodySmall?.copyWith(
                              color: palette.text,
                            ),
                          ),
                        ),
                        for (final score in [
                          year.performance,
                          year.antiRisk,
                          year.fundamentals,
                          year.company,
                          year.manager,
                          year.integrate,
                        ])
                          Expanded(
                            child: Text(
                              score == null ? '--' : score.toStringAsFixed(0),
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: score == null
                                    ? palette.muted
                                    : palette.text,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (year != data.years.last)
                    Divider(height: 1, color: palette.line),
                ],
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '评分来自接口 dimensions（1/3/5 年，满分 100）。',
                  style: _caption(palette),
                ),
              ],
            ),
    );
  }

  static TextStyle _caption(AppPalette palette) =>
      TextStyle(fontSize: 11, color: palette.muted);
}

class _AssetAllocationCard extends StatelessWidget {
  const _AssetAllocationCard({required this.allocation});

  final AsyncValue<FundAssetAllocation> allocation;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final data = allocation.valueOrNull;
    final items = <(String, double?, Color)>[
      ('股票', data?.stockPct, palette.brand),
      ('债券', data?.bondPct, palette.chartSeries[0]),
      ('现金', data?.depositPct, palette.warning),
      ('其他', data?.otherPct, palette.muted),
    ];
    return SectionCard(
      title: '资产配置',
      child: allocation.isLoading
          ? Text('加载中…', style: TextStyle(color: palette.muted))
          : !(data?.hasData ?? false)
          ? Text('暂无资产配置数据', style: TextStyle(color: palette.muted))
          : Column(
              children: [
                ClipRRect(
                  borderRadius: AppRadius.smAll,
                  child: Row(
                    children: [
                      for (final (_, pct, color) in items)
                        if ((pct ?? 0) > 0)
                          Expanded(
                            flex: ((pct ?? 0) * 100).round().clamp(1, 10000),
                            child: Container(height: 10, color: color),
                          ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.lg,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final (label, pct, color) in items.where(
                      (item) => (item.$2 ?? 0) > 0,
                    ))
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$label ${pct == null ? '--' : '${pct.toStringAsFixed(2)}%'}',
                            style: TextStyle(
                              fontSize: 12,
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _IndustryCard extends StatelessWidget {
  const _IndustryCard({required this.industry});

  final AsyncValue<FundIndustryAllocation> industry;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final data = industry.valueOrNull;
    return SectionCard(
      title: '行业配置',
      trailing: data == null
          ? null
          : Text(
              '报告期 ${data.reportPeriod ?? '--'}',
              style: TextStyle(fontSize: 11, color: palette.muted),
            ),
      child: industry.isLoading
          ? Text('加载中…', style: TextStyle(color: palette.muted))
          : !(data?.hasData ?? false)
          ? Text('暂无行业配置数据', style: TextStyle(color: palette.muted))
          : Column(
              children: [
                for (final item in data!.items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 72,
                          child: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: palette.text, fontSize: 13),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: AppRadius.smAll,
                            child: LinearProgressIndicator(
                              value: ((item.ratioPct ?? 0) / 100).clamp(
                                0.0,
                                1.0,
                              ),
                              minHeight: 6,
                              backgroundColor: palette.panel2,
                              color: palette.brand,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        SizedBox(
                          width: 56,
                          child: Text(
                            item.ratioPct == null
                                ? '--'
                                : '${item.ratioPct!.toStringAsFixed(2)}%',
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 12,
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

/// 表格通用渲染：加载中 / 无数据 / 表头 + 行。
Widget _tableOrPlaceholder(
  BuildContext context, {
  required bool isLoading,
  required bool hasData,
  required List<String> header,
  required List<List<String>> rows,
  List<List<double?>> signedValues = const <List<double?>>[],
  required AppPalette palette,
}) {
  if (isLoading) {
    return Text('加载中…', style: TextStyle(color: palette.muted));
  }
  if (!hasData) {
    return Text('暂无数据', style: TextStyle(color: palette.muted));
  }
  final textTheme = Theme.of(context).textTheme;
  return Column(
    children: [
      Row(
        children: [
          for (var i = 0; i < header.length; i++)
            Expanded(
              flex: i == 0 ? 3 : 3,
              child: Text(
                header[i],
                textAlign: i == 0 ? TextAlign.start : TextAlign.end,
                style: TextStyle(fontSize: 11, color: palette.muted),
              ),
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.xs),
      for (final (r, row) in rows.indexed)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              for (var i = 0; i < row.length; i++)
                Expanded(
                  flex: i == 0 ? 3 : 3,
                  child: Text(
                    row[i],
                    textAlign: i == 0 ? TextAlign.start : TextAlign.end,
                    style: textTheme.bodySmall?.copyWith(
                      color: i == 0
                          ? palette.text
                          : _signColor(
                              palette,
                              r < signedValues.length &&
                                      i < signedValues[r].length
                                  ? signedValues[r][i]
                                  : null,
                            ),
                      fontWeight: i == 0 ? FontWeight.w500 : FontWeight.w400,
                    ),
                  ),
                ),
            ],
          ),
        ),
    ],
  );
}

class _ProfileCard extends ConsumerWidget {
  const _ProfileCard({required this.profile});

  final AsyncValue<FundProfile?> profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = profile.valueOrNull;
    final companyId = data?.companyId;
    return SectionCard(
      title: '基金档案',
      child: Column(
        children: [
          if (companyId != null)
            _CompanyLinkRow(
              companyName: data?.management ?? '--',
              onTap: () => _showCompanySheet(context, ref, companyId),
            )
          else
            InfoRow(label: '基金公司', value: data?.management ?? '--'),
          for (final manager in data?.managers ?? const <FundManagerEntry>[])
            _ManagerLinkRow(
              name: manager.name ?? '--',
              onTap: manager.managerId == null
                  ? null
                  : () => context.push('/fund/managers/${manager.managerId}'),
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
            label: '基金规模',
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

/// 「基金公司」行：点击在底部弹窗展示公司详情。
class _CompanyLinkRow extends StatelessWidget {
  const _CompanyLinkRow({required this.companyName, required this.onTap});

  final String companyName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.smAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '基金公司',
                style: TextStyle(color: palette.textSecondary, fontSize: 13),
              ),
            ),
            Flexible(
              child: Text(
                companyName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: palette.brand,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

/// 「基金经理」行：姓名点按进入经理详情，样式与基金公司一致。
class _ManagerLinkRow extends StatelessWidget {
  const _ManagerLinkRow({required this.name, this.onTap});

  final String name;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.smAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '基金经理',
                style: TextStyle(color: palette.textSecondary, fontSize: 13),
              ),
            ),
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: onTap == null ? palette.text : palette.brand,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showCompanySheet(
  BuildContext context,
  WidgetRef ref,
  String companyId,
) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppPalette.of(context).panel,
    builder: (sheetContext) => _CompanySheet(companyId: companyId),
  );
}

/// 基金公司详情弹层（`/api/fund/companies/detail`）。
class _CompanySheet extends ConsumerWidget {
  const _CompanySheet({required this.companyId});

  final String companyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final company = ref.watch(fundCompanyProvider(companyId));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: company.when(
          loading: () => const SizedBox(
            height: 140,
            child: LoadingView(message: '正在加载基金公司…'),
          ),
          error: (error, _) => ErrorView(
            error: error is AppException ? error.error : const NetworkError(),
            onRetry: () => ref.invalidate(fundCompanyProvider(companyId)),
          ),
          data: (data) => data == null
              ? const EmptyView(title: '暂无公司资料')
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '基金公司',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: palette.text,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    InfoRow(label: '公司名称', value: data.name ?? '--'),
                    InfoRow(label: '公司类型', value: data.type ?? '--'),
                    InfoRow(
                      label: '成立日期',
                      value: data.establishedDateMs == null
                          ? '--'
                          : Fmt.date(
                              DateTime.fromMillisecondsSinceEpoch(
                                data.establishedDateMs!,
                              ),
                            ),
                    ),
                    InfoRow(
                      label: '基金数量',
                      value: data.fundCount == null
                          ? '--'
                          : '${data.fundCount} 只',
                    ),
                    InfoRow(
                      label: '管理规模',
                      value: data.scale == null ? '--' : Fmt.amount(data.scale),
                    ),
                  ],
                ),
        ),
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
                const SizedBox(height: AppSpacing.sm),
                for (final item in data.items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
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
                        if (item.changePct != null) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            Fmt.percent(item.changePct),
                            style: TextStyle(
                              fontSize: 11,
                              color: (item.changePct ?? 0) >= 0
                                  ? palette.up
                                  : palette.down,
                            ),
                          ),
                        ],
                        const SizedBox(width: AppSpacing.sm),
                        SizedBox(
                          width: 64,
                          child: Text(
                            item.ratio == null
                                ? '--'
                                : '${item.ratio!.toStringAsFixed(2)}%',
                            textAlign: TextAlign.end,
                            style: TextStyle(color: palette.textSecondary),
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

/// 带符号数值的颜色：涨红 / 跌绿 / 零用中性色。
Color _signColor(AppPalette palette, double? value) {
  if (value == null) {
    return palette.textSecondary;
  }
  if (value > 0) {
    return palette.up;
  }
  if (value < 0) {
    return palette.down;
  }
  return palette.flat;
}
