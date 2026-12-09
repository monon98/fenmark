import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/watchlist_repository.dart';
import '../../../core/error/app_error.dart';
import '../../../core/models/instrument.dart';
import '../../../core/models/kline.dart';
import '../../../core/models/quote.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/top_toast.dart';
import '../../search/application/search_providers.dart';
import '../../stock_detail/presentation/widgets/kline_compare_chart.dart';
import '../../watchlist/application/watchlist_providers.dart';
import '../application/compare_providers.dart';

/// 批量对比：A 股 / 指数 / 基金三类标的的归一化走势对比。
///
/// 数据统一走三类批量日线接口（每类单批 ≤10 只）；支持搜索添加与从自选池
/// 快速勾选，选中组合不同窗口独立缓存。入口统一在市场页「市场数据」底部。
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
  static const List<(String, int)> _ranges = [
    ('近 1 月', 30),
    ('近 3 月', 90),
    ('近 1 年', 365),
  ];
  static const int _maxPicks = 5;

  late final TabController _tabs;
  final Map<CompareMarket, List<ComparePick>> _picks = {
    for (final market in CompareMarket.values) market: <ComparePick>[],
  };
  int _days = 90;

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

  Future<void> _addPicks(CompareMarket market) async {
    final added = await showModalBottomSheet<List<ComparePick>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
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

  Widget _marketBody(CompareMarket market) {
    final palette = AppPalette.of(context);
    final picks = _picks[market]!;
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
                        '尚未选择${market.label}标的',
                        style: TextStyle(color: palette.muted, fontSize: 12),
                      )
                    : Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          for (final pick in picks)
                            InputChip(
                              label: Text(
                                pick.name,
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
                                  (item) => item.code == pick.code,
                                ),
                              ),
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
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
    final addLabel = Text('添加${market.label}标的');
    if (picks.isEmpty) {
      return EmptyView(
        title: '尚未选择${market.label}标的',
        message: '通过搜索或从自选池添加 2~$_maxPicks 只${market.label}标的，即可对比区间走势。',
        action: FilledButton.tonal(
          onPressed: () => _addPicks(market),
          child: addLabel,
        ),
      );
    }
    if (picks.length < 2) {
      return EmptyView(
        title: '至少选择 2 个标的',
        message: '再添加 ${2 - picks.length} 只${market.label}标的即可开始对比。',
        action: FilledButton.tonal(
          onPressed: () => _addPicks(market),
          child: const Text('添加标的'),
        ),
      );
    }
    final query = CompareQuery(
      market: market,
      codes: [for (final pick in picks) pick.code],
      days: _days,
    );
    return ref
        .watch(compareSeriesProvider(query))
        .when(
          loading: () => const LoadingView(),
          error: (error, _) => ErrorView(
            error: error is AppException ? error.error : const UnknownError(),
            onRetry: () => ref.invalidate(compareSeriesProvider(query)),
          ),
          data: (series) =>
              _CompareChartList(market: market, picks: picks, series: series),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('批量对比')),
      body: Column(
        children: [
          TabBar(
            controller: _tabs,
            labelPadding: const EdgeInsets.symmetric(horizontal: 4),
            tabs: [
              for (final market in CompareMarket.values)
                Tab(text: market.label),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              AppSpacing.xs,
            ),
            child: Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final range in _ranges)
                  AppFilterChip(
                    label: range.$1,
                    selected: _days == range.$2,
                    onTap: () => setState(() => _days = range.$2),
                  ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                for (final market in CompareMarket.values) _marketBody(market),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompareChartList extends StatelessWidget {
  const _CompareChartList({
    required this.market,
    required this.picks,
    required this.series,
  });

  final CompareMarket market;
  final List<ComparePick> picks;
  final Map<String, List<Kline>> series;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final lines = <CompareLine>[];
    for (var i = 0; i < picks.length; i++) {
      final pick = picks[i];
      final bars = series[pick.code] ?? const <Kline>[];
      if (bars.isEmpty) {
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
        message: '窗口内至少需要两条有效日线；可缩短区间或更换标的再试。',
        action: FilledButton.tonal(
          onPressed: () => Navigator.pop(context),
          child: const Text('返回'),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: KlineCompareChart(lines: lines, height: 240),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            0,
          ),
          child: Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.xs,
            children: [for (final line in lines) _LegendItem(line: line)],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Text(
            '按各${market.label}窗口首个交易日归一化展示区间涨跌幅；拖动/捏合可缩放，点按查看当日对比。',
            style: TextStyle(color: palette.muted, fontSize: 12, height: 1.5),
          ),
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.line});

  final CompareLine line;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final change = line.changePct;
    final color = change == null
        ? palette.muted
        : change > 0
        ? palette.up
        : change < 0
        ? palette.down
        : palette.muted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: line.color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          line.label,
          style: TextStyle(fontSize: 12, color: palette.textSecondary),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          change == null ? '--' : Fmt.percent(change),
          style: TextStyle(
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// 添加标的弹层：搜索 + 自选池两段式，多选后一次性带入。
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
      item.assetType == AssetType.fund && _isTradable(item.thscode),
  };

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
      showTopToast(context, '最多对比 ${widget.maxPicks} 个标的', success: false);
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
    final textTheme = Theme.of(context).textTheme;
    final entries =
        ref.watch(watchlistControllerProvider).valueOrNull ??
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
                  child: Text(
                    '添加${widget.market.label}标的',
                    style: textTheme.titleMedium,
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
              if (widget.market == CompareMarket.fund)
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
                      '场外基金无日线行情，搜索与自选中仅展示 .SH / .SZ 场内基金。',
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
                            '没有匹配的${widget.market.label}标的',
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
                    _SectionLabel(text: '自选池'),
                    if (watchlist.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.page,
                          vertical: AppSpacing.sm,
                        ),
                        child: Text(
                          '自选里暂无${widget.market.label}标的，可用上方搜索添加。',
                          style: TextStyle(color: palette.muted, fontSize: 12),
                        ),
                      ),
                    for (final entry in watchlist)
                      _checkTile(
                        code: entry.thscode,
                        name: entry.label,
                        subtitle: entry.thscode,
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
