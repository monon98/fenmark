import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/fund.dart';
import '../../../core/models/fund_extra.dart';
import '../../../core/models/quote.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/state_views.dart';
import '../../stock_detail/presentation/widgets/kline_compare_chart.dart';
import '../application/fund_extra_providers.dart';

TextStyle _mutedStyle(AppPalette palette) =>
    TextStyle(fontSize: 12, color: palette.muted);

/// 涨跌配色：`null` 中性，正/负用语义色。
Color _signColorOf(AppPalette palette, double? value) {
  if (value == null) return palette.textSecondary;
  if (value > 0) return palette.up;
  if (value < 0) return palette.down;
  return palette.flat;
}

const double _subtitleBarWidth = 3;
const double _subtitleBarHeight = 14;

/// 卡片内子标题：与个股「财务指标」分组标题一致的品牌色竖条 + 标题字。
class _CardSubtitle extends StatelessWidget {
  const _CardSubtitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.xs),
      child: Row(
        children: [
          Container(
            width: _subtitleBarWidth,
            height: _subtitleBarHeight,
            decoration: BoxDecoration(
              color: palette.brand,
              borderRadius: BorderRadius.circular(_subtitleBarWidth / 2),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            text,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: palette.text, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

String _dateLabel(int? ms) =>
    ms == null ? '--' : Fmt.date(DateTime.fromMillisecondsSinceEpoch(ms));

/// 净值/价格走势（概览）。
class FundNavSection extends ConsumerStatefulWidget {
  const FundNavSection({super.key, required this.thscode});

  final String thscode;

  @override
  ConsumerState<FundNavSection> createState() => _FundNavSectionState();
}

class _FundNavSectionState extends ConsumerState<FundNavSection> {
  bool _price = false;
  String _range = 'year';

  bool get _canPrice =>
      widget.thscode.endsWith('.SH') || widget.thscode.endsWith('.SZ');

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final List<Quote> bars;
    final AsyncValue<Object?> async;
    if (_price) {
      final history = ref.watch(fundPriceHistoryProvider(widget.thscode));
      async = history;
      bars = [
        for (final kline in history.valueOrNull ?? const [])
          if (kline.timestamp != null && kline.lastPrice != null)
            Quote(
              thscode: widget.thscode,
              timestamp: kline.timestamp,
              lastPrice: kline.lastPrice,
            ),
      ];
    } else {
      final nav = ref.watch(
        fundNavProvider((
          thscode: widget.thscode,
          range: _range,
          navType: 'unit',
        )),
      );
      async = nav;
      bars = [
        for (final point in nav.valueOrNull?.points ?? const <FundNavPoint>[])
          if (point.dateMs != null && (point.unitNav ?? point.adjNav) != null)
            Quote(
              thscode: widget.thscode,
              timestamp: point.dateMs,
              lastPrice: point.unitNav ?? point.adjNav,
            ),
      ];
    }

    return SectionCard(
      title: '净值走势',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppFilterChip(
                label: '单位净值',
                selected: !_price,
                onTap: () => setState(() => _price = false),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (_canPrice)
                AppFilterChip(
                  label: '场内价格',
                  selected: _price,
                  onTap: () => setState(() => _price = true),
                ),
              const Spacer(),
              for (final (range, label) in const [
                ('hyear', '6月'),
                ('year', '1年'),
                ('tyear', '3年'),
              ])
                Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.xs),
                  child: AppFilterChip(
                    label: label,
                    selected: !_price && _range == range,
                    onTap: () => setState(() {
                      _price = false;
                      _range = range;
                    }),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (async.isLoading)
            Text('加载中…', style: _mutedStyle(palette))
          else if (async.hasError)
            Text('走势加载失败，请稍后重试', style: _mutedStyle(palette))
          else if (bars.length < 2)
            Text('暂无走势数据', style: _mutedStyle(palette))
          else
            KlineCompareChart(
              height: 200,
              lines: [
                CompareLine(
                  label: _price ? '场内价格' : '单位净值',
                  bars: bars,
                  color: palette.brand,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// 历史分红（概览）。
class FundDividendsSection extends ConsumerWidget {
  const FundDividendsSection({super.key, required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final async = ref.watch(fundDividendsProvider(thscode));
    final data = async.valueOrNull;
    return SectionCard(
      title: '历史分红',
      child: async.isLoading
          ? Text('加载中…', style: _mutedStyle(palette))
          : (data == null || !data.hasData)
          ? Text('暂无分红记录', style: _mutedStyle(palette))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '累计分红 ${data.count} 次 · 合计 ${data.total == null ? '--' : Fmt.amount(data.total)}',
                  style: _mutedStyle(palette),
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final item in data.items.take(6))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _dateLabel(item.exDividendDateMs),
                            style: TextStyle(color: palette.text, fontSize: 13),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            item.perTenBeforeTax == null
                                ? '--'
                                : '每10份 ${item.perTenBeforeTax!.toStringAsFixed(2)} 元',
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 12,
                              color: palette.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        SizedBox(
                          width: 64,
                          child: Text(
                            item.progress ?? '--',
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 11,
                              color: palette.muted,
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

/// 基金资讯（概览）。
class FundNewsSection extends ConsumerWidget {
  const FundNewsSection({super.key, required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final items = ref.watch(fundNewsProvider(thscode)).valueOrNull ?? const [];
    if (items.isEmpty) return const SizedBox.shrink();
    return SectionCard(
      title: '基金资讯',
      child: Column(
        children: [
          for (final item in items.take(5))
            InkWell(
              onTap: (item.url ?? '').isEmpty
                  ? null
                  : () => context.push(
                      '/news/web?url=${Uri.encodeComponent(item.url!)}'
                      '&title=${Uri.encodeComponent(item.title ?? '')}',
                    ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title ?? '--',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: palette.text),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      _dateLabel(item.createdAtMs),
                      style: TextStyle(fontSize: 11, color: palette.muted),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 持有人结构 + 前十大持有人（持仓）。
class FundHoldersSection extends ConsumerWidget {
  const FundHoldersSection({super.key, required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final summary = ref.watch(fundHolderSummaryProvider(thscode)).valueOrNull;
    final top =
        ref.watch(fundTopHoldersProvider(thscode)).valueOrNull ?? const [];
    if (summary == null && top.isEmpty) return const SizedBox.shrink();
    return SectionCard(
      title: '持有人',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (summary != null) ...[
            InfoRow(label: '机构持有', value: Fmt.ratio(summary.insPositionPct)),
            InfoRow(label: '个人持有', value: Fmt.ratio(summary.psnlRatePct)),
            InfoRow(
              label: '持有人户数',
              value: summary.holderAmount == null
                  ? '--'
                  : '${summary.holderAmount} 户',
            ),
            InfoRow(label: '报告期', value: _dateLabel(summary.reportDateMs)),
          ],
          if (top.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            const _CardSubtitle('前十大持有人'),
            for (final holder in top.take(5))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        holder.name ?? '--',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: palette.text, fontSize: 13),
                      ),
                    ),
                    Text(
                      holder.holdRatePct == null
                          ? '--'
                          : '${holder.holdRatePct!.toStringAsFixed(2)}%',
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// 历史报告期持仓（持仓）。
class FundHoldingHistorySection extends ConsumerStatefulWidget {
  const FundHoldingHistorySection({super.key, required this.thscode});

  final String thscode;

  @override
  ConsumerState<FundHoldingHistorySection> createState() =>
      _FundHoldingHistorySectionState();
}

class _FundHoldingHistorySectionState
    extends ConsumerState<FundHoldingHistorySection> {
  String _kind = 'stock';

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final async = ref.watch(
      fundHoldingHistoryProvider((thscode: widget.thscode, kind: _kind)),
    );
    final items = async.valueOrNull?.items ?? const [];
    return SectionCard(
      title: '最新报告期持仓',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppFilterChip(
                label: '股票',
                selected: _kind == 'stock',
                onTap: () => setState(() => _kind = 'stock'),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppFilterChip(
                label: '债券',
                selected: _kind == 'bond',
                onTap: () => setState(() => _kind = 'bond'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (async.isLoading)
            Text('加载中…', style: _mutedStyle(palette))
          else if (items.isEmpty)
            Text('暂无报告期持仓', style: _mutedStyle(palette))
          else
            for (final item in items.take(10))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.name ?? item.code ?? '--',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: palette.text),
                      ),
                    ),
                    SizedBox(
                      width: 64,
                      child: Text(
                        item.ratioPct == null
                            ? '--'
                            : '${item.ratioPct!.toStringAsFixed(2)}%',
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: 12,
                          color: palette.textSecondary,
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

/// 同类对比与韧性（评价）。
class FundResilienceSection extends StatelessWidget {
  const FundResilienceSection({super.key, required this.diagnostics});

  final AsyncValue<FundDiagnostics> diagnostics;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final data = diagnostics.valueOrNull;
    final items = data?.resiliences ?? const <FundResilience>[];
    return SectionCard(
      title: '韧性指标',
      child: items.isEmpty
          ? Text('暂无韧性数据', style: _mutedStyle(palette))
          : Column(
              children: [
                InfoRow(label: '统计区间', value: '最大回撤 / 夏普 / 同类夏普'),
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.label,
                            style: TextStyle(fontSize: 13, color: palette.text),
                          ),
                        ),
                        SizedBox(
                          width: 72,
                          child: Text(
                            Fmt.percent(item.maxDown),
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 12,
                              color: palette.textSecondary,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 64,
                          child: Text(
                            item.sharpe == null
                                ? '--'
                                : item.sharpe!.toStringAsFixed(2),
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 12,
                              color: palette.textSecondary,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 64,
                          child: Text(
                            item.peerSharpe == null
                                ? '--'
                                : item.peerSharpe!.toStringAsFixed(2),
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 11,
                              color: palette.muted,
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

/// 基金经理卡片：`manager_info[]` 全部条目（姓名 / 任职回报 / 任职天数 / 起止）。
class FundManagerSection extends StatelessWidget {
  const FundManagerSection({super.key, required this.profile});

  final AsyncValue<FundProfile?> profile;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final data = profile.valueOrNull;
    final managers = data?.managers ?? const <FundManagerEntry>[];
    final fallbackId = data?.managerId;
    return SectionCard(
      title: '基金经理',
      child: managers.isEmpty
          ? Text('暂无经理资料', style: _mutedStyle(palette))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final manager in managers)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                manager.name ?? '--',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: palette.text,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _tenureLine(manager),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: palette.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          Fmt.percent(manager.tenureReturnPct),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _signColorOf(
                              palette,
                              manager.tenureReturnPct,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (fallbackId != null || managers.first.managerId != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton(
                    onPressed: () => context.push(
                      '/fund/managers/${managers.first.managerId ?? fallbackId}',
                    ),
                    child: const Text('查看经理详情'),
                  ),
                ],
              ],
            ),
    );
  }

  String _tenureLine(FundManagerEntry manager) {
    final days = manager.tenureDays;
    final start = manager.startDateMs == null
        ? null
        : Fmt.date(DateTime.fromMillisecondsSinceEpoch(manager.startDateMs!));
    final end = manager.endDateMs == null
        ? '至今'
        : Fmt.date(DateTime.fromMillisecondsSinceEpoch(manager.endDateMs!));
    final range = start == null ? '' : ' · $start ~ $end';
    return '任职 ${days == null ? '--' : '$days 天'}$range';
  }
}

/// 交易与费率卡片：`trade_rule[]` + `rate_info[]`。
class FundTradeAndRateSection extends StatelessWidget {
  const FundTradeAndRateSection({super.key, required this.profile});

  final AsyncValue<FundProfile?> profile;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final data = profile.valueOrNull;
    final rules = data?.tradeRules ?? const <FundTradeRule>[];
    final rates = data?.rateInfos ?? const <FundRateInfo>[];
    if (rules.isEmpty && rates.isEmpty) return const SizedBox.shrink();
    return SectionCard(
      title: '交易与费率',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (rules.isNotEmpty) ...[
            const _CardSubtitle('交易规则'),
            for (final rule in rules)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        rule.title ?? '--',
                        style: TextStyle(fontSize: 13, color: palette.text),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      rule.displayTime ?? '--',
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (rates.isNotEmpty) ...[
            const _CardSubtitle('费率'),
            for (final rate in rates)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            [
                              _rateTypeLabel(rate.rateType),
                              _chargeModeLabel(rate.chargeMode),
                            ].where((item) => item.isNotEmpty).join(' · '),
                            style: TextStyle(fontSize: 13, color: palette.text),
                          ),
                          if ((rate.condition ?? '').isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              rate.condition!,
                              style: TextStyle(
                                fontSize: 11,
                                color: palette.muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      _ratePairLabel(rate),
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  String _rateTypeLabel(String? value) => switch (value) {
    'purchase' => '申购',
    'redemption' => '赎回',
    'recurring_investment' => '定投',
    null || '' => '',
    _ => value,
  };

  String _chargeModeLabel(String? value) => switch (value) {
    'front' => '前端',
    'back' => '后端',
    'default' => '默认',
    null || '' => '',
    _ => value,
  };

  String _ratePairLabel(FundRateInfo rate) {
    final standard = rate.standardRate ?? '--';
    final discounted = rate.discountedRate;
    if (discounted == null || discounted == standard) return standard;
    return '$standard → $discounted';
  }
}

/// 基金财务（评价）。
class FundFinancialsSection extends ConsumerWidget {
  const FundFinancialsSection({super.key, required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final financials = ref.watch(fundFinancialsProvider(thscode)).valueOrNull;
    final periods = financials?.periods ?? const <FundFinancialPeriod>[];
    final income = ref.watch(fundIncomeStatementProvider(thscode)).valueOrNull;
    final balance = ref.watch(fundBalanceSheetProvider(thscode)).valueOrNull;
    final hasAny = periods.isNotEmpty || income != null || balance != null;
    return SectionCard(
      title: '基金财务',
      child: !hasAny
          ? Text('暂无财务数据', style: _mutedStyle(palette))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final period in periods.take(3))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _dateLabel(period.endDateMs),
                            style: TextStyle(fontSize: 13, color: palette.text),
                          ),
                        ),
                        Text(
                          period.currentProfit == null
                              ? '--'
                              : '本期利润 ${Fmt.amount(period.currentProfit)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (balance != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  const _CardSubtitle('最近一期资产'),
                  for (final row in balance.rows.take(4))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              row.label,
                              style: TextStyle(
                                fontSize: 12,
                                color: palette.textSecondary,
                              ),
                            ),
                          ),
                          Text(
                            row.value == null ? '--' : Fmt.amount(row.value),
                            style: TextStyle(fontSize: 12, color: palette.text),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
    );
  }
}

/// 业绩指标历史（评价）。
class FundIndicatorHistorySection extends ConsumerWidget {
  const FundIndicatorHistorySection({super.key, required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final points =
        ref.watch(fundIndicatorHistoryProvider(thscode)).valueOrNull?.points ??
        const [];
    if (points.isEmpty) return const SizedBox.shrink();
    final recent = points.length <= 5
        ? points
        : points.sublist(points.length - 5);
    return SectionCard(
      title: '指标历史（近 5 期）',
      child: Column(
        children: [
          for (final point in recent.reversed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _dateLabel(point.dateMs),
                      style: TextStyle(fontSize: 12, color: palette.text),
                    ),
                  ),
                  Text(
                    'RSI ${point.rsi == null ? '--' : point.rsi!.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 11,
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    point.pePercentile == null
                        ? 'PE 分位 --'
                        : 'PE 分位 ${point.pePercentile!.toStringAsFixed(1)}%',
                    style: TextStyle(fontSize: 11, color: palette.muted),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
