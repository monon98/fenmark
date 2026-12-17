import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/config/market_clock.dart';
import '../../../core/models/fund_extra.dart';
import '../../../core/models/kline.dart';
import '../../../core/models/quote.dart';
import '../../../core/utils/a_share.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/numeric.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/state_views.dart';
import '../../stock_detail/presentation/widgets/kline_compare_chart.dart';
import '../application/fund_extra_providers.dart';
import '../../../shared/widgets/app_sheet.dart';

TextStyle _mutedStyle(AppPalette palette) =>
    TextStyle(fontSize: AppTextStyles.captionSize, color: palette.muted);

const double _subtitleBarWidth = 3;
const double _subtitleBarHeight = 14;

/// 卡片内子标题：与个股「财务指标」分组标题一致的品牌色竖条 + 标题字。
class FundSectionSubtitle extends StatelessWidget {
  const FundSectionSubtitle(this.text, {super.key});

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
    ms == null ? '--' : Fmt.date(MarketClock.dateOnlyFromMs(ms));

String _fundRangeLabel(AppLocalizations l10n, String range) => switch (range) {
  'week' => l10n.fundRange1Week,
  'month' => l10n.fundRange1Month,
  'tmonth' => l10n.fundRange3Months,
  'hyear' => l10n.fundRange6Months,
  'year' => l10n.fundRange1Year,
  'twoyear' => l10n.fundRange2Years,
  'tyear' => l10n.fundRange3Years,
  'fyear' => l10n.fundRange5Years,
  _ => range,
};

/// 净值/价格走势（概览）。
class FundNavSection extends ConsumerStatefulWidget {
  const FundNavSection({super.key, required this.thscode});

  final String thscode;

  @override
  ConsumerState<FundNavSection> createState() => _FundNavSectionState();
}

class _FundNavSectionState extends ConsumerState<FundNavSection> {
  static const _ranges = <String>[
    'week',
    'month',
    'tmonth',
    'hyear',
    'year',
    'twoyear',
    'tyear',
    'fyear',
  ];

  var _range = 'year';
  var _navType = 'unit';

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final nav = ref.watch(
      fundNavProvider((
        thscode: widget.thscode,
        range: _range,
        navType: _navType,
      )),
    );
    final bars = [
      for (final point in nav.valueOrNull?.points ?? const <FundNavPoint>[])
        if (point.dateMs != null && (point.unitNav ?? point.adjNav) != null)
          Quote(
            thscode: widget.thscode,
            timestamp: point.dateMs,
            lastPrice: _navType == 'adj'
                ? (point.adjNav ?? point.unitNav)
                : (point.unitNav ?? point.adjNav),
          ),
    ];
    final label = _navType == 'adj'
        ? l10n.fundNavTypeAdjusted
        : l10n.fundProfileUnitNav;
    return SectionCard(
      title: l10n.fundNavSectionTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              AppFilterChip(
                label: l10n.fundProfileUnitNav,
                selected: _navType == 'unit',
                onTap: () => setState(() => _navType = 'unit'),
              ),
              AppFilterChip(
                label: l10n.fundNavTypeAdjusted,
                selected: _navType == 'adj',
                onTap: () => setState(() => _navType = 'adj'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final range in _ranges)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xs),
                    child: AppFilterChip(
                      label: _fundRangeLabel(l10n, range),
                      selected: _range == range,
                      onTap: () => setState(() => _range = range),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (nav.isLoading)
            Text(l10n.commonLoading, style: _mutedStyle(palette))
          else if (nav.hasError)
            Text(l10n.fundNavLoadFailed, style: _mutedStyle(palette))
          else if (bars.length < 2)
            Text(l10n.fundNavEmpty, style: _mutedStyle(palette))
          else
            KlineCompareChart(
              height: 200,
              lines: [
                CompareLine(label: label, bars: bars, color: palette.brand),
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
    final l10n = L10n.current;
    final async = ref.watch(fundDividendsProvider(thscode));
    final data = async.valueOrNull;
    return SectionCard(
      title: l10n.fundDividendsTitle,
      trailing: null,
      child: async.isLoading
          ? Text(l10n.commonLoading, style: _mutedStyle(palette))
          : (data == null || !data.hasData)
          ? Text(l10n.fundDividendsEmpty, style: _mutedStyle(palette))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.fundDividendsSummary(
                    data.count,
                    data.total == null
                        ? '--'
                        : l10n.fundPerShareYuan(data.total!.toStringAsFixed(2)),
                  ),
                  style: _mutedStyle(palette),
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final item in data.items.take(10))
                  _DividendRow(item: item),
              ],
            ),
    );
  }
}

/// 一条分红：列表只展示关键信息，点按弹层展示全部日期与金额。
class _DividendRow extends StatelessWidget {
  const _DividendRow({required this.item});

