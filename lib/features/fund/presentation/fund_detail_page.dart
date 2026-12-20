import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/config/market_clock.dart';
import '../../../core/models/fund.dart';
import '../../../core/models/fund_extra.dart';
import '../../../core/models/instrument.dart';
import '../../../core/models/quote.dart';
import '../../../core/utils/a_share.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/app_tab_bar.dart';
import '../../../shared/widgets/auto_refresh.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/state_views.dart';
import '../../watchlist/presentation/widgets/watchlist_toggle_button.dart';
import '../application/fund_extra_providers.dart';
import '../application/fund_providers.dart';
import 'fund_extra_sections.dart';
import '../../../shared/widgets/app_sheet.dart';
import '../../../shared/widgets/max_content_width.dart';
import '../../../shared/share/capture_share.dart';
import '../../../shared/share/share_sheet.dart';
import '../../../shared/share/share_summary.dart';
import '../../../shared/widgets/long_screenshot_surface.dart';

/// 基金详情：快照 + 概览（收益/回撤/净值走势）/ 持仓（十大/资产/行业/持有人）
/// / 评价（诊断/韧性/指标历史）/ 资料（档案/经理/公司/财务/分红/资讯）。
class FundDetailPage extends ConsumerStatefulWidget {
  const FundDetailPage({
    super.key,
    required this.thscode,
    this.name,
    this.clock,
  });

  final String thscode;
  final String? name;

  /// 测试注入的时间源；生产用系统时间。
  final DateTime Function()? clock;

  @override
  ConsumerState<FundDetailPage> createState() => _FundDetailPageState();
}

class _FundDetailPageState extends ConsumerState<FundDetailPage>
    with AutoRefreshMixin<FundDetailPage> {
  String get thscode => widget.thscode;
  final GlobalKey _shareHeaderKey = GlobalKey();
  final List<GlobalKey> _shareBodyKeys = List<GlobalKey>.generate(
    5,
    (_) => GlobalKey(),
  );
  int _shareTabIndex = 0;

  @override
  DateTime get autoRefreshNow => widget.clock?.call() ?? DateTime.now();

  @override
  Future<void> onAutoRefresh() async {
    await ref.read(fundSnapshotProvider(thscode).notifier).refreshQuotes();
  }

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
    ref.invalidate(fundDividendsProvider(thscode));
    ref.invalidate(fundNewsProvider(thscode));
    ref.invalidate(fundHolderDetailProvider(thscode));
    ref.invalidate(fundTopHoldersProvider(thscode));
    ref.invalidate(fundReportDatesProvider);
    ref.invalidate(fundHoldingHistoryProvider);
    ref.invalidate(fundFinancialsProvider(thscode));
    ref.invalidate(fundIncomeStatementProvider(thscode));
    ref.invalidate(fundBalanceSheetProvider(thscode));
    ref.invalidate(fundIndicatorHistoryProvider);
  }

  Future<void> _openShare() async {
    final quote = ref.read(fundSnapshotProvider(thscode)).valueOrNull;
    final profile = ref.read(fundProfileProvider(thscode)).valueOrNull;
    final displayName = profile?.name ?? widget.name ?? thscode;
    final navDate = quote == null ? _navDateOf(ref, thscode) : null;
    final navStale =
        navDate != null && MarketClock.isOlderThanMonths(navDate, 3);
    final summary = fundShareSummary(
      name: displayName,
      code: thscode,
      quote: quote,
      unitNav: profile?.unitNav,
      navDate: navDate,
      navStale: navStale,
    );
    await showShareSheet(
      context: context,
      summary: summary,
      label: L10n.current.fundShareLabel,
      onSaveScreenshot: () => saveLongWidgetScreenshot(
        [_shareHeaderKey, _shareBodyKeys[_shareTabIndex]],
        fileBase:
            'fenmark_${thscode}_${displayName}_'
            '${DateTime.now().millisecondsSinceEpoch}',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final quote = ref.watch(fundSnapshotProvider(thscode));
    final profile = ref.watch(fundProfileProvider(thscode));
    final l10n = L10n.current;
    final displayName = profile.valueOrNull?.name ?? widget.name ?? thscode;

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Text(displayName),
          actions: [
            IconButton(
              tooltip: l10n.fundShareTooltip,
              onPressed: _openShare,
              icon: const Icon(Icons.share_rounded),
            ),
            IconButton(
              tooltip: l10n.commonRefresh,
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
        body: MaxContentWidth(
          child: Column(
            children: [
              LongScreenshotSurface(
                boundaryKey: _shareHeaderKey,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                children: [
                  _Header(
                    name: displayName,
                    thscode: thscode,
                    quote: quote,
                    unitNav: profile.valueOrNull?.unitNav,
                  ),
                ],
              ),
              AppTabBar(
                labels: [
                  l10n.fundTabOverview,
                  l10n.fundTabHoldings,
                  l10n.fundTabRating,
                  l10n.fundTabFinance,
                  l10n.fundTabInfo,
                ],
                onTap: (index) => _shareTabIndex = index,
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _OverviewTab(
                      thscode: thscode,
                      onRefresh: () => _invalidateAll(ref),
                      screenshotKey: _shareBodyKeys[0],
                    ),
                    _HoldingTab(
                      thscode: thscode,
                      screenshotKey: _shareBodyKeys[1],
                    ),
                    _RatingTab(
                      thscode: thscode,
                      screenshotKey: _shareBodyKeys[2],
                    ),
                    _FinanceTab(
                      thscode: thscode,
                      screenshotKey: _shareBodyKeys[3],
                    ),
                    _InfoTab(
                      thscode: thscode,
                      screenshotKey: _shareBodyKeys[4],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OverviewTab extends ConsumerWidget {
  const _OverviewTab({
    required this.thscode,
    required this.onRefresh,
    required this.screenshotKey,
  });

  final String thscode;
  final VoidCallback onRefresh;
  final GlobalKey screenshotKey;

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
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: LongScreenshotSurface(
          boundaryKey: screenshotKey,
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            _ReturnsCard(
              returns: ref.watch(fundReturnsProvider(thscode)),
              drawdowns: ref.watch(fundDrawdownsProvider(thscode)),
            ),
            const SizedBox(height: AppSpacing.md),
            FundNavSection(thscode: thscode),
            if (ref.watch(fundSnapshotProvider(thscode)).valueOrNull !=
                null) ...[
              const SizedBox(height: AppSpacing.md),
              FundDailyKlinesSection(thscode: thscode),
            ],
          ],
        ),
      ),
    );
  }
}

class _HoldingTab extends ConsumerWidget {
  const _HoldingTab({required this.thscode, required this.screenshotKey});

  final String thscode;
  final GlobalKey screenshotKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: LongScreenshotSurface(
        boundaryKey: screenshotKey,
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _HoldingsCard(holdings: ref.watch(fundHoldingsProvider(thscode))),
          const SizedBox(height: AppSpacing.md),
          _AssetAllocationCard(thscode: thscode),
          const SizedBox(height: AppSpacing.md),
          _IndustryCard(thscode: thscode),
          const SizedBox(height: AppSpacing.md),
          FundHoldingHistorySection(thscode: thscode),
          const SizedBox(height: AppSpacing.md),
          FundHoldersSection(thscode: thscode),
          const SizedBox(height: AppSpacing.md),
          FundTopHoldersSection(thscode: thscode),
        ],
      ),
    );
  }
}

class _RatingTab extends ConsumerWidget {
  const _RatingTab({required this.thscode, required this.screenshotKey});

  final String thscode;
  final GlobalKey screenshotKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: LongScreenshotSurface(
        boundaryKey: screenshotKey,
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _DiagnosticsCard(
            diagnostics: ref.watch(fundDiagnosticsProvider(thscode)),
          ),
          const SizedBox(height: AppSpacing.md),
          FundIndicatorHistorySection(thscode: thscode),
        ],
      ),
    );
  }
}

