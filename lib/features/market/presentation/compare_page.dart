import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/watchlist_repository.dart';
import '../../../core/error/app_error.dart';
import '../../../core/models/instrument.dart';
import '../../../core/models/kline.dart';
import '../../../core/models/quote.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/app_tab_bar.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/top_toast.dart';
import '../../search/application/search_providers.dart';
import '../../stock_detail/presentation/widgets/kline_compare_chart.dart';
import '../../watchlist/application/watchlist_providers.dart';
import '../application/compare_providers.dart';
import '../../../shared/widgets/app_sheet.dart';
import '../../../shared/widgets/max_content_width.dart';

/// 批量对比：A 股 / 指数 / 场内基金三类标的的归一化走势对比。
///
/// 数据统一走三类批量行情接口（每类单批 ≤10 只）：A 股支持 10 年窗口与
/// 日/周/月线，指数与场内基金支持 5 年窗口与日线。支持预设区间与手动选择
/// 区间、搜索添加、从全部自选分组快速勾选；上方标的胶囊同时是颜色图例。
class ComparePage extends ConsumerStatefulWidget {
  const ComparePage({
    super.key,
    this.initialPicks = const <CompareMarket, List<ComparePick>>{},
  });

  /// 预置标的（测试或深链直接进入对比）。
  final Map<CompareMarket, List<ComparePick>> initialPicks;

  @override
  ConsumerState<ComparePage> createState() => _ComparePageState();
}

