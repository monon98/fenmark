import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/market_indices.dart';
import '../../../core/models/kline.dart';
import '../../../core/models/quote.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/kline_indicator_prefs.dart';
import '../application/stock_detail_provider.dart';
import 'widgets/kline_chart.dart';
import 'widgets/kline_indicator_sheet.dart';

/// 横屏全屏 K 线页：双击图表进入（详情页内），退出时先转回竖屏再关闭。
///
/// 列表页只做快速浏览（日 K · 范围 · 图形切换），全屏承担全部操作与配置：
/// 设置项收进最左一列、图表占满剩余高度，均线可逐个开关，指标参数单独配置。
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
  KlineRange? _preset;
  int _zoomToken = 0;
  int? _visibleStart;
  int? _visibleEnd;
  bool _exiting = false;
  bool _canPop = false;

  /// 单独开关的均线：null 表示全部展示。切换后只影响展示，不改参数。
  Set<int>? _visibleMa;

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

  /// 先转回竖屏、等一次系统转屏，再 pop。
  ///
  /// 旧实现的坑：`PopScope.canPop=false` 时 `maybePop()` 会被 PopScope 拦截，
  /// 于是只转了方向、页面退不出去。这里先把 [canPop] 放开再退。
  Future<void> _exit() async {
    if (_exiting) {
      return;
    }
    _exiting = true;
    if (mounted) {
      setState(() => _canPop = true);
    }
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
    ]);
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _selectInterval(KlineInterval value) {
    setState(() {
      _interval = value;
      _preset = null;
      _zoomToken++;
    });
  }

  void _selectAdjust(AdjustType value) {
    setState(() {
      _adjust = value;
      _preset = null;
      _zoomToken++;
    });
  }

  void _openIndicatorSheet() {
    showKlineIndicatorSheet(context, ref).then((_) {
      if (mounted) {
        // 参数可能改动了均线周期：回到「全部展示」。
        setState(() => _visibleMa = null);
      }
    });
  }

  void _toggleMa(int period, List<int> periods) {
    setState(() {
      final current = _visibleMa ??= periods.toSet();
      if (!current.remove(period)) {
        current.add(period);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final theme = Theme.of(context);
    final settings =
        ref.watch(klineIndicatorSettingsProvider).valueOrNull ??
        KlineIndicatorSettings.defaults;
    final effectiveInterval = _isIndexMode ? KlineInterval.day : _interval;
    final effectiveAdjust = _isIndexMode ? AdjustType.none : _adjust;
    final async = ref.watch(
      stockKlineBarsProvider((
        thscode: widget.thscode,
        interval: effectiveInterval,
        adjust: effectiveAdjust,
      )),
    );
    final bars = async.valueOrNull ?? widget.initialBars;
    final visibleMa = _visibleMa == null
        ? settings.maPeriods
        : [
            for (final period in settings.maPeriods)
              if (_visibleMa!.contains(period)) period,
          ];
    final presets = klinePresetsFor(effectiveInterval);

    return PopScope(
      canPop: _canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _exit();
        }
      },
      child: Scaffold(
        backgroundColor: palette.bg,
        body: SafeArea(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 118,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: '退出全屏',
                        onPressed: _exit,
                        icon: Icon(Icons.close, color: palette.muted),
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.sm,
                          0,
                          AppSpacing.sm,
                          AppSpacing.sm,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!_isIndexMode) ...[
                              _LeftLabel('周期'),
                              _LeftChips([
                                for (final value in KlineInterval.values)
                                  AppFilterChip(
                                    label: value.label,
                                    selected: _interval == value,
                                    fontSize: 11,
                                    onTap: () => _selectInterval(value),
                                  ),
                              ]),
                            ],
                            _LeftLabel('范围'),
                            _LeftChips([
                              for (final preset in presets)
                                AppFilterChip(
                                  label: preset.label,
                                  selected: _preset == preset,
                                  fontSize: 11,
                                  onTap: () => setState(() {
                                    _preset = preset;
                                    _zoomToken++;
                                  }),
                                ),
                            ]),
                            _LeftLabel('副图'),
                            _LeftChips([
                              for (final value in KlineSubchart.values)
                                AppFilterChip(
                                  label: value.label,
                                  selected: _subchart == value,
                                  fontSize: 11,
                                  onTap: () =>
                                      setState(() => _subchart = value),
                                ),
                            ]),
                            _LeftLabel('均线'),
                            _LeftChips([
                              for (final period in settings.maPeriods)
                                AppFilterChip(
                                  label: 'MA$period',
                                  selected: visibleMa.contains(period),
                                  fontSize: 10,
                                  onTap: () =>
                                      _toggleMa(period, settings.maPeriods),
                                ),
                            ]),
                            if (!_isIndexMode) ...[
                              _LeftLabel('复权'),
                              _LeftChips([
                                for (final value in AdjustType.values)
                                  AppFilterChip(
                                    label: value.label,
                                    selected: _adjust == value,
                                    fontSize: 10,
                                    onTap: () => _selectAdjust(value),
                                  ),
                              ]),
                            ],
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.sm,
                        0,
                        AppSpacing.sm,
                        AppSpacing.xs,
                      ),
                      child: AppButton(
                        '指标参数',
                        variant: AppButtonVariant.secondary,
                        expanded: true,
                        onPressed: _openIndicatorSheet,
                      ),
                    ),
                  ],
                ),
              ),
              Container(width: 1, color: palette.line),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.sm,
                        AppSpacing.xs,
                        AppSpacing.sm,
                        0,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${widget.name} · ${effectiveInterval.label} · ${effectiveAdjust.label}',
                              style: theme.textTheme.titleMedium,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '共 ${bars.length} 根',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: async.when(
                        loading: () =>
                            const Center(child: AppSpinner(size: 20)),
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
                          return LayoutBuilder(
                            builder: (context, constraints) => Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                              ),
                              child: PannableKlineChart(
                                bars: list,
                                height: constraints.maxHeight,
                                visibleBars: _preset?.days,
                                zoomToken: _zoomToken,
                                subchart: _subchart,
                                showMovingAverages: visibleMa.isNotEmpty,
                                maPeriods: visibleMa,
                                macdFast: settings.macdFast,
                                macdSlow: settings.macdSlow,
                                macdSignal: settings.macdSignal,
                                onWindowChanged: (start, end) {
                                  if (start == _visibleStart &&
                                      end == _visibleEnd) {
                                    return;
                                  }
                                  setState(() {
                                    _visibleStart = start;
                                    _visibleEnd = end;
                                  });
                                },
                                onDoubleTap: _exit,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    if (_visibleStart != null && _visibleEnd != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.sm,
                          AppSpacing.xs,
                          AppSpacing.sm,
                          AppSpacing.xs,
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
            ],
          ),
        ),
      ),
    );
  }
}

class _LeftLabel extends StatelessWidget {
  const _LeftLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: palette.muted, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _LeftChips extends StatelessWidget {
  const _LeftChips(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: children,
    );
  }
}
