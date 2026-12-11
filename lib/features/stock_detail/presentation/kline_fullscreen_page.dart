import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/market_indices.dart';
import '../../../core/models/kline.dart';
import '../../../core/models/quote.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../application/kline_indicator_prefs.dart';
import '../application/stock_detail_provider.dart';
import 'widgets/kline_chart.dart';
import 'widgets/kline_indicator_sheet.dart';

/// 横屏全屏 K 线页：双击图表进入（详情页内），退出时先转回竖屏再关闭。
///
/// 列表页只做快速浏览（周期/复权/区间 + 图），全屏承担全部操作与配置：
/// 副图切换、指标参数、均线图例、区间统计、周期范围预设。
class KlineFullscreenPage extends ConsumerStatefulWidget {
  const KlineFullscreenPage({
    super.key,
    required this.thscode,
    required this.name,
    required this.isIndex,
    required this.initialInterval,
    required this.initialAdjust,
    required this.initialBars,
    this.subchart = KlineSubchart.volume,
    this.showMovingAverages = true,
  });

  final String thscode;
  final String name;
  final bool isIndex;
  final KlineInterval initialInterval;
  final AdjustType initialAdjust;
  final List<Quote> initialBars;
  final KlineSubchart subchart;
  final bool showMovingAverages;

  @override
  ConsumerState<KlineFullscreenPage> createState() =>
      _KlineFullscreenPageState();
}

class _KlineFullscreenPageState extends ConsumerState<KlineFullscreenPage> {
  late KlineInterval _interval = widget.initialInterval;
  late AdjustType _adjust = widget.initialAdjust;
  late KlineSubchart _subchart = widget.subchart;
  late bool _showMovingAverages = widget.showMovingAverages;
  KlineIndicatorSettings _settings = const KlineIndicatorSettings();
  int? _visibleStart;
  int? _visibleEnd;
  int? _presetBars;
  int _zoomToken = 0;
  bool _exiting = false;

  bool get _isIndexMode =>
      widget.isIndex ||
      isMarketIndexCode(widget.thscode) ||
      widget.thscode.contains('INDEX');

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  @override
  void dispose() {
    // 兜底：异常退出路径也恢复方向（正常退出已在 _exit 里先转回竖屏）。
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  /// 先转回竖屏、等一次系统转屏，再 pop；否则会先渲染竖屏列表再旋转而闪烁。
  Future<void> _exit() async {
    if (_exiting) {
      return;
    }
    _exiting = true;
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
    ]);
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (mounted) {
      Navigator.of(context).maybePop();
    }
  }

  void _selectInterval(KlineInterval value) {
    setState(() {
      _interval = value;
      _presetBars = null;
      _zoomToken++;
    });
  }

  void _selectAdjust(AdjustType value) {
    setState(() {
      _adjust = value;
      _presetBars = null;
      _zoomToken++;
    });
  }

  List<(String, int)> _presetsFor(KlineInterval interval) => switch (interval) {
    KlineInterval.day => const [
      ('近 2 月', 40),
      ('近 3 月', 60),
      ('近 6 月', 120),
      ('近 1 年', 250),
    ],
    KlineInterval.week => const [
      ('近 3 月', 13),
      ('近 6 月', 26),
      ('近 1 年', 52),
      ('近 3 年', 156),
    ],
    KlineInterval.month => const [('近 1 年', 12), ('近 3 年', 36), ('近 5 年', 60)],
  };

  void _openIndicatorSheet() {
    showKlineIndicatorSheet(context, ref).then((_) {
      final next = ref.read(klineIndicatorSettingsProvider);
      if (next.hasValue && mounted) {
        setState(() => _settings = next.value!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final theme = Theme.of(context);
    final async = ref.watch(
      stockKlineBarsProvider((
        thscode: widget.thscode,
        interval: _isIndexMode ? KlineInterval.day : _interval,
        adjust: _isIndexMode ? AdjustType.none : _adjust,
      )),
    );
    final settings = ref.watch(klineIndicatorSettingsProvider).valueOrNull;
    _settings = settings ?? _settings;
    final bars = async.valueOrNull ?? widget.initialBars;
    final presets = _presetsFor(_interval);
    final effectiveInterval = _isIndexMode ? KlineInterval.day : _interval;
    final effectiveAdjust = _isIndexMode ? AdjustType.none : _adjust;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _exit();
        }
      },
      child: Scaffold(
        backgroundColor: palette.bg,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: '返回',
                    onPressed: _exit,
                    icon: Icon(Icons.close, color: palette.muted),
                  ),
                  Expanded(
                    child: Text(
                      '${widget.name} · ${effectiveInterval.label} · ${effectiveAdjust.label}',
                      style: theme.textTheme.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.md),
                    child: Text(
                      '共 ${bars.length} 根',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (!_isIndexMode)
                      for (final value in KlineInterval.values)
                        AppFilterChip(
                          label: value.label,
                          selected: _interval == value,
                          onTap: () => _selectInterval(value),
                        ),
                    if (!_isIndexMode)
                      for (final value in AdjustType.values)
                        AppFilterChip(
                          label: value.label,
                          selected: _adjust == value,
                          onTap: () => _selectAdjust(value),
                        ),
                    for (final (label, count) in presets)
                      AppFilterChip(
                        label: label,
                        selected: _presetBars == count,
                        onTap: () => setState(() {
                          _presetBars = count;
                          _zoomToken++;
                        }),
                      ),
                    AppFilterChip(
                      label: '指标',
                      selected: false,
                      onTap: _openIndicatorSheet,
                    ),
                    AppFilterChip(
                      label: _showMovingAverages ? '均线开' : '均线关',
                      selected: _showMovingAverages,
                      onTap: () => setState(
                        () => _showMovingAverages = !_showMovingAverages,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      '副图',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    for (final value in KlineSubchart.values)
                      AppFilterChip(
                        label: value.label,
                        selected: _subchart == value,
                        onTap: () => setState(() => _subchart = value),
                      ),
                    if (_showMovingAverages)
                      for (final (period, color) in _maLegend(palette))
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(width: 10, height: 3, color: color),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              'MA$period',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.muted,
                              ),
                            ),
                          ],
                        ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Expanded(
                child: async.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => Center(
                    child: Text(
                      'K 线加载失败',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                  ),
                  data: (data) {
                    final list = data.isEmpty ? bars : data;
                    if (list.length < 2) {
                      return Center(
                        child: Text(
                          '暂无 K 线数据',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: palette.muted,
                          ),
                        ),
                      );
                    }
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      child: PannableKlineChart(
                        bars: list,
                        visibleBars: _presetBars,
                        zoomToken: _zoomToken,
                        subchart: _subchart,
                        showMovingAverages: _showMovingAverages,
                        maPeriods: _settings.maPeriods,
                        macdFast: _settings.macdFast,
                        macdSlow: _settings.macdSlow,
                        macdSignal: _settings.macdSignal,
                        onWindowChanged: (start, end) {
                          setState(() {
                            _visibleStart = start;
                            _visibleEnd = end;
                          });
                        },
                        onDoubleTap: _exit,
                      ),
                    );
                  },
                ),
              ),
              if (_visibleStart != null && _visibleEnd != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: KlineRangeStatsBar(
                    bars: bars,
                    start: _visibleStart,
                    end: _visibleEnd,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<(int, Color)> _maLegend(AppPalette palette) => [
    for (var i = 0; i < _settings.maPeriods.length; i++)
      (
        _settings.maPeriods[i],
        palette.chartSeries[i % palette.chartSeries.length],
      ),
  ];
}