/// 资料：档案、经理、公司、财务、分红、资讯。
class _InfoTab extends ConsumerWidget {
  const _InfoTab({required this.thscode, required this.screenshotKey});

  final String thscode;
  final GlobalKey screenshotKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(fundProfileProvider(thscode));
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: LongScreenshotSurface(
        boundaryKey: screenshotKey,
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _ProfileCard(profile: profile),
          const SizedBox(height: AppSpacing.md),
          FundNewsSection(thscode: thscode),
        ],
      ),
    );
  }
}

class _FinanceTab extends ConsumerWidget {
  const _FinanceTab({required this.thscode, required this.screenshotKey});

  final String thscode;
  final GlobalKey screenshotKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: LongScreenshotSurface(
        boundaryKey: screenshotKey,
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          FundFinancialsSection(thscode: thscode),
          const SizedBox(height: AppSpacing.md),
          FundIncomeStatementSection(thscode: thscode),
          const SizedBox(height: AppSpacing.md),
          FundBalanceSheetSection(thscode: thscode),
          const SizedBox(height: AppSpacing.md),
          FundDividendsSection(thscode: thscode),
        ],
      ),
    );
  }
}

class _Header extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final snapshot = quote.valueOrNull;
    final price = snapshot?.lastPrice ?? unitNav;
    final changePct = snapshot?.priceChangeRatioPct;
    final navDate = snapshot == null ? _navDateOf(ref, thscode) : null;
    final navStale =
        navDate != null && MarketClock.isOlderThanMonths(navDate, 3);
    final String note;
    if (snapshot != null) {
      note = snapshot.timestamp == null
          ? l10n.fundDataTimeNone
          : l10n.fundDataTime(Fmt.msDateTime(snapshot.timestamp!));
    } else if (quote.hasError) {
      note = l10n.fundRealtimeUnavailableNavFallback;
    } else if (unitNav != null) {
      note = navDate == null
          ? l10n.fundDataTimeOffExchangeNoQuote
          : l10n.fundNavDateOffExchangeNoQuote(Fmt.date(navDate));
    } else {
      note = l10n.fundDataTimeNone;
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
                  style: AppTextStyles.title.copyWith(color: palette.text),
                ),
              ),
              Text(
                thscode,
                style: TextStyle(
                  fontSize: AppTextStyles.captionSize,
                  color: palette.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                price == null ? '--' : Fmt.price(price),
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: changePct == null
                      ? palette.text
                      : changePct > 0
                      ? palette.upText
                      : changePct < 0
                      ? palette.downText
                      : palette.flat,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (snapshot != null) ...[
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
          Text(
            note,
            style: TextStyle(
              fontSize: AppTextStyles.captionSize,
              color: palette.muted,
            ),
          ),
          if (snapshot == null && navStale)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: AppSpacing.sm),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: palette.warning.withValues(alpha: 0.14),
                borderRadius: AppRadius.smAll,
                border: Border.all(
                  color: palette.warning.withValues(alpha: 0.6),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: palette.warningText,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      l10n.fundNavStaleWarning,
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w600,
                        color: palette.warningText,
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

/// 场外基金的「数据时间」取最新一条单位净值日期。
DateTime? _navDateOf(WidgetRef ref, String thscode) {
  final nav = ref
      .watch(
        fundNavProvider((thscode: thscode, range: 'week', navType: 'unit')),
      )
      .valueOrNull;
  if (nav == null || nav.points.isEmpty) {
    return null;
  }
  final ms = nav.points.last.dateMs;
  return ms == null ? null : MarketClock.dateOnlyFromMs(ms);
}

class _ReturnsCard extends StatelessWidget {
  const _ReturnsCard({required this.returns, required this.drawdowns});

  final AsyncValue<FundReturns> returns;
  final AsyncValue<FundDrawdowns> drawdowns;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final data = returns.valueOrNull;
    final drawdownData = drawdowns.valueOrNull;
    final loading = returns.isLoading || drawdowns.isLoading;
    final periods = data?.periods ?? const <FundPeriodMetric>[];
    final drawdownByPeriod = <String, double?>{
      for (final metric in drawdownData?.periods ?? const <FundPeriodMetric>[])
        (metric.periodKey ?? metric.label): metric.value,
    };
    return SectionCard(
      title: l10n.fundReturnsTitle,
      child: loading
          ? Text(l10n.commonLoading, style: TextStyle(color: palette.muted))
          : periods.every((metric) => !metric.hasValue)
          ? Text(l10n.commonNoData, style: TextStyle(color: palette.muted))
          : _FrozenColumnTable(
              header: [
                l10n.fundPeriodColumn,
                l10n.fundTableReturn,
                l10n.fundMaxDrawdown,
                l10n.fundTablePeerAverage,
                l10n.fundTableRank,
                l10n.fundTablePeerTotal,
              ],
              rows: [
                for (final metric in periods)
                  [
                    metric.label,
                    _pct(metric.value),
                    _pct(drawdownByPeriod[metric.periodKey ?? metric.label]),
                    _pct(metric.peerAverage),
                    metric.rank == null ? '--' : '${metric.rank}',
                    metric.rankTotal == null ? '--' : '${metric.rankTotal}',
                  ],
              ],
              signedValues: [
                for (final metric in periods)
                  [null, metric.value, null, metric.peerAverage, null, null],
              ],
              palette: palette,
            ),
    );
  }

  static String _pct(double? value) =>
      value == null ? '--' : Fmt.percent(value);
}

/// 首列冻结、其余列可左右滑动的表格。
///
/// 每行把冻结首列与滚动单元格放在同一个 [Row] 里，行高由内容自动撑开；
/// 不再依赖固定行高，英文长标签换行时首列与数值行仍保持对齐。
class _FrozenColumnTable extends StatefulWidget {
  const _FrozenColumnTable({
    required this.header,
    required this.rows,
    required this.signedValues,
    required this.palette,
  });

  final List<String> header;
  final List<List<String>> rows;
  final List<List<double?>> signedValues;
  final AppPalette palette;

  @override
  State<_FrozenColumnTable> createState() => _FrozenColumnTableState();
}

class _FrozenColumnTableState extends State<_FrozenColumnTable> {
  static const _minHeaderHeight = 28.0;
  static const _minRowHeight = 30.0;
  static const _firstWidth = 96.0;
  static const _cellWidth = 88.0;

  final ScrollController _scrollController = ScrollController();
  bool _syncing = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// 各行共用同一组横向滚动位置：拖动任意一行时同步其余行。
  bool _syncScroll(ScrollNotification notification) {
    if (_syncing || notification is! ScrollUpdateNotification) {
      return false;
    }
    final target = notification.metrics.pixels;
    _syncing = true;
    for (final position in _scrollController.positions) {
      if ((position.pixels - target).abs() > 0.5 &&
          position.hasContentDimensions) {
        position.jumpTo(
          target
              .clamp(position.minScrollExtent, position.maxScrollExtent)
              .toDouble(),
        );
      }
    }
    _syncing = false;
    return false;
  }

  Widget _scrollableCells(List<Widget> cells) {
    return NotificationListener<ScrollNotification>(
      onNotification: _syncScroll,
      child: SingleChildScrollView(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: _cellWidth * cells.length,
          child: Row(children: cells),
        ),
      ),
    );
  }

  Widget _labelCell(String text, TextStyle style, {required double minHeight}) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(text, style: style),
      ),
    );
  }

  Widget _valueCell(String text, TextStyle style, {required double minHeight}) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Align(
        alignment: Alignment.centerRight,
        child: Text(text, style: style, textAlign: TextAlign.right),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final header = widget.header;
    final rows = widget.rows;
    final signedValues = widget.signedValues;
    final palette = widget.palette;
    final headerStyle = TextStyle(
      fontSize: AppTextStyles.microSize,
      color: palette.muted,
    );
    final headerCells = [
      for (final label in header.skip(1))
        SizedBox(
          width: _cellWidth,
          child: _valueCell(label, headerStyle, minHeight: _minHeaderHeight),
        ),
    ];
    final dataLabelStyle = TextStyle(
      fontSize: AppTextStyles.captionSize,
      color: palette.text,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildRow(
          label: _labelCell(
            header.first,
            headerStyle,
            minHeight: _minHeaderHeight,
          ),
          cells: headerCells,
        ),
        for (var r = 0; r < rows.length; r++)
          _buildRow(
            label: _labelCell(
              rows[r].first,
              dataLabelStyle,
              minHeight: _minRowHeight,
            ),
            cells: [
              for (var i = 1; i < rows[r].length; i++)
                SizedBox(
                  width: _cellWidth,
                  child: _valueCell(
                    rows[r][i],
                    TextStyle(
                      fontSize: AppTextStyles.captionSize,
                      color: _color(signedValues[r][i]),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    minHeight: _minRowHeight,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildRow({required Widget label, required List<Widget> cells}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(width: _firstWidth, child: label),
        const SizedBox(width: AppSpacing.xs),
        Expanded(child: _scrollableCells(cells)),
      ],
    );
  }

  Color _color(double? value) {
    if (value == null || value == 0) {
      return widget.palette.textSecondary;
    }
    return value > 0 ? widget.palette.upText : widget.palette.downText;
  }
}

/// 基金诊断：五维评分 / 同类对比 / 上涨概率 / 盈利区间 / 韧性指标。
class _DiagnosticsCard extends StatelessWidget {
  const _DiagnosticsCard({required this.diagnostics});

  final AsyncValue<FundDiagnostics> diagnostics;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final data = diagnostics.valueOrNull;
    return SectionCard(
      title: l10n.fundDiagnosticsTitle,
      child: diagnostics.isLoading
          ? Text(l10n.commonLoading, style: TextStyle(color: palette.muted))
          : !(data?.hasData ?? false)
          ? Text(
              l10n.fundDiagnosticsEmpty,
              style: TextStyle(color: palette.muted),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DiagnosticGroup(
                  label: l10n.fundDiagnosticsDimensions,
                  palette: palette,
                  child: data!.years.isEmpty
                      ? null
                      : _ScoreTable(years: data.years, palette: palette),
                ),
                const SizedBox(height: AppSpacing.md),
                _DiagnosticGroup(
                  label: l10n.fundDiagnosticsPeerDimensions,
                  palette: palette,
                  child: data.peerYears.isEmpty
                      ? null
                      : _ScoreTable(years: data.peerYears, palette: palette),
                ),
                const SizedBox(height: AppSpacing.md),
                _DiagnosticGroup(
                  label: l10n.fundDiagnosticsUpsideProbability,
                  palette: palette,
                  child: data.probabilities.isEmpty
                      ? null
                      : _OutlookTable(
                          items: data.probabilities,
                          palette: palette,
                        ),
                ),
                const SizedBox(height: AppSpacing.md),
                _DiagnosticGroup(
                  label: l10n.fundDiagnosticsProfitRange,
                  palette: palette,
                  child: data.ranges.isEmpty
                      ? null
                      : _OutlookTable(items: data.ranges, palette: palette),
                ),
                const SizedBox(height: AppSpacing.md),
                _DiagnosticGroup(
                  label: l10n.fundDiagnosticsResilience,
                  palette: palette,
                  child: data.resiliences.isEmpty
                      ? null
                      : _ResilienceTable(
                          items: data.resiliences,
                          palette: palette,
                        ),
                ),
              ],
            ),
    );
  }
}

/// 诊断卡内的子标题分组：无数据时统一展示「暂无数据」。
class _DiagnosticGroup extends StatelessWidget {
  const _DiagnosticGroup({
    required this.label,
    required this.palette,
    this.child,
  });

  final String label;
  final AppPalette palette;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.current;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FundSectionSubtitle(label),
        const SizedBox(height: AppSpacing.xs),
        child ??
            Text(
              l10n.commonNoData,
              style: TextStyle(
                fontSize: AppTextStyles.captionSize,
                color: palette.muted,
              ),
            ),
      ],
    );
  }
}

