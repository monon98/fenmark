import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/market_indices.dart';
import '../../../core/models/kline.dart';
import '../../../core/models/quote.dart';
import '../../../core/models/special_market.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/kline_indicator_prefs.dart';
import '../application/stock_detail_provider.dart';
import 'widgets/kline_chart.dart';
import 'widgets/kline_indicator_edit_dialog.dart';
import 'widgets/kline_weekly_overview.dart';

/// 高度不小于该值时才在图表下方显示周线概览。
const double kKlineFullscreenWeeklyMinHeight = 420;

/// 左侧配置栏最小宽度。
const double kKlineFullscreenSidebarMinWidth = 128;

/// 左侧配置栏最大宽度。
const double kKlineFullscreenSidebarMaxWidth = 184;

/// 左侧配置栏宽度占视口宽度的比例。
const double kKlineFullscreenSidebarWidthRatio = 0.22;

/// 按视口宽度计算左侧配置栏宽度：随视口伸缩并限制在最小/最大宽度之间。
double klineFullscreenSidebarWidth(double viewportWidth) =>
    (viewportWidth * kKlineFullscreenSidebarWidthRatio)
        .clamp(kKlineFullscreenSidebarMinWidth, kKlineFullscreenSidebarMaxWidth)
        .toDouble();

/// 横屏全屏 K 线页：双击图表进入（详情页内），退出时先转回竖屏再关闭。
///
/// 全屏承担全部操作与配置，左侧为竖向配置栏、右侧为 K 线图：
/// - 配置栏自上而下：退出与标题 / 周期 / 范围 / 副图（成交量、MACD）/
///   均线逐条（MA5、MA10…）/ 复权；高度不足时栏内纵向滚动；
///   周期·范围·复权点开中间弹框切换；长按 MA / MACD 只编辑该指标参数；
/// - 右侧图表占满剩余宽高，主图:副图固定 4:1，底部区间统计保持单行；
/// - 进入隐藏系统状态栏/导航栏，退出先转竖屏再关闭。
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
  int? _focusStart;
  int? _focusEnd;
  int _focusToken = 0;
  int? _focusWeekStart;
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
    // 全屏沉浸：隐藏状态栏与导航栏，保留手势返回。
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    // 兜底：异常退出路径也恢复方向与系统栏（正常退出已在 _exit 里先恢复）。
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  /// 先恢复系统栏并转回竖屏、等一次系统转屏，再 pop。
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
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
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
      _clearWeekFocus();
    });
  }

  void _selectAdjust(AdjustType value) {
    setState(() {
      _adjust = value;
      _preset = null;
      _zoomToken++;
      _clearWeekFocus();
    });
  }

  void _selectPreset(KlineRange? value) {
    setState(() {
      _preset = value;
      _zoomToken++;
      _clearWeekFocus();
    });
  }

  void _clearWeekFocus() {
    _focusStart = null;
    _focusEnd = null;
    _focusWeekStart = null;
  }

  void _selectWeek(int start, int end) {
    setState(() {
      _focusWeekStart = start;
      _focusStart = start;
      _focusEnd = end;
      _focusToken++;
    });
  }

  /// 副图按钮：单击切换成交量 / MACD；长按 MACD 才进入单项参数配置。
  void _onSubchartTap(KlineSubchart value) {
    if (value == _subchart) {
      return;
    }
    setState(() => _subchart = value);
  }

  Future<void> _editMaPeriod(int index) async {
    final saved = await showKlineMaPeriodDialog(context, ref, index: index);
    if (saved && mounted) {
      // 周期可能改动了，回到「全部展示」避免原选中集合失效。
      setState(() => _visibleMa = null);
    }
  }

  Future<void> _editMacd() async {
    await showKlineMacdDialog(context, ref);
  }

  void _toggleMa(int period, List<int> periods) {
    setState(() {
      final current = _visibleMa ??= periods.toSet();
      if (!current.remove(period)) {
        current.add(period);
      }
    });
  }

  Future<T> _pickOption<T>({
    required String title,
    required List<(T, String)> items,
    required T? current,
  }) async {
    final picked = await showDialog<T>(
      context: context,
      builder: (dialogContext) {
        final palette = AppPalette.of(dialogContext);
        return AppDialog(
          title: title,
          content: AppButtonWrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final (value, label) in items)
                AppButton(
                  label,
                  variant: value == current
                      ? AppButtonVariant.primary
                      : AppButtonVariant.secondary,
                  onPressed: () => Navigator.of(dialogContext).pop(value),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  L10n.current.stockKlineCurrentOptionHint,
                  style: TextStyle(color: palette.muted, fontSize: 10),
                ),
              ),
            ],
          ),
          actions: [
            AppButton(
              L10n.current.commonCancel,
              variant: AppButtonVariant.secondary,
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
          ],
        );
      },
    );
    return picked as T;
  }

  Future<void> _pickInterval() async {
    final value = await _pickOption<KlineInterval>(
      title: L10n.current.stockKlineInterval,
      items: [for (final v in KlineInterval.values) (v, v.label)],
      current: _interval,
    );
    _selectInterval(value);
  }

  Future<void> _pickRange() async {
    final presets = klinePresetsFor(
      _isIndexMode ? KlineInterval.day : _interval,
    );
    final value = await _pickOption<KlineRange>(
      title: L10n.current.stockKlineRange,
      items: [for (final v in presets) (v, v.label)],
      current: _preset,
    );
    _selectPreset(value);
  }

  Future<void> _pickAdjust() async {
    final value = await _pickOption<AdjustType>(
      title: L10n.current.stockKlineAdjust,
      items: [for (final v in AdjustType.values) (v, v.label)],
      current: _adjust,
    );
    _selectAdjust(value);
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
    final adjustmentEvents = widget.isIndex
        ? const <AdjustmentEvent>[]
        : ref.watch(adjustmentEventsProvider(widget.thscode)).valueOrNull ??
              const <AdjustmentEvent>[];
    final bars = async.valueOrNull ?? widget.initialBars;
    final visibleMa = _visibleMa == null
        ? settings.maPeriods
        : [
            for (final period in settings.maPeriods)
              if (_visibleMa!.contains(period)) period,
          ];

    Widget chartPanel({required bool showWeekly}) {
      return Column(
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
                  L10n.current.stockKlineBarCount(bars.length),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.muted,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const Center(child: AppSpinner(size: 20)),
              error: (error, _) => Center(
                child: Text(
                  L10n.current.stockKlineLoadFailed,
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
                      L10n.current.stockKlineNoData,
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
                      adjustmentEvents: adjustmentEvents,
                      height: constraints.maxHeight,
                      visibleBars: _preset?.days,
                      zoomToken: _zoomToken,
                      focusStart: _focusStart,
                      focusEnd: _focusEnd,
                      focusToken: _focusToken,
                      subchart: _subchart,
                      showMovingAverages: visibleMa.isNotEmpty,
                      maPeriods: visibleMa,
                      macdFast: settings.macdFast,
                      macdSlow: settings.macdSlow,
                      macdSignal: settings.macdSignal,
                      onWindowChanged: (start, end) {
                        if (start == _visibleStart && end == _visibleEnd) {
                          return;
                        }
                        setState(() {
                          _visibleStart = start;
                          _visibleEnd = end;
                        });
                      },
                      onZoomChanged: (_) {
                        if (_focusStart == null && _focusWeekStart == null) {
                          return;
                        }
                        setState(_clearWeekFocus);
                      },
                      onDoubleTap: _exit,
                    ),
                  ),
                );
              },
            ),
          ),
          if (showWeekly &&
              effectiveInterval == KlineInterval.day &&
              async.hasValue &&
              (async.valueOrNull?.length ?? 0) >= 10)
            Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.sm,
                right: AppSpacing.sm,
                top: AppSpacing.xs,
              ),
              child: KlineWeeklyOverview(
                dailyBars: async.valueOrNull!,
                selectedWeekStart: _focusWeekStart,
                onSelect: _selectWeek,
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
      );
    }

    Widget sidebar(double width) {
      final divider = BorderSide(color: palette.line);
      return Container(
        key: const ValueKey('klineFullscreenLeftColumn'),
        width: width,
        decoration: BoxDecoration(
          color: palette.panel,
          border: Border(right: divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: AppSpacing.tapTarget,
              padding: const EdgeInsets.only(left: AppSpacing.sm),
              decoration: BoxDecoration(border: Border(bottom: divider)),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      L10n.current.stockKlineConfigTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.section.copyWith(
                        color: palette.text,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: L10n.current.stockExitFullscreen,
                    onPressed: _exit,
                    icon: Icon(Icons.close, color: palette.muted),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                key: const ValueKey('klineFullscreenSidebarScroll'),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!_isIndexMode) ...[
                      _SettingSelect(
                        label: L10n.current.stockKlineInterval,
                        value: _interval.label,
                        onTap: _pickInterval,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                    _SettingSelect(
                      label: L10n.current.stockKlineRangeShort,
                      value: _preset?.label ?? L10n.current.stockKlineFreeZoom,
                      onTap: _pickRange,
                    ),
                    _SidebarSectionLabel(L10n.current.stockKlineSubchart),
                    _SidebarToggle(
                      label: KlineSubchart.volume.label,
                      selected: _subchart == KlineSubchart.volume,
                      onTap: () => _onSubchartTap(KlineSubchart.volume),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    _SidebarToggle(
                      label: KlineSubchart.macd.label,
                      selected: _subchart == KlineSubchart.macd,
                      onTap: () => _onSubchartTap(KlineSubchart.macd),
                      onLongPress: _editMacd,
                    ),
                    _SidebarSectionLabel(L10n.current.stockKlineMovingAverage),
                    for (final (index, period)
                        in settings.maPeriods.indexed) ...[
                      if (index > 0) const SizedBox(height: AppSpacing.xs),
                      _SidebarToggle(
                        label: 'MA$period',
                        selected: visibleMa.contains(period),
                        onTap: () => _toggleMa(period, settings.maPeriods),
                        onLongPress: () => _editMaPeriod(index),
                      ),
                    ],
                    if (!_isIndexMode) ...[
                      const SizedBox(height: AppSpacing.xs),
                      _SettingSelect(
                        label: L10n.current.stockKlineAdjust,
                        value: _adjust.label,
                        onTap: _pickAdjust,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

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
          child: LayoutBuilder(
            builder: (context, constraints) {
              final showWeekly =
                  constraints.maxHeight >= kKlineFullscreenWeeklyMinHeight;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  sidebar(klineFullscreenSidebarWidth(constraints.maxWidth)),
                  Expanded(child: chartPanel(showWeekly: showWeekly)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// 左侧配置栏的分组小标题（副图 / 均线）。
class _SidebarSectionLabel extends StatelessWidget {
  const _SidebarSectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.xs),
      child: Text(
        text,
        style: AppTextStyles.caption.copyWith(
          color: palette.muted,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// 左侧取值项（周期/范围/复权）：上方小标签 + 下方全宽取值框与展开箭头。
class _SettingSelect extends StatelessWidget {
  const _SettingSelect({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Material(
      color: Colors.transparent,
      borderRadius: AppRadius.mdAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(color: palette.muted),
            ),
            const SizedBox(height: AppSpacing.xs),
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.xs,
                AppSpacing.xs,
                AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: palette.panel2,
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: palette.line),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        color: palette.brand,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.expand_more_rounded,
                    size: 16,
                    color: palette.muted,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 左侧配置栏开关（副图/均线）：全宽竖排，选中时主题色浅底并显示勾选；
/// [onLongPress] 用于单项指标参数配置。
class _SidebarToggle extends StatelessWidget {
  const _SidebarToggle({
    required this.label,
    required this.selected,
    required this.onTap,
    this.onLongPress,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Material(
      color: selected ? palette.brandSoft : palette.panel2,
      borderRadius: AppRadius.mdAll,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: AppRadius.mdAll,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSpacing.tapTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadius.mdAll,
            border: Border.all(
              color: selected
                  ? palette.brand.withValues(alpha: 0.45)
                  : palette.line,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 16,
                color: selected ? palette.brand : palette.muted,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label.copyWith(
                    color: selected ? palette.brand : palette.muted,
                    fontWeight: FontWeight.w600,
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
