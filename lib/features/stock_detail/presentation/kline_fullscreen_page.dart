import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/kline.dart';
import '../../../core/models/quote.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../application/kline_indicator_prefs.dart';
import '../application/stock_detail_provider.dart';
import 'widgets/kline_chart.dart';

/// 横屏全屏 K 线页：双击图表进入（详情页内），退出时恢复竖屏。
///
/// 全屏内可切换周期与复权（指数仅日 K · 不复权），指标参数与详情页共用全局设置。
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
  int _visibleStart = 0;
  int _visibleEnd = 0;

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
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  bool get _usesInitialBars =>
      _interval == widget.initialInterval && _adjust == widget.initialAdjust;

  void _rebaseWindow(int length) {
    if (length < 2) {
      return;
    }
    if (_visibleStart >= length - 1 || _visibleEnd >= length) {
      _visibleStart = 0;
      _visibleEnd = length - 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final settings =
        ref.watch(klineIndicatorSettingsProvider).valueOrNull ??
        KlineIndicatorSettings.defaults;
    final barsAsync = ref.watch(
      stockKlineBarsProvider((
        thscode: widget.thscode,
        interval: _interval,
        adjust: _adjust,
      )),
    );
    return Scaffold(
      backgroundColor: palette.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bars =
                barsAsync.valueOrNull ??
                (_usesInitialBars ? widget.initialBars : const <Quote>[]);
            _rebaseWindow(bars.length);
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.sm,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.xs,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.close_rounded),
                        tooltip: '退出全屏',
                      ),
                      Expanded(
                        child: Text(
                          '${widget.name} · ${_interval.label} · ${_adjust.label}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall?.copyWith(
                            color: palette.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (!widget.isIndex) ...[
                        for (final interval in KlineInterval.values)
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: AppFilterChip(
                              label: interval.label,
                              selected: interval == _interval,
                              onTap: () => setState(() {
                                _interval = interval;
                                _visibleStart = 0;
                                _visibleEnd = 0;
                              }),
                            ),
                          ),
                        const SizedBox(width: AppSpacing.sm),
                        for (final adjust in AdjustType.values)
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: AppFilterChip(
                              label: adjust.label,
                              selected: adjust == _adjust,
                              onTap: () => setState(() {
                                _adjust = adjust;
                                _visibleStart = 0;
                                _visibleEnd = 0;
                              }),
                            ),
                          ),
                      ],
                      const SizedBox(width: AppSpacing.md),
                      Text(
                        '共 ${bars.length} 根',
                        style: textTheme.bodySmall?.copyWith(
                          color: palette.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.sm,
                      0,
                      AppSpacing.sm,
                      AppSpacing.sm,
                    ),
                    child: barsAsync.hasError
                        ? Center(
                            child: Text(
                              'K 线加载失败，请返回重试',
                              style: textTheme.bodyMedium?.copyWith(
                                color: palette.muted,
                              ),
                            ),
                          )
                        : bars.isEmpty
                        ? Center(
                            child: Text(
                              '暂无 K 线数据',
                              style: textTheme.bodyMedium?.copyWith(
                                color: palette.muted,
                              ),
                            ),
                          )
                        : PannableKlineChart(
                            bars: bars,
                            height: constraints.maxHeight,
                            subchart: widget.subchart,
                            showMovingAverages: widget.showMovingAverages,
                            maPeriods: settings.maPeriods,
                            macdFast: settings.macdFast,
                            macdSlow: settings.macdSlow,
                            macdSignal: settings.macdSignal,
                            onWindowChanged: (start, end) => setState(() {
                              _visibleStart = start;
                              _visibleEnd = end;
                            }),
                            onDoubleTap: () => Navigator.of(context).maybePop(),
                          ),
                  ),
                ),
                if (bars.length >= 2)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.sm,
                      0,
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
            );
          },
        ),
      ),
    );
  }
}