  final FundDividend item;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final before = item.perTenBeforeTax == null
        ? '--'
        : item.perTenBeforeTax!.toStringAsFixed(2);
    final after = item.perTenAfterTax == null
        ? '--'
        : item.perTenAfterTax!.toStringAsFixed(2);
    return InkWell(
      onTap: () => _showDividendSheet(context, item),
      borderRadius: AppRadius.smAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.fundDividendExDate(_dateLabel(item.exDividendDateMs)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: AppTextStyles.labelSize,
                      color: palette.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.fundDividendPerTenSummary(before, after),
                    style: TextStyle(
                      fontSize: AppTextStyles.microSize,
                      color: palette.muted,
                    ),
                  ),
                ],
              ),
            ),
            if ((item.progress ?? '').isNotEmpty)
              Text(
                item.progress!,
                style: TextStyle(
                  fontSize: AppTextStyles.microSize,
                  color: palette.brand,
                ),
              ),
            const SizedBox(width: AppSpacing.xs),
            Icon(Icons.chevron_right, size: 16, color: palette.muted),
          ],
        ),
      ),
    );
  }
}

Future<void> _showDividendSheet(BuildContext context, FundDividend item) {
  return showAppSheet<void>(
    context: context,
    builder: (sheetContext) {
      final l10n = L10n.current;
      String money(double? value) =>
          value == null ? '--' : l10n.fundYuanAmount(value.toStringAsFixed(2));
      final rows = <(String, String)>[
        (l10n.fundDividendExDateLabel, _dateLabel(item.exDividendDateMs)),
        (l10n.fundDividendRecordDate, _dateLabel(item.registrationDateMs)),
        (l10n.fundDividendPaymentDate, _dateLabel(item.paymentDateMs)),
        (l10n.fundDividendReinvestDate, _dateLabel(item.reinvestmentDateMs)),
        (l10n.fundDividendProfitBaseDate, _dateLabel(item.profitBaseDateMs)),
        (l10n.fundDividendRelatedDate, _dateLabel(item.inDividendDateMs)),
        (l10n.fundDividendPublishDate, _dateLabel(item.publishDateMs)),
        (l10n.fundDividendPerTenBeforeTax, money(item.perTenBeforeTax)),
        (l10n.fundDividendPerTenAfterTax, money(item.perTenAfterTax)),
        (
          l10n.fundDividendProgress,
          (item.progress ?? '').isEmpty ? '--' : item.progress!,
        ),
      ];
      return SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSheetTitle(title: l10n.fundDividendDetailTitle),
              for (final (label, value) in rows)
                InfoRow(label: label, value: value),
            ],
          ),
        ),
      );
    },
  );
}

