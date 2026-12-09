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
      title: '分红记录',
      trailing: data == null || !data.hasData
          ? null
          : Text(
              '${data.count} 次',
              style: TextStyle(fontSize: 11, color: palette.muted),
            ),
      child: async.isLoading
          ? Text('加载中…', style: _mutedStyle(palette))
          : (data == null || !data.hasData)
          ? Text('暂无分红记录', style: _mutedStyle(palette))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '累计分红汇总 ${data.total == null ? '--' : Fmt.amount(data.total)}'
                  '（服务端 dividend_total，非每 10 份口径）',
                  style: _mutedStyle(palette),
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final item in data.items.take(10))
                  _DividendTile(item: item),
              ],
            ),
    );
  }
}

/// 一条分红：金额与全部日期字段。
class _DividendTile extends StatelessWidget {
  const _DividendTile({required this.item});

  final FundDividend item;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final before = item.perTenBeforeTax == null
        ? '--'
        : item.perTenBeforeTax!.toStringAsFixed(2);
    final after = item.perTenAfterTax == null
        ? '--'
        : item.perTenAfterTax!.toStringAsFixed(2);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: palette.panel2,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '除息 ${_dateLabel(item.exDividendDateMs)}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: palette.text,
                  ),
                ),
              ),
              if ((item.progress ?? '').isNotEmpty)
                Text(
                  item.progress!,
                  style: TextStyle(fontSize: 11, color: palette.brand),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '每 10 份 税前 $before 元 · 税后 $after 元',
            style: TextStyle(fontSize: 12, color: palette.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(
            '发布 ${_dateLabel(item.publishDateMs)} · '
            '权益登记 ${_dateLabel(item.registrationDateMs)} · '
            '派息 ${_dateLabel(item.paymentDateMs)}',
            style: TextStyle(fontSize: 11, color: palette.muted),
          ),
          Text(
            '红利再投资 ${_dateLabel(item.reinvestmentDateMs)} · '
            '收益基准 ${_dateLabel(item.profitBaseDateMs)} · '
            '分红相关 ${_dateLabel(item.inDividendDateMs)}',
            style: TextStyle(fontSize: 11, color: palette.muted),
          ),
        ],
      ),
    );
  }
}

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

