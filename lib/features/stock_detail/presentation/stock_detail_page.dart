import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/market_indices.dart';
import '../../market/application/index_constituents_provider.dart';
import '../../../core/di/providers.dart';
import '../../../core/error/app_error.dart';
import '../../../core/models/instrument.dart';
import '../../../core/models/kline.dart';
import '../../../core/models/quote.dart';
import '../../../core/models/valuation.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/numeric.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/state_views.dart';
import '../../news/presentation/stock_news_page.dart';
import '../../watchlist/presentation/widgets/watchlist_toggle_button.dart';
import '../application/stock_detail_provider.dart';
import 'widgets/kline_chart.dart';

/// 价格主视觉字号。设计稿把它单列为 34，其余字号仍走 textTheme，避免样式四处散落。
const double _priceFontSize = 34;

/// 个股详情页：行情/盘口 + 估值 + 最近日 K。
AssetType _assetTypeOf(Instrument? instrument, String thscode) {
  if (instrument != null) {
    return instrument.assetType;
  }
  return isMarketIndexCode(thscode) ? AssetType.marketIndex : AssetType.unknown;
}

class StockDetailPage extends ConsumerWidget {
  const StockDetailPage({super.key, required this.thscode});

  final String thscode;

  /// 手动刷新：估值与日K各自独立失效，主行情结果直接 await，供 ErrorView 重试复用。
  Future<void> _reload(WidgetRef ref) async {
    ref.invalidate(stockValuationProvider(thscode));
    // 失效整个 family：周期/复权组合都拿新数据，不必逐个枚举。
    ref.invalidate(stockKlineBarsProvider);
    ref.invalidate(stockRecentKlinesProvider);
    try {
      ref.invalidate(stockDetailProvider(thscode));
      await ref.read(stockDetailProvider(thscode).future);
    } on Object catch (_) {
      // 错误已被 StockDetail.error 折叠展示，这里只负责不让 Future 抛到点击回调里。
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(stockDetailProvider(thscode));
    // 估值是增强信息：加载中/失败都静默隐藏，不影响主盘面。
    final valuation = ref.watch(stockValuationProvider(thscode)).valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(state.valueOrNull?.displayName ?? thscode),
        actions: [
          IconButton(
            tooltip: '刷新',
            onPressed: () => _reload(ref),
            icon: const Icon(Icons.refresh_rounded, size: AppSpacing.xl),
          ),
          // 契约来自 watchlist 特性（并行开发中），这里只负责挂载，不处理其内部状态。
          WatchlistToggleButton(
            thscode: thscode,
            name: state.valueOrNull?.displayName,
            compact: true,
            assetType: _assetTypeOf(state.valueOrNull?.instrument, thscode),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: AnimatedSwitcher(
        duration: AppMotion.standard,
        child: KeyedSubtree(
          key: ValueKey<String>(
            'detail-${state.isLoading ? 'loading' : (state.hasError ? 'error' : 'data')}',
          ),
          child: state.when(
            loading: () => const SkeletonDetail(),
            error: (error, _) => ErrorView(
              error: error is AppException ? error.error : const UnknownError(),
              onRetry: () => _reload(ref),
              onOpenSettings: () => context.push('/settings/token'),
            ),
            data: (detail) => ListView(
              padding: const EdgeInsets.all(AppSpacing.page),
              children: [
                if (detail.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: StaleNotice(
                      error: detail.error!,
                      onRetry: () => _reload(ref),
                    ),
                  ),
                _HeaderCard(detail: detail),
                const SizedBox(height: AppSpacing.md),
                _AreaCard(quote: detail.quote),
                if (valuation != null && valuation.hasAnyMetric) ...[
                  const SizedBox(height: AppSpacing.md),
                  _ValuationCard(valuation: valuation),
                ],
                if (detail.instrument?.assetType == AssetType.marketIndex ||
                    isMarketIndexCode(thscode)) ...[
                  const SizedBox(height: AppSpacing.md),
                  _ConstituentsCard(thscode: thscode),
                ],
                if (detail.instrument?.assetType != AssetType.marketIndex &&
                    !isMarketIndexCode(thscode)) ...[
                  const SizedBox(height: AppSpacing.md),
                  _FinancialsSection(thscode: thscode),
                  const SizedBox(height: AppSpacing.md),
                  StockNewsSection(thscode: thscode),
                ],
                const SizedBox(height: AppSpacing.md),
                _KlineChartSection(
                  thscode: thscode,
                  // 指数不展示周期/复权选择器；代码本身也要能兜底判断。
                  isIndex:
                      detail.instrument?.assetType == AssetType.marketIndex ||
                      isMarketIndexCode(thscode),
                ),
                const SizedBox(height: AppSpacing.md),
                _RecentKlineSection(thscode: thscode),
                if (detail.instrument == null) ...[
                  const SizedBox(height: AppSpacing.md),
                  _HintCard(message: '未匹配到名称，可能是代码有误，或搜索接口暂时不可用。'),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.detail});

  final StockDetail detail;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final quote = detail.quote;
    final color = palette.riseFall(quote?.priceChange);
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  detail.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleLarge?.copyWith(
                    color: palette.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                detail.thscode,
                style: textTheme.bodySmall?.copyWith(color: palette.muted),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            Fmt.price(quote?.lastPrice),
            style: tabular(
              TextStyle(
                fontSize: _priceFontSize,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ChangeBadge(
            change: quote?.priceChange,
            pct: quote?.priceChangeRatioPct,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            // freshness 会区分「刚刚 / x 分钟前 / x 小时前 / x 天前」，比绝对时间更直观。
            Fmt.freshness(quote?.asOf),
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
        ],
      ),
    );
  }
}

class _AreaCard extends StatelessWidget {
  const _AreaCard({required this.quote});

  final Quote? quote;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: '盘口',
      child: Column(
        children: [
          InfoRow(label: '今开', value: Fmt.price(quote?.openPrice)),
          InfoRow(label: '最高', value: Fmt.price(quote?.highPrice)),
          InfoRow(label: '最低', value: Fmt.price(quote?.lowPrice)),
          InfoRow(label: '昨收', value: Fmt.price(quote?.prevPrice)),
          InfoRow(label: '成交量', value: Fmt.compact(quote?.volume)),
          InfoRow(label: '成交额', value: Fmt.amount(quote?.turnover)),
        ],
      ),
    );
  }
}

class _ValuationCard extends StatelessWidget {
  const _ValuationCard({required this.valuation});

  final Valuation valuation;

  /// 估值倍率保留两位小数；缺失值不补 0，避免把「未知」误读成「0 倍」。
  static String _ratio(double? value) =>
      value == null ? '--' : value.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: '估值',
      child: Column(
        children: [
          InfoRow(label: '市盈率(TTM)', value: _ratio(valuation.peTtm)),
          InfoRow(label: '市盈率(MRQ)', value: _ratio(valuation.peMrq)),
          InfoRow(label: '市净率(MRQ)', value: _ratio(valuation.pbMrq)),
          InfoRow(label: '市销率(TTM)', value: _ratio(valuation.psTtm)),
          InfoRow(label: '市现率(TTM)', value: _ratio(valuation.pcfTtm)),
        ],
      ),
    );
  }
}

/// K 线区块：周期（日/周/月）与复权（前/无/后）可切换。
///
/// 单标的接口只有日 K，周/月由仓库层改走批量接口兜底（`docs/api-contract.md` §3.3），
/// 因此这里只需改查询参数，UI 不感知接口差异。
/// 指数详情页的「成分股」入口：拉一次数量，点进去看全量列表。
class _ConstituentsCard extends ConsumerWidget {
  const _ConstituentsCard({required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(indexConstituentsProvider(thscode));
    final count = async.valueOrNull?.length;
    return SectionCard(
      title: '成分股',
      child: Row(
        children: [
          Expanded(
            child: Text(
              async.isLoading
                  ? '正在获取成分股…'
                  : count == null
                  ? '成分股暂时获取失败，可稍后重试'
                  : '共 $count 只成分股，点击查看并搜索',
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          TextButton(
            onPressed: count == null
                ? null
                : () => context.push('/index/$thscode/constituents'),
            child: const Text('查看全部'),
          ),
        ],
      ),
    );
  }
}

class _FinancialsSection extends ConsumerWidget {
  const _FinancialsSection({required this.thscode});

  final String thscode;

  /// 展示的指标：营收/净利同比、ROE、毛利率、净利率、资产负债率。
  static const List<({String label, String indexId})> _metrics = [
    (label: '营收同比', indexId: 'calculate_operating_income_yoy_growth_ratio'),
    (
      label: '净利同比',
      indexId: 'calculate_parent_holder_net_profit_yoy_growth_ratio',
    ),
    (label: '加权 ROE', indexId: 'index_weighted_avg_roe'),
    (label: '毛利率', indexId: 'sale_gross_margin'),
    (label: '净利率', indexId: 'sale_net_interest_ratio'),
    (label: '资产负债率', indexId: 'assets_debt_ratio'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(stockFinancialsProvider(thscode));
    final snapshot = async.valueOrNull;
    if (snapshot == null) {
      return async.isLoading
          ? const SectionCard(
              title: '财务指标',
              child: SizedBox(
                height: 48,
                child: Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
            )
          : const SizedBox.shrink();
    }
    return SectionCard(
      title: '财务指标 · ${snapshot.reportLabel}',
      child: Column(
        children: [
          for (final metric in _metrics)
            InfoRow(
              label: metric.label,
              value: _format(snapshot.value(metric.indexId)),
            ),
        ],
      ),
    );
  }

  static String _format(double? value) =>
      value == null ? '--' : '${value.toStringAsFixed(2)}%';
}

class _KlineChartSection extends ConsumerStatefulWidget {
  const _KlineChartSection({required this.thscode, required this.isIndex});

  /// 指数只有日 K、没有复权概念：整个筛选栏都不展示。
  final bool isIndex;

  final String thscode;

  @override
  ConsumerState<_KlineChartSection> createState() => _KlineChartSectionState();
}

class _KlineChartSectionState extends ConsumerState<_KlineChartSection> {
  KlineInterval _interval = KlineInterval.day;
  AdjustType _adjust = AdjustType.forward;

  /// 上一次成功渲染的 K 线，用于刷新/切换时「保旧图」而不是闪一下骨架。
  List<Quote>? _lastBars;
  KlineQuery? _lastQuery;

  /// 滑到最早一根后继续右拖时，向更早区间补的数据（升序，拼在查询结果前面）。
  List<Quote> _olderBars = const [];
  bool _loadingOlder = false;
  bool _reachedFloor = false;

  /// 每页回看的自然日跨度，与 provider 首屏窗口一致。
  static const int _pagingDays = 240;

  void _resetPaging() {
    _olderBars = const [];
    _loadingOlder = false;
    _reachedFloor = false;
  }

  @override
  void didUpdateWidget(covariant _KlineChartSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.thscode != widget.thscode) {
      _resetPaging();
    }
  }

  Future<void> _loadEarlier(
    List<Quote> current,
    KlineInterval interval,
    AdjustType adjust,
  ) async {
    if (_loadingOlder || _reachedFloor || current.isEmpty) {
      return;
    }
    final earliest = current.first.timestamp;
    if (earliest == null) {
      return;
    }
    setState(() => _loadingOlder = true);
    try {
      final end = DateTime.fromMillisecondsSinceEpoch(earliest)
          .subtract(const Duration(days: 1));
      final result = await ref
          .read(quoteRepositoryProvider)
          .loadHistory(
            widget.thscode,
            start: end.subtract(const Duration(days: _pagingDays)),
            end: end,
            ttl: AppConfig.klineTtl,
            interval: interval,
            adjust: adjust,
            isIndex: widget.isIndex,
          );
      final known = current.map((bar) => bar.timestamp).toSet();
      final fresh =
          result.quotes
              .where(
                (bar) =>
                    bar.timestamp != null && !known.contains(bar.timestamp),
              )
              .toList()
            ..sort((a, b) => a.timestamp!.compareTo(b.timestamp!));
      if (!mounted) {
        return;
      }
      setState(() {
        if (fresh.isEmpty) {
          _reachedFloor = true;
        } else {
          _olderBars = [...fresh, ..._olderBars];
          // 服务端历史一般按页返回，明显不足一页时视为已到最早。
          if (fresh.length < 40) {
            _reachedFloor = true;
          }
        }
      });
    } catch (_) {
      // 静默失败：保留当前视窗，继续右拖会重试。
    } finally {
      if (mounted) {
        setState(() => _loadingOlder = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    // 指数强制日 K · 不复权：provider 会兜底，这里保证 key 与请求一致。
    final interval = widget.isIndex ? KlineInterval.day : _interval;
    final adjust = widget.isIndex ? AdjustType.none : _adjust;
    final query = (thscode: widget.thscode, interval: interval, adjust: adjust);
    final async = ref.watch(stockKlineBarsProvider(query));
    final bars = async.valueOrNull;
    if (bars != null) {
      _lastBars = bars;
      _lastQuery = query;
    }
    final allBars = <Quote>[..._olderBars, ...?bars]
      ..sort((a, b) => (a.timestamp ?? 0).compareTo(b.timestamp ?? 0));
    // 只有同一组筛选条件重新加载时才保留旧图（下拉/自动刷新）；
    // 切周期/复权展示旧周期数据会误导，交给 AnimatedSwitcher 淡入新结果。
    final holdingOldChart =
        async.isLoading &&
        _lastBars != null &&
        _lastBars!.length >= 2 &&
        _lastQuery == query;
    return SectionCard(
      title: widget.isIndex ? '日K' : '${_interval.label} · ${_adjust.label}',
      trailing: Text(
        '共 ${allBars.length} 根',
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: palette.muted),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!widget.isIndex) ...[
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final value in KlineInterval.values)
                        _FilterChip(
                          label: value.label,
                          selected: value == _interval,
                          onTap: () => setState(() {
                            _interval = value;
                            _resetPaging();
                          }),
                        ),
                    ],
                  ),
                ),
                _AdjustDropdown(
                  value: _adjust,
                  onChanged: (value) => setState(() {
                    _adjust = value;
                    _resetPaging();
                  }),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AnimatedSwitcher(
            duration: AppMotion.standard,
            child: KeyedSubtree(
              // 加载态与带数据的图共用 key 会跳过一次过渡，这里分开。
              key: ValueKey<String>(
                '${query.interval.name}-${query.adjust.name}-${async.isLoading ? 'loading' : 'content'}',
              ),
              child: holdingOldChart
                  ? SizedBox(
                      height: 260,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Opacity(
                            opacity: 0.45,
                            child: PannableKlineChart(bars: _lastBars!),
                          ),
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ],
                      ),
                    )
                  : async.when(
                      loading: () => const SizedBox(
                        height: 260,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (error, _) => EmptyView(
                        title: 'K 线加载失败',
                        message: error is AppException
                            ? error.error.userMessage
                            : '请稍后重试',
                      ),
                      data: (bars) => bars.length < 2
                          ? EmptyView(
                              title: '暂无 K 线数据',
                              message: '${_interval.label}在近 240 天内没有可用行情',
                            )
                          : PannableKlineChart(
                              bars: allBars,
                              loadingEarlier: _loadingOlder,
                              onLoadEarlier: () =>
                                  _loadEarlier(allBars, interval, adjust),
                            ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 小型筛选 chip：比 ChoiceChip 更紧凑，三组并排也不换行。
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillAll,
      child: AnimatedContainer(
        duration: AppMotion.short,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 5,
        ),
        decoration: BoxDecoration(
          color: selected ? palette.brandSoft : palette.panel2,
          borderRadius: AppRadius.pillAll,
          border: Border.all(
            color: selected ? palette.brand : palette.line,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            height: 1.2,
            color: selected ? palette.brand : palette.textSecondary,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

class _AdjustDropdown extends StatelessWidget {
  const _AdjustDropdown({required this.value, required this.onChanged});

  final AdjustType value;
  final ValueChanged<AdjustType> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return DropdownButtonHideUnderline(
      child: DropdownButton<AdjustType>(
        value: value,
        isDense: true,
        borderRadius: AppRadius.smAll,
        icon: Icon(Icons.expand_more_rounded, size: 18, color: palette.muted),
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: palette.text),
        dropdownColor: palette.panel,
        items: <DropdownMenuItem<AdjustType>>[
          for (final item in AdjustType.values)
            DropdownMenuItem<AdjustType>(value: item, child: Text(item.label)),
        ],
        onChanged: (next) {
          if (next != null) {
            onChanged(next);
          }
        },
      ),
    );
  }
}

class _RecentKlineSection extends ConsumerWidget {
  const _RecentKlineSection({required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final async = ref.watch(stockRecentKlinesProvider(thscode));
    return SectionCard(
      title: '最近日 K',
      trailing: Text(
        '近 5 个交易日',
        style: textTheme.bodySmall?.copyWith(color: palette.muted),
      ),
      child: async.when(
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
          child: Center(child: CircularProgressIndicator()),
        ),
        // 日K是辅助信息，失败只在区块内提示，不升级为整页错误。
        error: (error, _) => EmptyView(
          title: '日K加载失败',
          message: error is AppException ? error.error.userMessage : '请稍后重试',
        ),
        data: (bars) => bars.isEmpty
            ? const EmptyView(title: '暂无日K数据', message: '该区间没有可用的历史行情')
            : Column(
                children: [
                  const _KlineHeaderRow(),
                  for (final bar in bars.reversed) _KlineRow(bar: bar),
                ],
              ),
      ),
    );
  }
}

class _KlineHeaderRow extends StatelessWidget {
  const _KlineHeaderRow();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: palette.muted);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text('日期', style: style)),
          Expanded(
            flex: 3,
            child: Text('收盘', style: style, textAlign: TextAlign.right),
          ),
          Expanded(
            flex: 4,
            child: Text('涨跌', style: style, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}

class _KlineRow extends StatelessWidget {
  const _KlineRow({required this.bar});

  final RecentKline bar;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final close = bar.bar.lastPrice;
    final prevClose = bar.prevClose;
    final change = (close == null || prevClose == null)
        ? null
        : close - prevClose;
    final pct = (change == null || prevClose == null || prevClose == 0)
        ? null
        : change / prevClose * 100;
    final color = palette.riseFall(change);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              Fmt.date(bar.bar.asOf),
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

class _HintCard extends StatelessWidget {
  const _HintCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return SectionCard(
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: palette.textSecondary),
      ),
    );
  }
}
