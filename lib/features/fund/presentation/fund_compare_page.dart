import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_error.dart';
import '../../../core/data/watchlist_repository.dart';
import '../../../core/models/instrument.dart';
import '../../../core/models/kline.dart';
import '../../../core/models/quote.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/top_toast.dart';
import '../../stock_detail/presentation/widgets/kline_compare_chart.dart';
import '../../watchlist/application/watchlist_providers.dart';
import '../application/fund_extra_providers.dart';

/// 基金对比页参数：从自选分组「对比」或基金详情带入。
class FundCompareArgs {
  const FundCompareArgs({required this.codes, required this.names});

  final List<String> codes;
  final Map<String, String> names;
}

/// 场内基金区间走势对比（归一化涨跌幅）。
///
/// 数据来自 `/api/fund/market/historical-batch`；场外基金没有日线，
/// 入口处会过滤，数据不足时给出说明。
class FundComparePage extends ConsumerStatefulWidget {
  const FundComparePage({super.key, required this.args});

  final FundCompareArgs args;

  @override
  ConsumerState<FundComparePage> createState() => _FundComparePageState();
}

class _FundComparePageState extends ConsumerState<FundComparePage> {
  static const List<(String, int)> _ranges = [
    ('近 1 月', 30),
    ('近 3 月', 90),
    ('近 1 年', 365),
  ];
  static const int _maxFunds = 5;

  late final List<String> _codes;
  late final Map<String, String> _names;
  int _days = 90;

  @override
  void initState() {
    super.initState();
    _codes = List<String>.of(widget.args.codes);
    _names = Map<String, String>.of(widget.args.names);
  }

  bool _isTradable(String code) => code.endsWith('.SH') || code.endsWith('.SZ');

  Future<void> _addFunds() async {
    final entries =
        ref.read(watchlistControllerProvider).valueOrNull ??
        const <WatchlistEntry>[];
    final candidates = <WatchlistEntry>[
      for (final entry in entries)
        if (entry.category == AssetType.fund &&
            _isTradable(entry.thscode) &&
            !_codes.contains(entry.thscode))
          entry,
    ];
    if (candidates.isEmpty) {
      showTopToast(context, '自选里没有可补充的场内基金', success: false);
      return;
    }
    final picked = <String>{};
    final selected = await showModalBottomSheet<List<String>>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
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
                child: Text(
                  '添加对比基金',
                  style: Theme.of(sheetContext).textTheme.titleMedium,
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final entry in candidates)
                      CheckboxListTile(
                        value: picked.contains(entry.thscode),
                        title: Text(entry.label),
                        subtitle: Text(entry.thscode),
                        onChanged: (checked) => setSheetState(() {
                          if (checked ?? false) {
                            picked.add(entry.thscode);
                          } else {
                            picked.remove(entry.thscode);
                          }
                        }),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.page),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: picked.isEmpty
                        ? null
                        : () => Navigator.pop(sheetContext, picked.toList()),
                    child: const Text('确定'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected == null || selected.isEmpty || !mounted) {
      return;
    }
    final room = _maxFunds - _codes.length;
    if (room <= 0) {
      showTopToast(context, '最多对比 $_maxFunds 只基金', success: false);
      return;
    }
    setState(() {
      for (final code in selected.take(room)) {
        if (_codes.contains(code)) {
          continue;
        }
        _codes.add(code);
        _names.putIfAbsent(
          code,
          () => entries
              .firstWhere(
                (entry) => entry.thscode == code,
                orElse: () => WatchlistEntry(thscode: code, name: code),
              )
              .label,
        );
      }
    });
  }

  List<Quote> _toQuotes(List<Kline> bars) => <Quote>[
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
  ];

  Widget _buildBody(AppPalette palette) {
    final tradable = <String>[
      for (final code in _codes)
        if (_isTradable(code)) code,
    ];
    if (tradable.isEmpty) {
      return EmptyView(
        title: '暂无可对比的场内基金',
        message: '场外基金没有日线行情，请从自选里添加 .SH/.SZ 场内基金。',
        action: FilledButton.tonal(
          onPressed: _addFunds,
          child: const Text('添加基金'),
        ),
      );
    }
    final query = FundCompareQuery(codes: tradable, days: _days);
    final async = ref.watch(fundCompareProvider(query));
    return async.when(
      loading: () => const LoadingView(),
      error: (error, _) => ErrorView(
        error: error is AppException ? error.error : const UnknownError(),
        onRetry: () => ref.invalidate(fundCompareProvider(query)),
      ),
      data: (series) {
        final lines = <CompareLine>[];
        for (var i = 0; i < tradable.length; i++) {
          final code = tradable[i];
          final bars = series[code] ?? const <Kline>[];
          if (bars.isEmpty) {
            continue;
          }
          lines.add(
            CompareLine(
              label: _names[code] ?? code,
              bars: _toQuotes(bars),
              color: palette.chartSeries[i % palette.chartSeries.length],
            ),
          );
        }
        if (lines.length < 2) {
          return EmptyView(
            title: '对比数据不足',
            message: '至少需要两只基金的区间日线；可添加自选里的场内基金再试。',
            action: FilledButton.tonal(
              onPressed: _addFunds,
              child: const Text('添加基金'),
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
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.page,
                vertical: AppSpacing.sm,
              ),
              child: Text(
                '按各基金窗口首个交易日归一化展示区间涨跌幅；拖动/捏合可缩放，点按查看当日对比。',
                style: TextStyle(
                  color: palette.muted,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('基金对比'),
        actions: [
          IconButton(
            tooltip: '添加基金',
            onPressed: _addFunds,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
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
          Expanded(child: _buildBody(palette)),
        ],
      ),
    );
  }
}