class _ScoreTable extends StatelessWidget {
  const _ScoreTable({required this.years, required this.palette});

  final List<FundDiagnosticYear> years;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.current;
    final labels = [
      l10n.fundScoreReturn,
      l10n.fundScoreAntiRisk,
      l10n.fundScoreFundamentals,
      l10n.fundScoreCompany,
      l10n.fundScoreManager,
      l10n.fundScoreComposite,
    ];
    final caption = TextStyle(
      fontSize: AppTextStyles.microSize,
      color: palette.muted,
    );
    return Column(
      children: [
        Row(
          children: [
            SizedBox(
              width: 36,
              child: Text(l10n.fundPeriodColumn, style: caption),
            ),
            for (final label in labels)
              Expanded(
                child: Text(label, textAlign: TextAlign.center, style: caption),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final year in years) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 36,
                  child: Text(
                    l10n.fundScoreYear(year.year),
                    style: TextStyle(
                      fontSize: AppTextStyles.captionSize,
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
                      style: TextStyle(
                        fontSize: AppTextStyles.labelSize,
                        color: score == null ? palette.muted : palette.text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (year != years.last) Divider(height: 1, color: palette.line),
        ],
      ],
    );
  }
}

class _OutlookTable extends StatelessWidget {
  const _OutlookTable({required this.items, required this.palette});

  final List<FundDiagnosticOutlook> items;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.current;
    final caption = TextStyle(
      fontSize: AppTextStyles.microSize,
      color: palette.muted,
    );
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(l10n.fundOutlookRange, style: caption)),
            Text(l10n.fundOutlookValue, style: caption),
          ],
        ),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      fontSize: AppTextStyles.captionSize,
                      color: palette.text,
                    ),
                  ),
                ),
                Text(
                  item.profits == null ? '--' : Fmt.ratio(item.profits! * 100),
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

class _ResilienceTable extends StatelessWidget {
  const _ResilienceTable({required this.items, required this.palette});

  final List<FundResilience> items;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.current;
    final caption = TextStyle(
      fontSize: AppTextStyles.microSize,
      color: palette.muted,
    );
    final style = TextStyle(
      fontSize: AppTextStyles.captionSize,
      color: palette.textSecondary,
    );
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 3,
              child: Text(l10n.fundOutlookRange, style: caption),
            ),
            for (final label in [
              l10n.fundMaxDrawdown,
              l10n.fundPeerMaxDrawdown,
              l10n.fundSharpe,
              l10n.fundPeerSharpe,
            ])
              Expanded(
                flex: 4,
                child: Text(label, textAlign: TextAlign.end, style: caption),
              ),
          ],
        ),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    item.label,
                    style: TextStyle(
                      fontSize: AppTextStyles.captionSize,
                      color: palette.text,
                    ),
                  ),
                ),
                for (final value in [
                  item.maxDown == null ? '--' : Fmt.ratio(item.maxDown!),
                  item.peerMaxDown == null
                      ? '--'
                      : Fmt.ratio(item.peerMaxDown!),
                  item.sharpe == null ? '--' : item.sharpe!.toStringAsFixed(2),
                  item.peerSharpe == null
                      ? '--'
                      : item.peerSharpe!.toStringAsFixed(2),
                ])
                  Expanded(
                    flex: 4,
                    child: Text(value, textAlign: TextAlign.end, style: style),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _AssetAllocationCard extends ConsumerStatefulWidget {
  const _AssetAllocationCard({required this.thscode});

  final String thscode;

  @override
  ConsumerState<_AssetAllocationCard> createState() =>
      _AssetAllocationCardState();
}

class _AssetAllocationCardState extends ConsumerState<_AssetAllocationCard> {
  int? _reportDateMs;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final allocation = ref.watch(fundAssetAllocationProvider(widget.thscode));
    final data = allocation.valueOrNull;
    final rows = data?.rows ?? const <FundAssetAllocationRow>[];
    final selected = rows.isEmpty
        ? null
        : rows.firstWhere(
            (row) => row.reportDateMs == _reportDateMs,
            orElse: () => rows.first,
          );
    final items = <(String, double?, Color)>[
      (l10n.fundAssetClassStock, selected?.stockPct, palette.brand),
      (l10n.fundAssetClassBond, selected?.bondPct, palette.chartSeries[0]),
      (l10n.fundAssetClassCash, selected?.depositPct, palette.warning),
      (l10n.fundAssetClassOther, selected?.otherPct, palette.muted),
    ];
    return SectionCard(
      title: l10n.fundAssetAllocationTitle,
      trailing: selected?.reportDateMs == null
          ? null
          : Text(
              l10n.fundReportPeriodValue(
                _reportDateLabel(selected!.reportDateMs),
              ),
              style: TextStyle(
                fontSize: AppTextStyles.microSize,
                color: palette.muted,
              ),
            ),
      child: allocation.isLoading
          ? Text(l10n.commonLoading, style: TextStyle(color: palette.muted))
          : !(selected?.hasData ?? false)
          ? Text(
              l10n.fundAssetAllocationEmpty,
              style: TextStyle(color: palette.muted),
            )
          : Column(
              children: [
                if (rows.length > 1) ...[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final row in rows)
                          Padding(
                            padding: const EdgeInsets.only(
                              right: AppSpacing.sm,
                            ),
                            child: AppFilterChip(
                              label: _reportDateLabel(row.reportDateMs),
                              selected: row == selected,
                              onTap: () => setState(
                                () => _reportDateMs = row.reportDateMs,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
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
                              fontSize: AppTextStyles.captionSize,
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

class _IndustryCard extends ConsumerStatefulWidget {
  const _IndustryCard({required this.thscode});

  final String thscode;

  @override
  ConsumerState<_IndustryCard> createState() => _IndustryCardState();
}

class _IndustryCardState extends ConsumerState<_IndustryCard> {
  String? _reportPeriod;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final industry = ref.watch(fundIndustryAllocationProvider(widget.thscode));
    final data = industry.valueOrNull;
    final periods = data?.periods ?? const <FundIndustryPeriod>[];
    final selected = periods.isEmpty
        ? null
        : periods.firstWhere(
            (period) => period.reportPeriod == _reportPeriod,
            orElse: () => periods.first,
          );
    return SectionCard(
      title: l10n.fundIndustryAllocationTitle,
      trailing: selected == null
          ? null
          : Text(
              l10n.fundReportPeriodValue(selected.reportPeriod),
              style: TextStyle(
                fontSize: AppTextStyles.microSize,
                color: palette.muted,
              ),
            ),
      child: industry.isLoading
          ? Text(l10n.commonLoading, style: TextStyle(color: palette.muted))
          : !(selected?.items.isNotEmpty ?? false)
          ? Text(
              l10n.fundIndustryAllocationEmpty,
              style: TextStyle(color: palette.muted),
            )
          : Column(
              children: [
                if (periods.length > 1) ...[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final period in periods)
                          Padding(
                            padding: const EdgeInsets.only(
                              right: AppSpacing.sm,
                            ),
                            child: AppFilterChip(
                              label: period.reportPeriod,
                              selected:
                                  period.reportPeriod == selected!.reportPeriod,
                              onTap: () => setState(
                                () => _reportPeriod = period.reportPeriod,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                for (final item in selected!.items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 88,
                          child: Text(
                            item.name,
                            style: TextStyle(
                              color: palette.text,
                              fontSize: AppTextStyles.labelSize,
                            ),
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
                              fontSize: AppTextStyles.captionSize,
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

class _ProfileCard extends ConsumerStatefulWidget {
  const _ProfileCard({required this.profile});

  final AsyncValue<FundProfile?> profile;

  @override
  ConsumerState<_ProfileCard> createState() => _ProfileCardState();
}

class _ProfileCardState extends ConsumerState<_ProfileCard> {
  String? _managerKey;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final data = widget.profile.valueOrNull;
    final companyId = data?.companyId;
    final managers = data?.managers ?? const <FundManagerEntry>[];
    final rules = data?.tradeRules ?? const <FundTradeRule>[];
    final rates = data?.rateInfos ?? const <FundRateInfo>[];
    final selectedManager = _resolveManager(managers);
    return SectionCard(
      title: l10n.fundProfileTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (companyId != null)
            _CompanyLinkRow(
              companyName: data?.management ?? '--',
              onTap: () => _showCompanySheet(context, ref, companyId),
            )
          else
            InfoRow(
              label: l10n.fundCompanyTitle,
              value: data?.management ?? '--',
            ),
          InfoRow(
            label: l10n.fundProfileScale,
            value: data?.scale == null ? '--' : Fmt.amount(data!.scale),
          ),
          InfoRow(
            label: l10n.fundEstablishedDate,
            value: data?.estabDateMs == null
                ? '--'
                : Fmt.date(MarketClock.dateOnlyFromMs(data!.estabDateMs!)),
          ),
          InfoRow(
            label: l10n.fundProfileUnitNav,
            value: data?.unitNav == null ? '--' : Fmt.price(data!.unitNav),
          ),
          if (selectedManager != null) ...[
            const SizedBox(height: AppSpacing.xs),
            _ManagerReferenceBlock(
              managers: managers,
              selected: selectedManager,
              onShowPicker: () => _showManagerPicker(
                context,
                managers,
                selectedManager,
                (manager) =>
                    setState(() => _managerKey = _managerIdentity(manager)),
              ),
            ),
          ],
          if (rules.isNotEmpty) ...[
            FundSectionSubtitle(l10n.fundTradeRulesTitle),
            for (final rule in rules)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        rule.title ?? '--',
                        style: TextStyle(
                          fontSize: AppTextStyles.labelSize,
                          color: palette.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      rule.displayTime ?? '--',
                      style: TextStyle(
                        fontSize: AppTextStyles.captionSize,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (rates.isNotEmpty) ...[
            FundSectionSubtitle(l10n.fundFeeRatesTitle),
            for (final rate in rates)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        [
                          _rateTypeLabel(l10n, rate.rateType),
                          _chargeModeLabel(l10n, rate.chargeMode),
                        ].where((item) => item.isNotEmpty).join(' · '),
                        style: TextStyle(
                          fontSize: AppTextStyles.labelSize,
                          color: palette.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      _ratePairLabel(l10n, rate),
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: AppTextStyles.captionSize,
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

  FundManagerEntry? _resolveManager(List<FundManagerEntry> managers) {
    if (managers.isEmpty) {
      return null;
    }
    final key = _managerKey;
    if (key == null) {
      return managers.first;
    }
    return managers.firstWhere(
      (manager) => _managerIdentity(manager) == key,
      orElse: () => managers.first,
    );
  }

  String _managerIdentity(FundManagerEntry manager) =>
      manager.managerId ?? '${manager.name}/${manager.startDateMs}';
}

/// 「基金经理」引用信息：姓名 + 任职回报 / 任职天数 / 任职起止时间。
class _ManagerReferenceBlock extends StatelessWidget {
  const _ManagerReferenceBlock({
    required this.managers,
    required this.selected,
    required this.onShowPicker,
  });

  final List<FundManagerEntry> managers;
  final FundManagerEntry selected;
  final VoidCallback onShowPicker;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: selected.managerId == null
              ? null
              : () => context.push('/fund/managers/${selected.managerId}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.fundManagerTitle,
                    style: TextStyle(
                      fontSize: AppTextStyles.labelSize,
                      color: palette.textSecondary,
                    ),
                  ),
                ),
                Text(
                  selected.name ?? '--',
                  style: TextStyle(
                    fontSize: AppTextStyles.labelSize,
                    color: palette.brand,
                  ),
                ),
                if (managers.length > 1) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    l10n.fundManagerOthersCount(managers.length),
                    style: TextStyle(
                      fontSize: AppTextStyles.captionSize,
                      color: palette.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        InfoRow(
          label: l10n.fundManagerTenureReturn,
          value: selected.tenureReturnPct == null
              ? '--'
              : Fmt.percent(selected.tenureReturnPct!),
          valueColor: _signColor(palette, selected.tenureReturnPct),
        ),
        InfoRow(
          label: l10n.fundManagerTenureDays,
          value: selected.tenureDays == null
              ? '--'
              : l10n.fundManagerTenureDaysValue(selected.tenureDays!),
        ),
        InfoRow(
          label: l10n.fundManagerTenurePeriod,
          value: _tenureRange(l10n, selected),
        ),
        if (managers.length > 1)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onShowPicker,
              child: Text(l10n.fundManagerViewMore),
            ),
          ),
      ],
    );
  }
}

String _tenureRange(AppLocalizations l10n, FundManagerEntry manager) {
  final start = manager.startDateMs == null
      ? '--'
      : Fmt.date(MarketClock.dateOnlyFromMs(manager.startDateMs!));
  final end = manager.endDateMs == null
      ? l10n.fundManagerTenurePresent
      : Fmt.date(MarketClock.dateOnlyFromMs(manager.endDateMs!));
  return '$start ~ $end';
}

/// 「基金公司」行：点击在底部弹窗展示公司详情。
class _CompanyLinkRow extends StatelessWidget {
  const _CompanyLinkRow({required this.companyName, required this.onTap});

  final String companyName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.smAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Text(
              l10n.fundCompanyTitle,
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: AppTextStyles.labelSize,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                companyName,
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: palette.brand,
                  fontSize: AppTextStyles.labelSize,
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

/// 引用列表弹层：展示 `manager_info` 的任职信息，姓名点按进入经理详情页。
Future<void> _showManagerPicker(
  BuildContext context,
  List<FundManagerEntry> managers,
  FundManagerEntry selected,
  ValueChanged<FundManagerEntry> onSelect,
) {
  return showAppSheet<void>(
    context: context,
    builder: (sheetContext) {
      final palette = AppPalette.of(sheetContext);
      final l10n = L10n.current;
      return SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            AppSheetTitle(title: l10n.fundManagerPickerTitle),
            for (final manager in managers)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  manager.name ?? '--',
                  style: TextStyle(
                    fontSize: AppTextStyles.bodySize,
                    color: palette.text,
                  ),
                ),
                subtitle: Text(
                  [
                    l10n.fundManagerTenureReturnValue(
                      manager.tenureReturnPct == null
                          ? '--'
                          : Fmt.percent(manager.tenureReturnPct!),
                    ),
                    l10n.fundManagerTenureLabelValue(
                      manager.tenureDays == null
                          ? '--'
                          : l10n.fundManagerTenureDaysValue(
                              manager.tenureDays!,
                            ),
                    ),
                  ].join(' · '),
                  style: TextStyle(
                    fontSize: AppTextStyles.captionSize,
                    color: palette.muted,
                  ),
                ),
                trailing:
                    manager.managerId == selected.managerId &&
                        manager.name == selected.name
                    ? Icon(Icons.check, size: 18, color: palette.brand)
                    : null,
                onTap: () {
                  onSelect(manager);
                  Navigator.of(sheetContext).pop();
                },
              ),
          ],
        ),
      );
    },
  );
}

/// 费率类型文案。
String _rateTypeLabel(AppLocalizations l10n, String? value) => switch (value) {
  'purchase' => l10n.fundFeePurchase,
  'redemption' => l10n.fundFeeRedemption,
  'recurring_investment' => l10n.fundFeeRecurringInvestment,
  'management' => l10n.fundFeeManagement,
  'custody' => l10n.fundFeeCustody,
  'sales_service' => l10n.fundFeeSalesService,
  null || '' => '',
  _ => value,
};

/// 收费模式：只保留「买入时收取 / 后端收费」，其余不展示。
String _chargeModeLabel(AppLocalizations l10n, String? value) =>
    switch (value) {
      'front' => l10n.fundChargeFront,
      'back' => l10n.fundChargeBack,
      _ => '',
    };

String _ratePairLabel(AppLocalizations l10n, FundRateInfo rate) {
  final standard = rate.standardRate ?? '--';
  final annual =
      rate.rateType == 'management' ||
      rate.rateType == 'custody' ||
      rate.rateType == 'sales_service';
  final suffix = l10n.fundRateAnnualSuffix;
  String withAnnualSuffix(String value) {
    if (!annual) return value;
    if (value.endsWith('/年')) {
      return '${value.substring(0, value.length - '/年'.length)}$suffix';
    }
    return value.endsWith(suffix) ? value : '$value$suffix';
  }

  final base = withAnnualSuffix(standard);
  final discounted = rate.discountedRate;
  if (discounted == null || discounted == standard) return base;
  return '$base → ${withAnnualSuffix(discounted)}';
}

Future<void> _showCompanySheet(
  BuildContext context,
  WidgetRef ref,
  String companyId,
) {
  return showAppSheet<void>(
    context: context,
    builder: (sheetContext) => _CompanySheet(companyId: companyId),
  );
}

/// 基金公司详情弹层（`/api/fund/companies/detail`）。
class _CompanySheet extends ConsumerWidget {
  const _CompanySheet({required this.companyId});

  final String companyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = L10n.current;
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
          loading: () => SizedBox(
            height: 140,
            child: LoadingView(message: l10n.fundCompanyLoading),
          ),
          error: (error, _) => ErrorView(
            error: error is AppException ? error.error : const NetworkError(),
            onRetry: () => ref.invalidate(fundCompanyProvider(companyId)),
          ),
          data: (data) => data == null
              ? EmptyView(title: l10n.fundCompanyEmptyTitle)
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSheetTitle(title: l10n.fundCompanyTitle),
                    InfoRow(
                      label: l10n.fundCompanyName,
                      value: data.name ?? '--',
                    ),
                    InfoRow(
                      label: l10n.fundCompanyType,
                      value: data.type ?? '--',
                    ),
                    InfoRow(
                      label: l10n.fundEstablishedDate,
                      value: data.establishedDateMs == null
                          ? '--'
                          : Fmt.date(
                              MarketClock.dateOnlyFromMs(
                                data.establishedDateMs!,
                              ),
                            ),
                    ),
                    InfoRow(
                      label: l10n.fundCompanyFundCount,
                      value: data.fundCount == null
                          ? '--'
                          : l10n.fundCompanyFundCountValue(data.fundCount!),
                    ),
                    InfoRow(
                      label: l10n.fundCompanyScale,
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
    final l10n = L10n.current;
    final data = holdings.valueOrNull;
    final stockRatio = data?.totalStockRatioPct ?? data?.stockRatioPct;
    return SectionCard(
      title: l10n.fundHoldingsTitle,
      child: data == null || !data.hasData
          ? Text(
              holdings.isLoading ? l10n.commonLoading : l10n.fundHoldingsEmpty,
              style: TextStyle(color: palette.muted),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (stockRatio != null)
                      _kv(
                        palette,
                        l10n.fundHoldingsStockAssets,
                        Fmt.ratio(stockRatio),
                      ),
                    if (data.totalBondRatioPct != null)
                      _kv(
                        palette,
                        l10n.fundHoldingsBondAssets,
                        Fmt.ratio(data.totalBondRatioPct),
                      ),
                    if (data.totalFundRatioPct != null)
                      _kv(
                        palette,
                        l10n.fundHoldingsFundAssets,
                        Fmt.ratio(data.totalFundRatioPct),
                      ),
                    if (data.turnoverRatePct != null)
                      _kv(
                        palette,
                        l10n.fundHoldingsTurnoverRate,
                        Fmt.ratio(data.turnoverRatePct),
                      ),
                    if (data.concentrationRatio != null)
                      _kv(
                        palette,
                        l10n.fundHoldingsConcentration,
                        '${data.concentrationRatio!.toStringAsFixed(2)}%',
                      ),
                    _kv(
                      palette,
                      l10n.fundHoldingsMainIndustry,
                      data.mainIndustry ?? '--',
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final group in _holdingGroups(l10n, data.items)) ...[
                  Padding(
                    padding: const EdgeInsets.only(
                      top: AppSpacing.xs,
                      bottom: AppSpacing.xs,
                    ),
                    child: Text(
                      l10n.fundHoldingGroupTitle(
                        group.label,
                        group.items.length,
                      ),
                      style: TextStyle(
                        fontSize: AppTextStyles.captionSize,
                        fontWeight: FontWeight.w600,
                        color: palette.textSecondary,
                      ),
                    ),
                  ),
                  for (final item in group.items) _HoldingRow(item: item),
                ],
              ],
            ),
    );
  }

  Widget _kv(AppPalette palette, String label, String value) => Text(
    '$label $value',
    style: TextStyle(fontSize: AppTextStyles.captionSize, color: palette.muted),
  );
}

class _HoldingGroup {
  const _HoldingGroup({required this.label, required this.items});

  final String label;
  final List<FundHolding> items;
}

const _holdingTypeOrder = ['stock', 'bond', 'fund'];

List<_HoldingGroup> _holdingGroups(
  AppLocalizations l10n,
  List<FundHolding> items,
) {
  final labels = {
    'stock': l10n.fundAssetClassStock,
    'bond': l10n.fundAssetClassBond,
    'fund': l10n.fundAssetClassFund,
  };
  final Map<String, List<FundHolding>> grouped = {};
  for (final item in items) {
    (grouped[item.assetType ?? 'other'] ??= []).add(item);
  }
  final keys = grouped.keys.toList()
    ..sort((a, b) {
      final ai = _holdingTypeOrder.indexOf(a);
      final bi = _holdingTypeOrder.indexOf(b);
      final ra = ai == -1 ? _holdingTypeOrder.length : ai;
      final rb = bi == -1 ? _holdingTypeOrder.length : bi;
      return ra != rb ? ra.compareTo(rb) : a.compareTo(b);
    });
  return [
    for (final key in keys)
      _HoldingGroup(
        label: labels[key] ?? (key == 'other' ? l10n.fundAssetClassOther : key),
        items: grouped[key]!,
      ),
  ];
}

String _assetTypeLabel(AppLocalizations l10n, String? assetType) =>
    switch (assetType) {
      'stock' => l10n.fundAssetTypeStock,
      'bond' => l10n.fundAssetTypeBond,
      'fund' => l10n.fundAssetTypeFund,
      _ => assetType ?? '--',
    };

class _HoldingRow extends StatelessWidget {
  const _HoldingRow({required this.item});

  final FundHolding item;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    return InkWell(
      onTap: () => _showHoldingDetail(context, item),
      borderRadius: AppRadius.smAll,
      child: Padding(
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
                  if (item.assetType == 'stock' &&
                      isAShareThscode(item.thscode))
                    GestureDetector(
                      onTap: () => context.push('/stock/${item.thscode}'),
                      child: Text(
                        item.name ?? item.ticker ?? item.thscode,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: palette.brand),
                      ),
                    )
                  else
                    Text(
                      item.name ?? item.ticker ?? item.thscode,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: palette.text),
                    ),
                  Text.rich(
                    TextSpan(
                      style: TextStyle(
                        fontSize: AppTextStyles.microSize,
                        color: palette.muted,
                      ),
                      children: [
                        TextSpan(
                          text: l10n.fundHoldingMarketValue(
                            Fmt.amount(item.marketValue),
                          ),
                        ),
                        if (item.changePct != null) ...[
                          TextSpan(text: ' · ${l10n.fundHoldingVsPrior} '),
                          TextSpan(
                            text: Fmt.percent(item.changePct),
                            style: TextStyle(
                              color: _signColor(palette, item.changePct),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              item.ratio == null ? '--' : '${item.ratio!.toStringAsFixed(2)}%',
              style: TextStyle(color: palette.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showHoldingDetail(BuildContext context, FundHolding item) {
  return showAppSheet<void>(
    context: context,
    builder: (sheetContext) {
      final l10n = L10n.current;
      String ratioText(double? value) =>
          value == null ? '--' : '${value.toStringAsFixed(2)}%';
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSheetTitle(title: item.name ?? item.ticker ?? item.thscode),
              InfoRow(
                label: l10n.fundHoldingAssetName,
                value: item.name ?? item.ticker ?? '--',
              ),
              InfoRow(label: l10n.fundHoldingCode, value: item.thscode),
              InfoRow(
                label: l10n.fundHoldingAssetType,
                value: _assetTypeLabel(l10n, item.assetType),
              ),
              InfoRow(
                label: l10n.fundHoldingNavRatio,
                value: ratioText(item.ratio),
              ),
              InfoRow(
                label: l10n.fundHoldingsMarketValueLabel,
                value: Fmt.amount(item.marketValue),
              ),
              InfoRow(
                label: l10n.fundHoldingPositionCount,
                value: item.positionCount == null
                    ? '--'
                    : Fmt.amount(item.positionCount),
              ),
              InfoRow(
                label: l10n.fundHoldingSecurityMarketValueRatio,
                value: ratioText(item.securityMarketValueRatePct),
              ),
              InfoRow(
                label: l10n.fundHoldingPeriodChange,
                value: item.changePct == null
                    ? '--'
                    : Fmt.percent(item.changePct),
              ),
              InfoRow(
                label: l10n.fundHoldingRank,
                value: item.rank?.toString() ?? '--',
              ),
              InfoRow(
                label: l10n.fundReportingPeriod,
                value: _reportDateLabel(item.endDateMs),
              ),
            ],
          ),
        ),
      );
    },
  );
}

String _reportDateLabel(int? ms) =>
    ms == null ? '--' : Fmt.date(MarketClock.dateOnlyFromMs(ms));

/// 带符号数值的颜色：涨红 / 跌绿 / 零用中性色。
Color _signColor(AppPalette palette, double? value) {
  if (value == null) {
    return palette.textSecondary;
  }
  if (value > 0) {
    return palette.upText;
  }
  if (value < 0) {
    return palette.downText;
  }
  return palette.flat;
}