class _ComparePageState extends ConsumerState<ComparePage>
    with SingleTickerProviderStateMixin {
  static const Map<CompareMarket, List<int>> _presets = {
    CompareMarket.stock: [30, 90, 365, 1095, 1825, 3650],
    CompareMarket.marketIndex: [30, 90, 365, 1095, 1825],
    CompareMarket.fund: [30, 90, 365, 1095, 1825],
  };

  /// 三类批量历史接口的上限都是 10 个代码。
  static const int _maxPicks = 10;

  /// 查询区间锚点：进入页面时固定，避免每次 build 生成新的 end 让缓存失效。
  final DateTime _anchor = DateTime.now();

  late final TabController _tabs;
  final Map<CompareMarket, List<ComparePick>> _picks = {
    for (final market in CompareMarket.values) market: <ComparePick>[],
  };

  /// 当前预设区间的天数；`null` 表示使用 [ _customRanges ] 的自定义区间。
  final Map<CompareMarket, int?> _presetDays = {
    CompareMarket.stock: 90,
    CompareMarket.marketIndex: 90,
    CompareMarket.fund: 90,
  };
  final Map<CompareMarket, DateTimeRange> _customRanges = {};
  final Map<CompareMarket, KlineInterval> _intervals = {
    CompareMarket.stock: KlineInterval.day,
    CompareMarket.marketIndex: KlineInterval.day,
    CompareMarket.fund: KlineInterval.day,
  };

  /// 标的胶囊（颜色图例）超过内联上限时按 Tab 记忆展开状态。
  final Set<CompareMarket> _legendExpanded = <CompareMarket>{};

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: CompareMarket.values.length, vsync: this);
    for (final entry in widget.initialPicks.entries) {
      _picks[entry.key] = List<ComparePick>.of(entry.value);
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  DateTimeRange _rangeFor(CompareMarket market) {
    final custom = _customRanges[market];
    if (custom != null) {
      return custom;
    }
    final days = _presetDays[market] ?? _presets[market]!.last;
    return DateTimeRange(
      start: _anchor.subtract(Duration(days: days)),
      end: _anchor,
    );
  }

  Color _seriesColor(CompareMarket market, int index) {
    final palette = AppPalette.of(context);
    return palette.chartSeries[index % palette.chartSeries.length];
  }

  Future<void> _addPicks(CompareMarket market) async {
    final added = await showAppSheet<List<ComparePick>>(
      context: context,
      builder: (sheetContext) => _AddCompareSheet(
        market: market,
        selected: {for (final pick in _picks[market]!) pick.code},
        maxPicks: _maxPicks,
      ),
    );
    if (added == null || added.isEmpty || !mounted) {
      return;
    }
    setState(() {
      for (final pick in added) {
        if (_picks[market]!.length >= _maxPicks) {
          break;
        }
        if (_picks[market]!.any((item) => item.code == pick.code)) {
          continue;
        }
        _picks[market]!.add(pick);
      }
    });
  }

  Future<void> _pickCustomRange(CompareMarket market) async {
    final now = DateTime.now();
    final first = now.subtract(Duration(days: market.maxYears * 365 + 1));
    final current = _rangeFor(market);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: first,
      lastDate: now,
      initialDateRange: DateTimeRange(
        start: current.start.isBefore(first) ? first : current.start,
        end: current.end.isAfter(now) ? now : current.end,
      ),
      helpText: L10n.current.marketCompareRangeHelp(
        market.label,
        market.maxYears,
      ),
      saveText: L10n.current.commonConfirm,
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _customRanges[market] = DateTimeRange(
        start: DateTime(
          picked.start.year,
          picked.start.month,
          picked.start.day,
        ),
        end: DateTime(
          picked.end.year,
          picked.end.month,
          picked.end.day,
          23,
          59,
          59,
        ),
      );
      _presetDays[market] = null;
    });
  }

  Widget _rangeRow(CompareMarket market) {
    final palette = AppPalette.of(context);
    final custom = _presetDays[market] == null;
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final days in _presets[market]!)
            AppFilterChip(
              label: _presetLabel(days),
              fontSize: 13,
              selected: _presetDays[market] == days,
              onTap: () => setState(() {
                _presetDays[market] = days;
                _customRanges.remove(market);
              }),
            ),
          AppFilterChip(
            label: L10n.current.marketRangeCustom,
            fontSize: 13,
            selected: custom,
            onTap: () => _pickCustomRange(market),
          ),
          if (custom)
            Text(
              '${_fmtDate(_rangeFor(market).start)} ~ '
              '${_fmtDate(_rangeFor(market).end)}',
              style: TextStyle(color: palette.muted, fontSize: 11),
            ),
        ],
      ),
    );
  }

  Widget _intervalRow(CompareMarket market) {
    if (!market.supportsWeekMonth) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.page,
        right: AppSpacing.page,
        bottom: AppSpacing.xs,
      ),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final interval in KlineInterval.values)
              AppFilterChip(
                label: _klineLabel(interval),
                fontSize: 13,
                selected: _intervals[market] == interval,
                onTap: () => setState(() => _intervals[market] = interval),
              ),
          ],
        ),
      ),
    );
  }

  Widget _marketBody(CompareMarket market) {
    final palette = AppPalette.of(context);
    final picks = _picks[market]!;
    final legendExpanded = _legendExpanded.contains(market);
    final collapsedLegend =
        !legendExpanded && picks.length > kCompareLegendInlineLimit;
    final legendPicks = collapsedLegend
        ? picks.take(kCompareLegendInlineLimit).toList(growable: false)
        : picks;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.xs,
            AppSpacing.page,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: picks.isEmpty
                    ? Text(
                        L10n.current.marketCompareNoSelection(market.label),
                        style: TextStyle(color: palette.muted, fontSize: 12),
                      )
                    : Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (var i = 0; i < legendPicks.length; i++)
                            InputChip(
                              avatar: Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: _seriesColor(market, i),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              label: Text(
                                legendPicks[i].name,
                                overflow: TextOverflow.ellipsis,
                              ),
                              labelStyle: TextStyle(
                                fontSize: 12,
                                color: palette.text,
                              ),
                              deleteIcon: const Icon(
                                Icons.close_rounded,
                                size: 16,
                              ),
                              onDeleted: () => setState(
                                () => picks.removeWhere(
                                  (item) => item.code == legendPicks[i].code,
                                ),
                              ),
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                            ),
                          if (picks.length > kCompareLegendInlineLimit)
                            InkWell(
                              key: const ValueKey('compareLegendToggle'),
                              borderRadius: AppRadius.smAll,
                              onTap: () => setState(() {
                                if (!_legendExpanded.remove(market)) {
                                  _legendExpanded.add(market);
                                }
                              }),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.xs,
                                  vertical: AppSpacing.xs,
                                ),
                                child: Text(
                                  collapsedLegend
                                      ? L10n.current.marketCompareExpandAll(
                                          picks.length,
                                        )
                                      : L10n.current.marketCompareCollapse,
                                  style: TextStyle(
                                    color: palette.brand,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
              const SizedBox(width: AppSpacing.sm),
              TextButton.icon(
                onPressed: picks.length >= _maxPicks
                    ? null
                    : () => _addPicks(market),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(
                  picks.length >= _maxPicks
                      ? L10n.current.marketCompareFull(_maxPicks)
                      : L10n.current.commonAdd,
                ),
              ),
            ],
          ),
        ),
        Expanded(child: _marketContent(market, picks)),
      ],
    );
  }

  Widget _marketContent(CompareMarket market, List<ComparePick> picks) {
    final addLabel = Text(L10n.current.marketCompareAddThscode(market.label));
    if (picks.isEmpty) {
      return EmptyView(
        title: L10n.current.marketCompareNoSelection(market.label),
        message: L10n.current.marketCompareEmptyHint(
          2,
          _maxPicks,
          market.label,
        ),
        action: FilledButton.tonal(
          onPressed: () => _addPicks(market),
          child: addLabel,
        ),
      );
    }
    if (picks.length < 2) {
      return EmptyView(
        title: L10n.current.marketCompareAtLeastTwo,
        message: L10n.current.marketCompareAddMore(
          2 - picks.length,
          market.label,
        ),
        action: FilledButton.tonal(
          onPressed: () => _addPicks(market),
          child: Text(L10n.current.marketCompareAddThscodeShort),
        ),
      );
    }
    final range = _rangeFor(market);
    final query = CompareQuery(
      market: market,
      codes: [for (final pick in picks) pick.code],
      start: range.start,
      end: range.end,
      interval: _intervals[market]!,
    );
    return ref
        .watch(compareSeriesProvider(query))
        .when(
          loading: () => const LoadingView(),
          error: (error, _) => ErrorView(
            error: error is AppException ? error.error : const UnknownError(),
            onRetry: () => ref.invalidate(compareSeriesProvider(query)),
          ),
          data: (series) => _CompareChartList(
            market: market,
            picks: picks,
            series: series,
            interval: _intervals[market]!,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(L10n.current.marketCompareTitle)),
      body: MaxContentWidth(
        child: Column(
          children: [
            AppTabBar(
              controller: _tabs,
              labels: [for (final market in CompareMarket.values) market.label],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.xs,
              ),
              child: AnimatedBuilder(
                animation: _tabs,
                builder: (context, _) {
                  final market = CompareMarket.values[_tabs.index];
                  return _rangeRow(market);
                },
              ),
            ),
            AnimatedBuilder(
              animation: _tabs,
              builder: (context, _) {
                final market = CompareMarket.values[_tabs.index];
                return _intervalRow(market);
              },
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  for (final market in CompareMarket.values)
                    _marketBody(market),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _fmtDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

class _CompareChartList extends StatelessWidget {
  const _CompareChartList({
    required this.market,
    required this.picks,
    required this.series,
    required this.interval,
  });

  final CompareMarket market;
  final List<ComparePick> picks;
  final Map<String, List<Kline>> series;
  final KlineInterval interval;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final lines = <CompareLine>[];
    final missing = <String>[];
    for (var i = 0; i < picks.length; i++) {
      final pick = picks[i];
      final bars = series[pick.code] ?? const <Kline>[];
      if (bars.isEmpty) {
        missing.add(pick.name);
        continue;
      }
      lines.add(
        CompareLine(
          label: pick.name,
          bars: [
            for (final bar in bars)
              Quote(
                thscode: bar.thscode,
                timestamp: bar.dateMs,
                openPrice: bar.openPrice,
                highPrice: bar.highPrice,
                lowPrice: bar.lowPrice,
                lastPrice: bar.closePrice,
                volume: bar.volume,
                turnover: bar.turnover,
              ),
          ],
          color: palette.chartSeries[i % palette.chartSeries.length],
        ),
      );
    }
    if (lines.length < 2) {
      return EmptyView(
        title: L10n.current.marketCompareInsufficientTitle,
        message: L10n.current.marketCompareInsufficientMessage(interval.label),
        action: FilledButton.tonal(
          onPressed: () => Navigator.pop(context),
          child: Text(L10n.current.commonBack),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      children: [
        if (missing.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.xs,
              AppSpacing.page,
              0,
            ),
            child: Text(
              L10n.current.marketCompareMissing(
                missing.join(L10n.current.marketListSeparator),
              ),
              style: TextStyle(color: palette.muted, fontSize: 12),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: KlineCompareChart(lines: lines, height: 260),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Text(
            L10n.current.marketCompareFootnote(market.label, interval.label),
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.5),
          ),
        ),
      ],
    );
  }
}

/// 添加标的弹层：搜索 + 全部自选分组两段式，多选后一次性带入。
class _AddCompareSheet extends ConsumerStatefulWidget {
  const _AddCompareSheet({
    required this.market,
    required this.selected,
    required this.maxPicks,
  });

  final CompareMarket market;
  final Set<String> selected;
  final int maxPicks;

  @override
  ConsumerState<_AddCompareSheet> createState() => _AddCompareSheetState();
}

class _AddCompareSheetState extends ConsumerState<_AddCompareSheet> {
  final Set<String> _picked = {};
  final Map<String, String> _names = {};
  String _keyword = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _picked.addAll(widget.selected);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  bool _isTradable(String code) => code.endsWith('.SH') || code.endsWith('.SZ');

  bool _matches(Instrument item) => switch (widget.market) {
    CompareMarket.stock => item.assetType == AssetType.stock,
    CompareMarket.marketIndex => item.assetType == AssetType.marketIndex,
    CompareMarket.fund =>
      item.assetType == AssetType.fund &&
          _isTradable(item.thscode) &&
          _isEtf(item),
  };

  /// 场内基金批量历史只支持 ETF；搜索索引带细分类型时据此过滤，缺省再按代码兜底。
  bool _isEtf(Instrument item) {
    final source = item.sourceAssetType;
    if (source == null || source.isEmpty) {
      return true;
    }
    return source == 'fund-etf';
  }

  bool _watchlistMatches(WatchlistEntry entry) => switch (widget.market) {
    CompareMarket.stock => entry.category == AssetType.stock,
    CompareMarket.marketIndex => entry.category == AssetType.marketIndex,
    CompareMarket.fund =>
      entry.category == AssetType.fund && _isTradable(entry.thscode),
  };

  void _onKeywordChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) {
        return;
      }
      setState(() => _keyword = value.trim());
    });
  }

  void _toggle(String code, String name) {
    if (_picked.contains(code)) {
      setState(() => _picked.remove(code));
      return;
    }
    if (_picked.length >= widget.maxPicks) {
      showTopToast(
        context,
        L10n.current.marketCompareMaxToast(widget.maxPicks),
        success: false,
      );
      return;
    }
    setState(() {
      _picked.add(code);
      _names[code] = name;
    });
  }

  void _submit() {
    final picks = [
      for (final code in _picked)
        ComparePick(code: code, name: _names[code] ?? code),
    ];
    Navigator.pop(context, picks);
  }

  Widget _checkTile({
    required String code,
    required String name,
    required String subtitle,
  }) {
    final checked = _picked.contains(code);
    return CheckboxListTile(
      dense: true,
      value: checked,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      onChanged: (_) => _toggle(code, name),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final entries =
        ref.watch(watchlistAllEntriesProvider).valueOrNull ??
        const <WatchlistEntry>[];
    final watchlist = [
      for (final entry in entries)
        if (_watchlistMatches(entry)) entry,
    ];
    final results = _keyword.isEmpty
        ? const <Instrument>[]
        : ref
                  .watch(
                    searchResultsProvider((
                      keyword: _keyword,
                      exchange: null,
                      assetType: null,
                    )),
                  )
                  .valueOrNull ??
              const <Instrument>[];
    final filtered = [
      for (final item in results)
        if (_matches(item)) item,
    ];
    final marketHint = widget.market == CompareMarket.fund
        ? L10n.current.marketCompareFundHint
        : null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  AppSpacing.sm,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AppSheetTitle(
                    title: L10n.current.marketCompareAddThscode(
                      widget.market.label,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                child: AppSearchField(
                  hintText: L10n.current.marketCompareSearchHint,
                  onChanged: _onKeywordChanged,
                ),
              ),
              if (marketHint != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.sm,
                    AppSpacing.page,
                    0,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      marketHint,
                      style: TextStyle(color: palette.muted, fontSize: 12),
                    ),
                  ),
                ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  children: [
                    if (_keyword.isNotEmpty) ...[
                      _SectionLabel(
                        text: L10n.current.marketCompareSearchResults,
                      ),
                      if (filtered.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.page,
                            vertical: AppSpacing.sm,
                          ),
                          child: Text(
                            L10n.current.marketCompareNoMatch(
                              widget.market.label,
                            ),
                            style: TextStyle(
                              color: palette.muted,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      for (final item in filtered)
                        _checkTile(
                          code: item.thscode,
                          name: item.name,
                          subtitle: item.thscode,
                        ),
                    ],
                    _SectionLabel(
                      text: L10n.current.marketCompareWatchlistPool,
                    ),
                    if (watchlist.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.page,
                          vertical: AppSpacing.sm,
                        ),
                        child: Text(
                          L10n.current.marketCompareWatchlistEmpty(
                            widget.market.label,
                          ),
                          style: TextStyle(color: palette.muted, fontSize: 12),
                        ),
                      ),
                    for (final entry in watchlist)
                      _checkTile(
                        code: entry.thscode,
                        name: entry.name,
                        subtitle: '${entry.thscode} · ${entry.category.label}',
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.page),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _picked.isEmpty ? null : _submit,
                    child: Text(
                      L10n.current.marketCompareConfirmCount(
                        _picked.length,
                        widget.maxPicks,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.sm,
        AppSpacing.page,
        AppSpacing.xs,
      ),
      child: Text(
        text,
        style: TextStyle(
          color: palette.muted,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// 预设区间天数 → 展示标签。
String _presetLabel(int days) => switch (days) {
  30 => L10n.current.marketRange1Month,
  90 => L10n.current.marketRange3Months,
  365 => L10n.current.marketRange1Year,
  1095 => L10n.current.marketRange3Years,
  1825 => L10n.current.marketRange5Years,
  _ => L10n.current.marketRange10Years,
};

/// K 线周期 → 周期选择标签（日线 / 周线 / 月线）。
String _klineLabel(KlineInterval interval) => switch (interval) {
  KlineInterval.day => L10n.current.marketIntervalDay,
  KlineInterval.week => L10n.current.marketIntervalWeek,
  KlineInterval.month => L10n.current.marketIntervalMonth,
};