class FundNewsSection extends ConsumerWidget {
  const FundNewsSection({super.key, required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final items = ref.watch(fundNewsProvider(thscode)).valueOrNull ?? const [];
    if (items.isEmpty) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    return SectionCard(
      title: l10n.fundNewsTitle,
      trailing: SectionActionButton(
        label: l10n.commonViewAll,
        onPressed: () => context.push('/fund/$thscode/news'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, item) in items.take(3).indexed) ...[
            if (index > 0) Divider(color: palette.line),
            InkWell(
              onTap: (item.url ?? '').isEmpty
                  ? null
                  : () => context.push(
                      '/news/web?url=${Uri.encodeComponent(item.url!)}'
                      '&title=${Uri.encodeComponent(item.title ?? '')}',
                    ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.title ?? '--',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: palette.text,
                          height: 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      Fmt.msDateTime(item.createdAtMs),
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 场内基金历史日线（概览，净值走势之后；仅 ETF 有数据）。
class FundDailyKlinesSection extends ConsumerWidget {
  const FundDailyKlinesSection({super.key, required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = L10n.current;
    final async = ref.watch(fundPriceHistoryProvider(thscode));
    return SectionCard(
      title: l10n.fundDailyKlinesTitle,
      trailing: SectionActionButton(
        label: l10n.commonViewAll,
        onPressed: () => context.push('/fund/$thscode/daily-k'),
      ),
      child: async.when(
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
          child: LoadingView(),
        ),
        error: (error, _) => EmptyView(
          title: l10n.fundDailyKlinesEmptyTitle,
          message: error is AppException
              ? error.error.userMessage
              : l10n.fundDailyKlinesOnlyEtf,
        ),
        data: (bars) => bars.isEmpty
            ? EmptyView(
                title: l10n.fundDailyKlinesEmptyTitle,
                message: l10n.fundDailyKlinesNoEtfData,
              )
            : Column(
                children: [
                  const _FundKlineHeaderRow(),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 176),
                    child: Scrollbar(
                      child: ListView(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        children: [
                          for (
                            var i = bars.length - 1;
                            i >= 0 && i >= bars.length - 20;
                            i--
                          )
                            _FundKlineRow(
                              bar: bars[i],
                              prevClose: i > 0 ? bars[i - 1].closePrice : null,
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _FundKlineHeaderRow extends StatelessWidget {
  const _FundKlineHeaderRow();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: palette.muted);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(l10n.fundKlineDate, style: style)),
          Expanded(
            flex: 3,
            child: Text(
              l10n.fundKlineClose,
              style: style,
              textAlign: TextAlign.right,
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              l10n.fundKlineChange,
              style: style,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

class _FundKlineRow extends StatelessWidget {
  const _FundKlineRow({required this.bar, required this.prevClose});

  final Kline bar;
  final double? prevClose;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final close = bar.closePrice;
    final change = (close == null || prevClose == null)
        ? null
        : close - prevClose!;
    final pct = (change == null || prevClose == null || prevClose == 0)
        ? null
        : change / prevClose! * 100;
    final color = palette.riseFall(change);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              Fmt.date(bar.date),
              style: textTheme.bodyMedium?.copyWith(
                color: palette.textSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              Fmt.price(close),
              textAlign: TextAlign.right,
              style: tabular(
                textTheme.bodyMedium?.copyWith(
                  color: palette.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              '${Fmt.change(change)}  ${Fmt.percent(pct)}',
              textAlign: TextAlign.right,
              style: tabular(textTheme.bodyMedium?.copyWith(color: color)),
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
    final l10n = L10n.current;
    final detail = ref.watch(fundHolderDetailProvider(thscode)).valueOrNull;
    if (!(detail?.hasData ?? false)) {
      return const SizedBox.shrink();
    }
    return SectionCard(
      title: l10n.fundHoldersTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final entry in detail!.items) ...[
            FundSectionSubtitle(
              l10n.fundHolderScopeReportPeriod(
                entry.scopeLabel,
                _dateLabel(entry.reportDateMs),
              ),
            ),
            InfoRow(
              label: l10n.fundHolderInstitutionRatio,
              value: Fmt.ratio(entry.insPositionPct),
            ),
            InfoRow(
              label: l10n.fundHolderIndividualRatio,
              value: Fmt.ratio(entry.psnlRatePct),
            ),
            InfoRow(
              label: l10n.fundHolderStaffRatio,
              value: Fmt.ratio(entry.staffHoldRatePct),
            ),
            InfoRow(
              label: l10n.fundHolderAccountCount,
              value: entry.holderAmount == null
                  ? '--'
                  : l10n.fundHolderAccountCountValue(entry.holderAmount!),
            ),
            InfoRow(
              label: l10n.fundHolderAverageShares,
              value: entry.avgHolderShare == null
                  ? '--'
                  : l10n.fundHolderSharesValue(
                      Fmt.compact(entry.avgHolderShare),
                    ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}

/// 前十大持有人：报告期胶囊切换（默认最新一期）。
class FundTopHoldersSection extends ConsumerStatefulWidget {
  const FundTopHoldersSection({super.key, required this.thscode});

  final String thscode;

  @override
  ConsumerState<FundTopHoldersSection> createState() =>
      _FundTopHoldersSectionState();
}

class _FundTopHoldersSectionState extends ConsumerState<FundTopHoldersSection> {
  int? _reportDateMs;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final top =
        ref.watch(fundTopHoldersProvider(widget.thscode)).valueOrNull ??
        const <FundTopHolder>[];
    if (top.isEmpty) return const SizedBox.shrink();
    final groups = <int?, List<FundTopHolder>>{};
    for (final holder in top) {
      groups.putIfAbsent(holder.reportDateMs, () => []).add(holder);
    }
    final dates = groups.keys.toList()
      ..sort((a, b) => (b ?? 0).compareTo(a ?? 0));
    final selected = dates.contains(_reportDateMs)
        ? _reportDateMs
        : dates.first;
    return SectionCard(
      title: l10n.fundTopHoldersTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (dates.length > 1) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final date in dates)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: AppFilterChip(
                        label: _dateLabel(date),
                        selected: date == selected,
                        onTap: () => setState(() => _reportDateMs = date),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          for (final holder in groups[selected]!)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 22,
                    child: Text(
                      '${holder.rank ?? ''}',
                      style: TextStyle(
                        fontSize: AppTextStyles.captionSize,
                        color: palette.muted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      holder.name ?? '--',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.text,
                        fontSize: AppTextStyles.labelSize,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    '${_holderTypeLabel(l10n, holder.type)} · '
                    '${Fmt.ratio(holder.holdRatePct)}',
                    style: TextStyle(
                      fontSize: AppTextStyles.microSize,
                      color: palette.muted,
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

String _holderTypeLabel(AppLocalizations l10n, String? type) => switch (type) {
  'institution' => l10n.fundHolderTypeInstitution,
  'individual' => l10n.fundHolderTypeIndividual,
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
  String _reportType = 'quarter';
  int? _endDateMs;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final datesAsync = ref.watch(
      fundReportDatesProvider((
        thscode: widget.thscode,
        kind: _kind,
        reportType: _reportType,
      )),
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
        reportType: _reportType,
        endDateMs: selectedEnd,
      )),
    );
    final history = async.valueOrNull;
    final items = history?.items ?? const <FundHoldingHistoryItem>[];
    return SectionCard(
      title: l10n.fundHoldingHistoryTitle,
      trailing: history?.endDateMs == null
          ? null
          : Text(
              l10n.fundHoldingHistoryPeriod(_dateLabel(history!.endDateMs)),
              style: TextStyle(
                fontSize: AppTextStyles.microSize,
                color: palette.muted,
              ),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppFilterChip(
                label: l10n.fundAssetClassStock,
                selected: _kind == 'stock',
                onTap: () => setState(() {
                  _kind = 'stock';
                  _endDateMs = null;
                }),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppFilterChip(
                label: l10n.fundAssetClassBond,
                selected: _kind == 'bond',
                onTap: () => setState(() {
                  _kind = 'bond';
                  _endDateMs = null;
                }),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              AppFilterChip(
                label: l10n.fundReportTypeQuarter,
                selected: _reportType == 'quarter',
                onTap: () => setState(() {
                  _reportType = 'quarter';
                  _endDateMs = null;
                }),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppFilterChip(
                label: l10n.fundReportTypeAnnual,
                selected: _reportType == 'year',
                onTap: () => setState(() {
                  _reportType = 'year';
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
            Text(l10n.commonLoading, style: _mutedStyle(palette))
          else if (items.isEmpty)
            Text(l10n.fundHoldingHistoryEmpty, style: _mutedStyle(palette))
          else
            for (final item in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 22,
                      child: Text(
                        item.rank?.toString() ?? '--',
                        style: TextStyle(
                          fontSize: AppTextStyles.captionSize,
                          color: palette.muted,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_kind == 'stock' && isAShareThscode(item.code))
                            GestureDetector(
                              onTap: () => context.push('/stock/${item.code}'),
                              child: Text(
                                item.name ?? item.code ?? '--',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: AppTextStyles.labelSize,
                                  color: palette.brand,
                                ),
                              ),
                            )
                          else
                            Text(
                              item.name ?? item.code ?? '--',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: AppTextStyles.labelSize,
                                color: palette.text,
                              ),
                            ),
                          Text(
                            '${l10n.fundHoldingMarketValue(Fmt.amount(item.marketValue))}'
                            '${item.changePct == null ? '' : ' · ${l10n.fundHoldingVsPrior} ${Fmt.percent(item.changePct)}'}',
                            style: TextStyle(
                              fontSize: AppTextStyles.microSize,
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
                        fontSize: AppTextStyles.captionSize,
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
        : Fmt.date(MarketClock.dateOnlyFromMs(date.endDateMs!));
    return date.typeName == null ? end : '${date.typeName} $end';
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
    final l10n = L10n.current;
    final financials = ref
        .watch(fundFinancialsProvider(widget.thscode))
        .valueOrNull;
    final periods = financials?.periods ?? const <FundFinancialPeriod>[];
    if (periods.isEmpty) {
      return SectionCard(
        title: l10n.fundFinancialsTitle,
        child: Text(l10n.fundFinancialsEmpty, style: _mutedStyle(palette)),
      );
    }
    final index = _index.clamp(0, periods.length - 1);
    final period = periods[index];
    return SectionCard(
      title: l10n.fundFinancialsTitle,
      trailing: Text(
        l10n.fundFinancialsPublishedOn(_dateLabel(period.publishDateMs)),
        style: TextStyle(
          fontSize: AppTextStyles.microSize,
          color: palette.muted,
        ),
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
                      fontSize: AppTextStyles.microSize,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          InfoRow(
            label: l10n.fundReportingPeriod,
            value:
                '${_dateLabel(period.startDateMs)} ~ ${_dateLabel(period.endDateMs)}',
          ),
          InfoRow(
            label: l10n.fundFinancialsCurrentIncome,
            value: _amount(period.currentIncome),
          ),
          InfoRow(
            label: l10n.fundFinancialsCurrentProfit,
            value: _amount(period.currentProfit),
          ),
          InfoRow(
            label: l10n.fundFinancialsDistributableProfit,
            value: _amount(period.distributionProfit),
          ),
          InfoRow(
            label: l10n.fundFinancialsDistributableProfitPerUnit,
            value: period.distributionShareProfit == null
                ? '--'
                : period.distributionShareProfit!.toStringAsFixed(4),
          ),
          InfoRow(
            label: l10n.fundFinancialsAverageNavProfitMargin,
            value: Fmt.percent(period.averageNavProfitMargin),
            valueColor: _growthColor(palette, period.averageNavProfitMargin),
          ),
          InfoRow(
            label: l10n.fundFinancialsAverageCurrentProfitPerUnit,
            value: period.averageShareCurrentProfit == null
                ? '--'
                : period.averageShareCurrentProfit!.toStringAsFixed(4),
          ),
          InfoRow(
            label: l10n.fundProfileUnitNav,
            value: Fmt.price(period.shareNav),
          ),
          InfoRow(
            label: l10n.fundFinancialsCumulativeUnitNav,
            value: Fmt.price(period.sumShareNav),
          ),
          InfoRow(
            label: l10n.fundFinancialsNetAssetValue,
            value: _amount(period.assetNav),
          ),
          InfoRow(
            label: l10n.fundFinancialsNavGrowthRate,
            value: Fmt.percent(period.navRate),
            valueColor: _growthColor(palette, period.navRate),
          ),
          InfoRow(
            label: l10n.fundFinancialsCumulativeNavGrowthRate,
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
    final l10n = L10n.current;
    final series = ref
        .watch(fundIncomeStatementProvider(widget.thscode))
        .valueOrNull;
    final periods = series?.periods ?? const <FundStatementPeriod>[];
    if (periods.isEmpty) {
      return SectionCard(
        title: l10n.fundIncomeStatementTitle,
        child: Text(l10n.fundIncomeStatementEmpty, style: _mutedStyle(palette)),
      );
    }
    final index = _index.clamp(0, periods.length - 1);
    final period = periods[index];
    return SectionCard(
      title: l10n.fundIncomeStatementTitle,
      trailing: Text(
        l10n.fundFinancialsPublishedOn(_dateLabel(period.publishDateMs)),
        style: TextStyle(
          fontSize: AppTextStyles.microSize,
          color: palette.muted,
        ),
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
          InfoRow(
            label: l10n.fundReportingPeriod,
            value:
                '${_dateLabel(period.startDateMs)} ~ ${_dateLabel(period.endDateMs)}',
          ),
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
    final l10n = L10n.current;
    final series = ref
        .watch(fundBalanceSheetProvider(widget.thscode))
        .valueOrNull;
    final periods = series?.periods ?? const <FundStatementPeriod>[];
    if (periods.isEmpty) {
      return SectionCard(
        title: l10n.fundBalanceSheetTitle,
        child: Text(l10n.fundBalanceSheetEmpty, style: _mutedStyle(palette)),
      );
    }
    final index = _index.clamp(0, periods.length - 1);
    final period = periods[index];
    return SectionCard(
      title: l10n.fundBalanceSheetTitle,
      trailing: Text(
        l10n.fundFinancialsPublishedOn(_dateLabel(period.publishDateMs)),
        style: TextStyle(
          fontSize: AppTextStyles.microSize,
          color: palette.muted,
        ),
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
          InfoRow(
            label: l10n.fundReportingPeriod,
            value:
                '${_dateLabel(period.startDateMs)} ~ ${_dateLabel(period.endDateMs)}',
          ),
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
                fontSize: AppTextStyles.microSize,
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
  if (value > 0) return palette.upText;
  if (value < 0) return palette.downText;
  return palette.textSecondary;
}

/// 历史业绩指标：区间切换 + 最新值 + 区间统计 + 全量明细。
class FundIndicatorHistorySection extends ConsumerStatefulWidget {
  const FundIndicatorHistorySection({super.key, required this.thscode});

  final String thscode;

  @override
  ConsumerState<FundIndicatorHistorySection> createState() =>
      _FundIndicatorHistorySectionState();
}

class _FundIndicatorHistorySectionState
    extends ConsumerState<FundIndicatorHistorySection> {
  static const _ranges = <(int, String)>[
    (30, 'month'),
    (90, 'tmonth'),
    (365, 'year'),
    (1826, 'fyear'),
  ];

  var _days = 90;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final query = (thscode: widget.thscode, days: _days);
    final points =
        ref.watch(fundIndicatorHistoryProvider(query)).valueOrNull?.points ??
        const <FundIndicatorPoint>[];
    return SectionCard(
      title: l10n.fundIndicatorHistoryTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (days, range) in _ranges)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xs),
                    child: AppFilterChip(
                      label: _fundRangeLabel(l10n, range),
                      selected: _days == days,
                      onTap: () => setState(() => _days = days),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (points.isEmpty)
            Text(l10n.fundIndicatorHistoryEmpty, style: _mutedStyle(palette))
          else ...[
            _LatestIndicatorRow(points: points, palette: palette),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 168,
              child: _IndicatorChart(points: points, palette: palette),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.fundIndicatorHistoryDescription,
              style: _mutedStyle(palette)
                  .copyWith(fontSize: AppTextStyles.microSize),
            ),
          ],
        ],
      ),
    );
  }
}

/// 最新一日三项指标全称与数值。
class _LatestIndicatorRow extends StatelessWidget {
  const _LatestIndicatorRow({required this.points, required this.palette});

  final List<FundIndicatorPoint> points;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.current;
    final latest = points.last;
    final rows = <(String, String)>[
      (
        l10n.fundIndicatorNavVolatility,
        latest.rsi == null ? '--' : latest.rsi!.toStringAsFixed(2),
      ),
      (
        l10n.fundIndicatorTrendStrength,
        latest.donchian == null ? '--' : latest.donchian!.toStringAsFixed(2),
      ),
      (
        l10n.fundIndicatorValuationPercentile,
        latest.pePercentile == null
            ? '--'
            : '${latest.pePercentile!.toStringAsFixed(2)}%',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.fundIndicatorLatest(_indicatorDate(latest.dateMs)),
          style: TextStyle(
            fontSize: AppTextStyles.captionSize,
            fontWeight: FontWeight.w600,
            color: palette.text,
          ),
        ),
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: AppTextStyles.captionSize,
                      color: palette.muted,
                    ),
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: AppTextStyles.captionSize,
                    color: palette.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 三条指标折线：各自按区间 min/max 归一化到同一画布。
class _IndicatorChart extends StatefulWidget {
  const _IndicatorChart({required this.points, required this.palette});

  final List<FundIndicatorPoint> points;
  final AppPalette palette;

  @override
  State<_IndicatorChart> createState() => _IndicatorChartState();
}

class _IndicatorChartState extends State<_IndicatorChart> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final points = widget.points;
    final l10n = L10n.current;
    if (points.isEmpty) {
      return const SizedBox.shrink();
    }
    final latest = points.last;
    final selected = _selected;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        double xOf(int index) => points.length == 1
            ? width / 2
            : width * index / (points.length - 1);
        return Semantics(
          container: true,
          label: l10n.fundIndicatorChartSemantics(
            points.length,
            latest.rsi?.toStringAsFixed(2) ?? '--',
            latest.donchian?.toStringAsFixed(2) ?? '--',
            latest.pePercentile?.toStringAsFixed(2) ?? '--',
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) => _select(details.localPosition, width),
            onHorizontalDragUpdate: (details) =>
                _select(details.localPosition, width),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _IndicatorChartPainter(
                      series: [
                        (
                          [for (final point in points) point.rsi],
                          palette.chartSeries[0],
                        ),
                        (
                          [for (final point in points) point.donchian],
                          palette.chartSeries[1],
                        ),
                        (
                          [for (final point in points) point.pePercentile],
                          palette.chartSeries[2],
                        ),
                      ],
                      grid: palette.chartGrid,
                      selected: selected,
                      selectedX: selected == null ? null : xOf(selected),
                    ),
                  ),
                ),
                if (selected != null)
                  Positioned(
                    left: (xOf(selected) - 72).clamp(
                      0.0,
                      (width - 150).clamp(0.0, double.infinity),
                    ),
                    top: 0,
                    child: _tooltip(l10n, points[selected], palette),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _select(Offset local, double width) {
    final count = widget.points.length;
    if (count == 0 || width <= 0) {
      return;
    }
    final ratio = (local.dx / width).clamp(0.0, 1.0);
    setState(
      () => _selected = (ratio * (count - 1)).round().clamp(0, count - 1),
    );
  }

  Widget _tooltip(
    AppLocalizations l10n,
    FundIndicatorPoint point,
    AppPalette palette,
  ) {
    final style = TextStyle(
      fontSize: AppTextStyles.microSize,
      color: palette.text,
    );
    return Container(
      width: 150,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _indicatorDate(point.dateMs),
            style: TextStyle(
              fontSize: AppTextStyles.microSize,
              color: palette.muted,
            ),
          ),
          Text(
            l10n.fundIndicatorTooltipRsi(point.rsi?.toStringAsFixed(2) ?? '--'),
            style: style,
          ),
          Text(
            l10n.fundIndicatorTooltipDonchian(
              point.donchian?.toStringAsFixed(2) ?? '--',
            ),
            style: style,
          ),
          Text(
            l10n.fundIndicatorTooltipValuation(
              point.pePercentile?.toStringAsFixed(2) ?? '--',
            ),
            style: style,
          ),
        ],
      ),
    );
  }
}

class _IndicatorChartPainter extends CustomPainter {
  _IndicatorChartPainter({
    required this.series,
    required this.grid,
    this.selected,
    this.selectedX,
  });

  final List<(List<double?>, Color)> series;
  final Color grid;
  final int? selected;
  final double? selectedX;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 1; i < 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (final (values, color) in series) {
      final present = [for (final value in values) ?value];
      if (present.length < 2) {
        continue;
      }
      final min = present.reduce((a, b) => a < b ? a : b);
      final max = present.reduce((a, b) => a > b ? a : b);
      final span = max - min;
      final paint = Paint()
        ..color = color
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final path = Path();
      var started = false;
      for (var i = 0; i < values.length; i++) {
        final value = values[i];
        if (value == null) {
          started = false;
          continue;
        }
        final x = values.length == 1
            ? size.width / 2
            : size.width * i / (values.length - 1);
        final y = span.abs() < 1e-9
            ? size.height / 2
            : size.height - (value - min) / span * size.height;
        if (started) {
          path.lineTo(x, y);
        } else {
          path.moveTo(x, y);
          started = true;
        }
      }
      canvas.drawPath(path, paint);
    }
    final x = selectedX;
    final index = selected;
    if (x == null || index == null) {
      return;
    }
    final dashPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var y = 0.0; y < size.height; y += 6) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x, (y + 3).clamp(0, size.height)),
        dashPaint,
      );
    }
    for (final (values, color) in series) {
      if (index >= values.length || values[index] == null) {
        continue;
      }
      final present = [for (final value in values) ?value];
      if (present.length < 2) {
        continue;
      }
      final min = present.reduce((a, b) => a < b ? a : b);
      final max = present.reduce((a, b) => a > b ? a : b);
      final span = max - min;
      final value = values[index]!;
      final y = span.abs() < 1e-9
          ? size.height / 2
          : size.height - (value - min) / span * size.height;
      canvas.drawCircle(Offset(x, y), 3, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _IndicatorChartPainter oldDelegate) => true;
}

String _indicatorDate(int? ms) =>
    ms == null ? '--' : Fmt.date(MarketClock.dateOnlyFromMs(ms));