/// 持有人结构（合并/独立口径）+ 前十大持有人（持仓）。
class FundHoldersSection extends ConsumerWidget {
  const FundHoldersSection({super.key, required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final detail = ref.watch(fundHolderDetailProvider(thscode)).valueOrNull;
    final top =
        ref.watch(fundTopHoldersProvider(thscode)).valueOrNull ?? const [];
    if (!(detail?.hasData ?? false) && top.isEmpty) {
      return const SizedBox.shrink();
    }
    return SectionCard(
      title: '持有人',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final entry in detail?.items ?? const <FundHolderEntry>[]) ...[
            _CardSubtitle(
              '${entry.scopeLabel} · 报告期 ${_dateLabel(entry.reportDateMs)}',
            ),
            InfoRow(label: '机构持有', value: Fmt.ratio(entry.insPositionPct)),
            InfoRow(label: '个人持有', value: Fmt.ratio(entry.psnlRatePct)),
            InfoRow(
              label: '持有人户数',
              value: entry.holderAmount == null
                  ? '--'
                  : '${entry.holderAmount} 户',
            ),
            InfoRow(
              label: '户均持有份额',
              value: entry.avgHolderShare == null
                  ? '--'
                  : '${Fmt.compact(entry.avgHolderShare)} 份',
            ),
            InfoRow(label: '管理人员工持有', value: Fmt.ratio(entry.staffHoldRatePct)),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (top.isNotEmpty) ...[
            const _CardSubtitle('前十大持有人'),
            for (final holder in top)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 22,
                      child: Text(
                        '${holder.rank ?? ''}',
                        style: TextStyle(fontSize: 12, color: palette.muted),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            holder.name ?? '--',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: palette.text, fontSize: 13),
                          ),
                          Text(
                            '${_holderTypeLabel(holder.type)} · 持有 '
                            '${holder.holdShare == null ? '--' : '${Fmt.compact(holder.holdShare)} 份'}'
                            ' · 报告 ${_dateLabel(holder.reportDateMs)}',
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
                      Fmt.ratio(holder.holdRatePct),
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

String _holderTypeLabel(String? type) => switch (type) {
  'institution' => '机构',
  'individual' => '个人',
  null || '' => '--',
  _ => type,
};

/// 报告期持仓（股票/债券，可切换报告期）。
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
  int? _endDateMs;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final datesAsync = ref.watch(
      fundReportDatesProvider((thscode: widget.thscode, kind: _kind)),
    );
    final dates = datesAsync.valueOrNull ?? const <FundReportDate>[];
    final selectedEnd = dates.isEmpty
        ? _endDateMs
        : (dates.any((date) => date.endDateMs == _endDateMs)
              ? _endDateMs
              : dates.first.endDateMs);
    final async = ref.watch(
      fundHoldingHistoryProvider((
        thscode: widget.thscode,
        kind: _kind,
        endDateMs: selectedEnd,
      )),
    );
    final history = async.valueOrNull;
    final items = history?.items ?? const <FundHoldingHistoryItem>[];
    return SectionCard(
      title: '报告期持仓',
      trailing: history?.endDateMs == null
          ? null
          : Text(
              '${_dateLabel(history!.endDateMs)} 报告期',
              style: TextStyle(fontSize: 11, color: palette.muted),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppFilterChip(
                label: '股票',
                selected: _kind == 'stock',
                onTap: () => setState(() {
                  _kind = 'stock';
                  _endDateMs = null;
                }),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppFilterChip(
                label: '债券',
                selected: _kind == 'bond',
                onTap: () => setState(() {
                  _kind = 'bond';
                  _endDateMs = null;
                }),
              ),
            ],
          ),
          if (dates.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final date in dates)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: AppFilterChip(
                        label: _reportLabel(date),
                        selected: date.endDateMs == selectedEnd,
                        onTap: () =>
                            setState(() => _endDateMs = date.endDateMs),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          if (async.isLoading)
            Text('加载中…', style: _mutedStyle(palette))
          else if (items.isEmpty)
            Text('暂无报告期持仓', style: _mutedStyle(palette))
          else
            for (final item in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.rank != null)
                      SizedBox(
                        width: 22,
                        child: Text(
                          '${item.rank}',
                          style: TextStyle(fontSize: 12, color: palette.muted),
                        ),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name ?? item.code ?? '--',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, color: palette.text),
                          ),
                          Text(
                            '市值 ${Fmt.amount(item.marketValue)}'
                            '${item.changePct == null ? '' : ' · 较上期 ${Fmt.percent(item.changePct)}'}',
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
                      item.ratioPct == null
                          ? '--'
                          : '${item.ratioPct!.toStringAsFixed(2)}%',
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  String _reportLabel(FundReportDate date) {
    final end = date.endDateMs == null
        ? '--'
        : Fmt.date(DateTime.fromMillisecondsSinceEpoch(date.endDateMs!));
    return date.typeName == null ? end : '${date.typeName} $end';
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
                          if (_rateSubtitle(rate).isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              _rateSubtitle(rate),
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
    'purchase' => '申购费',
    'redemption' => '赎回费',
    'recurring_investment' => '定投费',
    'management' => '管理费',
    'custody' => '托管费',
    null || '' => '',
    _ => value,
  };

  String _chargeModeLabel(String? value) => switch (value) {
    'front' => '买入时收费',
    'back' => '后端收费',
    'ongoing' => '持续计提',
    'default' => '默认收费模式',
    null || '' => '',
    _ => value,
  };

  String _chargeModeHint(String? value) => switch (value) {
    'front' => '买入时收取',
    'back' => '卖出时收取',
    'ongoing' => '持有期间按日从基金资产中扣除',
    'default' => '非前端/后端，按持有条件匹配',
    _ => '',
  };

  String _rateSubtitle(FundRateInfo rate) => [
    _chargeModeHint(rate.chargeMode),
    if ((rate.condition ?? '').isNotEmpty) rate.condition!,
  ].where((item) => item.isNotEmpty).join(' · ');

  String _ratePairLabel(FundRateInfo rate) {
    final standard = rate.standardRate ?? '--';
    final annual = rate.rateType == 'management' || rate.rateType == 'custody';
    final base = annual && !standard.endsWith('/年') ? '$standard/年' : standard;
    final discounted = rate.discountedRate;
    if (discounted == null || discounted == standard) return base;
    final discountedLabel = annual && !discounted.endsWith('/年')
        ? '$discounted/年'
        : discounted;
    return '$base → $discountedLabel';
  }
}

/// 基金财务（评价）。
class FundFinancialsSection extends ConsumerStatefulWidget {
  const FundFinancialsSection({super.key, required this.thscode});

  final String thscode;

  @override
  ConsumerState<FundFinancialsSection> createState() =>
      _FundFinancialsSectionState();
}

class _FundFinancialsSectionState extends ConsumerState<FundFinancialsSection> {
  var _index = 0;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final financials = ref
        .watch(fundFinancialsProvider(widget.thscode))
        .valueOrNull;
    final periods = financials?.periods ?? const <FundFinancialPeriod>[];
    if (periods.isEmpty) {
      return SectionCard(
        title: '财务指标',
        child: Text('暂无财务指标', style: _mutedStyle(palette)),
      );
    }
    final index = _index.clamp(0, periods.length - 1);
    final period = periods[index];
    return SectionCard(
      title: '财务指标',
      trailing: Text(
        '发布 ${_dateLabel(period.publishDateMs)}',
        style: TextStyle(fontSize: 11, color: palette.muted),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < periods.length && i < 4; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: AppFilterChip(
                      label: _dateLabel(periods[i].endDateMs),
                      selected: i == index,
                      onTap: () => setState(() => _index = i),
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          InfoRow(
            label: '报告期',
            value:
                '${_dateLabel(period.startDateMs)} ~ ${_dateLabel(period.endDateMs)}',
          ),
          InfoRow(label: '本期收入', value: _amount(period.currentIncome)),
          InfoRow(label: '本期利润', value: _amount(period.currentProfit)),
          InfoRow(label: '可分配利润', value: _amount(period.distributionProfit)),
          InfoRow(
            label: '每份可分配利润',
            value: period.distributionShareProfit == null
                ? '--'
                : period.distributionShareProfit!.toStringAsFixed(4),
          ),
          InfoRow(
            label: '平均净值利润率',
            value: Fmt.percent(period.averageNavProfitMargin),
            valueColor: _growthColor(palette, period.averageNavProfitMargin),
          ),
          InfoRow(
            label: '平均每份本期利润',
            value: period.averageShareCurrentProfit == null
                ? '--'
                : period.averageShareCurrentProfit!.toStringAsFixed(4),
          ),
          InfoRow(label: '单位净值', value: Fmt.price(period.shareNav)),
          InfoRow(label: '累计单位净值', value: Fmt.price(period.sumShareNav)),
          InfoRow(label: '基金资产净值', value: _amount(period.assetNav)),
          InfoRow(
            label: '净值增长率',
            value: Fmt.percent(period.navRate),
            valueColor: _growthColor(palette, period.navRate),
          ),
          InfoRow(
            label: '累计净值增长率',
            value: Fmt.percent(period.sumNavRate),
            valueColor: _growthColor(palette, period.sumNavRate),
          ),
        ],
      ),
    );
  }
}

/// 基金利润表（全部字段，报告期切换）。
class FundIncomeStatementSection extends ConsumerStatefulWidget {
  const FundIncomeStatementSection({super.key, required this.thscode});

  final String thscode;

  @override
  ConsumerState<FundIncomeStatementSection> createState() =>
      _FundIncomeStatementSectionState();
}

class _FundIncomeStatementSectionState
    extends ConsumerState<FundIncomeStatementSection> {
  var _index = 0;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final series = ref
        .watch(fundIncomeStatementProvider(widget.thscode))
        .valueOrNull;
    final periods = series?.periods ?? const <FundStatementPeriod>[];
    if (periods.isEmpty) {
      return SectionCard(
        title: '利润表',
        child: Text('暂无利润表数据', style: _mutedStyle(palette)),
      );
    }
    final index = _index.clamp(0, periods.length - 1);
    final period = periods[index];
    return SectionCard(
      title: '利润表',
      trailing: Text(
        '发布 ${_dateLabel(period.publishDateMs)}',
        style: TextStyle(fontSize: 11, color: palette.muted),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StatementPeriodChips(
            periods: periods,
            index: index,
            onSelected: (value) => setState(() => _index = value),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final row in period.rows)
            InfoRow(
              label: row.label,
              value: row.value == null ? '--' : Fmt.amount(row.value),
            ),
        ],
      ),
    );
  }
}

/// 基金资产负债表（全部字段，报告期切换）。
class FundBalanceSheetSection extends ConsumerStatefulWidget {
  const FundBalanceSheetSection({super.key, required this.thscode});

  final String thscode;

  @override
  ConsumerState<FundBalanceSheetSection> createState() =>
      _FundBalanceSheetSectionState();
}

class _FundBalanceSheetSectionState
    extends ConsumerState<FundBalanceSheetSection> {
  var _index = 0;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final series = ref
        .watch(fundBalanceSheetProvider(widget.thscode))
        .valueOrNull;
    final periods = series?.periods ?? const <FundStatementPeriod>[];
    if (periods.isEmpty) {
      return SectionCard(
        title: '资产负债表',
        child: Text('暂无资产负债表数据', style: _mutedStyle(palette)),
      );
    }
    final index = _index.clamp(0, periods.length - 1);
    final period = periods[index];
    return SectionCard(
      title: '资产负债表',
      trailing: Text(
        '发布 ${_dateLabel(period.publishDateMs)}',
        style: TextStyle(fontSize: 11, color: palette.muted),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StatementPeriodChips(
            periods: periods,
            index: index,
            onSelected: (value) => setState(() => _index = value),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final row in period.rows)
            InfoRow(
              label: row.label,
              value: row.value == null ? '--' : Fmt.amount(row.value),
            ),
        ],
      ),
    );
  }
}

/// 三表报告期切换（与财务指标一致：最多 4 个胶囊）。
class _StatementPeriodChips extends StatelessWidget {
  const _StatementPeriodChips({
    required this.periods,
    required this.index,
    required this.onSelected,
  });

  final List<FundStatementPeriod> periods;
  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < periods.length && i < 4; i++)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: AppFilterChip(
                label: _dateLabel(periods[i].endDateMs),
                selected: i == index,
                onTap: () => onSelected(i),
                fontSize: 11,
              ),
            ),
        ],
      ),
    );
  }
}

String _amount(double? value) => value == null ? '--' : Fmt.amount(value);

Color _growthColor(AppPalette palette, double? value) {
  if (value == null) return palette.muted;
  if (value > 0) return palette.up;
  if (value < 0) return palette.down;
  return palette.textSecondary;
}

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
