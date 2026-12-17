import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/watchlist_repository.dart';
import '../../../core/error/app_error.dart';
import '../../../core/models/instrument.dart';
import '../../../core/models/kline.dart';
import '../../../core/models/quote.dart';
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
  static const Map<CompareMarket, List<(String, int)>> _presets = {
    CompareMarket.stock: [
      ('1 月', 30),
      ('3 月', 90),
      ('1 年', 365),
      ('3 年', 1095),
      ('5 年', 1825),
      ('10 年', 3650),
    ],
    CompareMarket.marketIndex: [
      ('1 月', 30),
      ('3 月', 90),
      ('1 年', 365),
      ('3 年', 1095),
      ('5 年', 1825),
    ],
    CompareMarket.fund: [
      ('1 月', 30),
      ('3 月', 90),
      ('1 年', 365),
      ('3 年', 1095),
      ('5 年', 1825),
    ],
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
    final days = _presetDays[market] ?? _presets[market]!.last.$2;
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
      helpText: '选择${market.label}对比区间（≤${market.maxYears} 年）',
      saveText: '确定',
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
          for (final (label, days) in _presets[market]!)
            AppFilterChip(
              label: label,
              fontSize: 13,
              selected: _presetDays[market] == days,
              onTap: () => setState(() {
                _presetDays[market] = days;
                _customRanges.remove(market);
              }),
            ),
          AppFilterChip(
            label: '自定义',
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
                label: interval.label.replaceFirst('K', '线'),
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
                        '尚未选择${market.label} thscode',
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
                                      ? '展开全部（${picks.length}）'
                                      : '收起',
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
                label: Text(picks.length >= _maxPicks ? '已满 $_maxPicks' : '添加'),
              ),
            ],
          ),
        ),
        Expanded(child: _marketContent(market, picks)),
      ],
    );
  }

  Widget _marketContent(CompareMarket market, List<ComparePick> picks) {
    final addLabel = Text('添加${market.label} thscode');
    if (picks.isEmpty) {
      return EmptyView(
        title: '尚未选择${market.label} thscode',
        message: '通过搜索或从自选池添加 2~$_maxPicks 只${market.label} thscode，即可对比区间走势。',
        action: FilledButton.tonal(
          onPressed: () => _addPicks(market),
          child: addLabel,
        ),
      );
    }
    if (picks.length < 2) {
      return EmptyView(
        title: '至少选择 2 个 thscode',
        message: '再添加 ${2 - picks.length} 只${market.label} thscode即可开始对比。',
        action: FilledButton.tonal(
          onPressed: () => _addPicks(market),
          child: const Text('添加 thscode'),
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
      appBar: AppBar(title: const Text('批量对比')),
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
        title: '对比数据不足',
        message:
            '所选区间内至少需要两条有效${interval.label}线；'
            '可切换区间、周期或更换 thscode 再试。',
        action: FilledButton.tonal(
          onPressed: () => Navigator.pop(context),
          child: const Text('返回'),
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
              '以下 thscode 在所选区间内无行情：${missing.join('、')}',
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
            '按各${market.label}窗口首个交易日归一化展示区间涨跌幅；'
            '${interval.label}口径，拖动/捏合可缩放，点按查看当日对比。',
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
        '最多对比 ${widget.maxPicks} 个 thscode',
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
        ? '场内基金历史日线仅支持 ETF（LOF/REITs 无行情）；仅展示 .SH / .SZ 场内基金。'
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
                    title: '添加${widget.market.label} thscode',
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                child: AppSearchField(
                  hintText: '搜索代码或名称，如 600519 / 沪深300',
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
                      _SectionLabel(text: '搜索结果'),
                      if (filtered.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.page,
                            vertical: AppSpacing.sm,
                          ),
                          child: Text(
                            '没有匹配的${widget.market.label} thscode',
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
                    _SectionLabel(text: '自选池（全部分组）'),
                    if (watchlist.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.page,
                          vertical: AppSpacing.sm,
                        ),
                        child: Text(
                          '自选里暂无${widget.market.label} thscode，可用上方搜索添加。',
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
                    child: Text('确定（${_picked.length}/${widget.maxPicks}）'),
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
