import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/market_clock.dart';
import '../../../core/config/market_indices.dart';
import '../../market/application/dragon_tiger_detail_providers.dart';
import '../../market/application/index_constituents_provider.dart';
import '../../market/application/special_data_providers.dart';
import '../../../core/error/app_error.dart';
import '../../../core/models/instrument.dart';
import '../../../core/config/app_config.dart';
import '../../../core/di/providers.dart';
import '../../../core/models/kline.dart';
import '../../../core/models/quote.dart';
import '../../../core/models/special_market.dart';
import '../../../core/models/valuation.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/app_tab_bar.dart';
import '../../../shared/widgets/auto_refresh.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/numeric.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/option_sheet.dart';
import '../../../shared/widgets/state_views.dart';
import '../../news/presentation/stock_news_page.dart';
import 'widgets/stock_notices_section.dart';
import '../../watchlist/presentation/widgets/watchlist_toggle_button.dart';
import '../application/stock_detail_provider.dart';
import 'stock_special_sections.dart';
import 'widgets/kline_chart.dart';
import 'widgets/kline_weekly_overview.dart';
import 'widgets/kline_compare_chart.dart';
import 'widgets/kline_indicator_sheet.dart';
import 'widgets/kline_benchmark_sheet.dart';
import '../application/kline_indicator_prefs.dart';
import '../application/kline_compare_prefs.dart';
import 'kline_fullscreen_page.dart';
import '../../../shared/widgets/max_content_width.dart';
import '../../../shared/share/capture_share.dart';
import '../../../shared/share/share_sheet.dart';
import '../../../shared/share/share_summary.dart';
import '../../../shared/widgets/top_toast.dart';

/// 价格主视觉字号。设计稿把它单列为 34，其余字号仍走 textTheme，避免样式四处散落。
const double _priceFontSize = 34;

/// 财务指标分组标题的左侧品牌色竖条（与 14 号分组字高对齐）。
const double _groupBarWidth = 3;
const double _groupBarHeight = 14;

/// 个股详情页：行情/盘口 + 估值 + 最近日 K。
AssetType _assetTypeOf(Instrument? instrument, String thscode) {
  if (instrument != null) {
    return instrument.assetType;
  }
  return isMarketIndexCode(thscode) ? AssetType.marketIndex : AssetType.unknown;
}

/// 龙虎榜与热榜只覆盖 A 股：指数、基金、期货、外汇不渲染这两个区块。
bool _isAShareCode(
  AssetType assetType,
  String thscode, {
  required bool isIndex,
}) {
  if (isIndex) {
    return false;
  }
  if (assetType == AssetType.stock) {
    return true;
  }
  if (assetType != AssetType.unknown) {
    return false;
  }
  // 类型未知时按代码后缀兜底（搜索接口偶尔拿不到标的档案）。
  final code = thscode.trim().toUpperCase();
  return code.endsWith('.SH') || code.endsWith('.SZ') || code.endsWith('.BJ');
}

class StockDetailPage extends ConsumerStatefulWidget {
  const StockDetailPage({super.key, required this.thscode, this.clock});

  final String thscode;

  /// 测试注入的时间源；生产用系统时间。
  final DateTime Function()? clock;

  @override
  ConsumerState<StockDetailPage> createState() => _StockDetailPageState();
}

class _StockDetailPageState extends ConsumerState<StockDetailPage>
    with AutoRefreshMixin<StockDetailPage> {
  String get thscode => widget.thscode;
  final GlobalKey _shareShotKey = GlobalKey();

  Future<void> _openShare(StockDetail? detail) async {
    final current =
        detail ?? ref.read(stockDetailProvider(thscode)).valueOrNull;
    if (current == null) {
      showAppNotice(context, '行情加载中，请稍后重试', success: false);
      return;
    }
    final instrument = current.instrument;
    final isIndex =
        instrument?.assetType == AssetType.marketIndex ||
        isMarketIndexCode(thscode);
    final summary = stockShareSummary(
      name: current.displayName,
      code: current.thscode,
      quote: current.quote,
      asOf: current.asOf,
      isIndex: isIndex,
    );
    await showShareSheet(
      context: context,
      summary: summary,
      label: '行情摘要',
      onSaveScreenshot: () => saveWidgetScreenshot(
        _shareShotKey,
        fileBase:
            'fenmark_${current.thscode}_${current.displayName}_'
            '${DateTime.now().millisecondsSinceEpoch}',
      ),
    );
  }

  @override
  DateTime get autoRefreshNow => widget.clock?.call() ?? DateTime.now();

  @override
  Future<void> onAutoRefresh() async {
    await ref.read(stockDetailProvider(thscode).notifier).refreshQuotes();
  }

  /// 手动刷新：估值与日K各自独立失效，主行情结果直接 await，供 ErrorView 重试复用。
  Future<void> _reload() async {
    ref.invalidate(stockValuationProvider(thscode));
    // 失效整个 family：周期/复权组合都拿新数据，不必逐个枚举。
    ref.invalidate(stockKlineBarsProvider);
    ref.invalidate(stockRecentKlinesProvider);
    // 龙虎榜/热榜走势同属「当日数据」，手动刷新时一并取新。
    ref.invalidate(dragonTigerInstitutionProvider);
    ref.invalidate(hotStockRankTrendProvider);
    // 集合竞价与当日异动解读同理：整族失效，避免逐个代码枚举。
    ref.invalidate(auctionSnapshotProvider);
    ref.invalidate(anomalyAnalysisStockProvider);
    try {
      ref.invalidate(stockDetailProvider(thscode));
      await ref.read(stockDetailProvider(thscode).future);
    } on Object catch (_) {
      // 错误已被 StockDetail.error 折叠展示，这里只负责不让 Future 抛到点击回调里。
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(stockDetailProvider(thscode));
    // 估值是增强信息：加载中/失败都静默隐藏，不影响主盘面。
    final valuation = ref.watch(stockValuationProvider(thscode)).valueOrNull;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(state.valueOrNull?.displayName ?? thscode),
        actions: [
          IconButton(
            tooltip: '分享',
            onPressed: () => _openShare(state.valueOrNull),
            icon: const Icon(Icons.share_rounded, size: AppSpacing.xl),
          ),
          IconButton(
            tooltip: '刷新',
            onPressed: _reload,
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
      body: MaxContentWidth(
        child: AnimatedSwitcher(
          duration: AppMotion.standard,
          child: KeyedSubtree(
            key: ValueKey<String>(
              'detail-${state.isLoading ? 'loading' : (state.hasError ? 'error' : 'data')}',
            ),
            child: state.when(
              loading: () => const SkeletonDetail(),
              error: (error, _) => ErrorView(
                error: error is AppException
                    ? error.error
                    : const UnknownError(),
                onRetry: _reload,
                onOpenSettings: () => context.push('/settings/token'),
              ),
              data: (detail) => _buildBody(context, ref, detail, valuation),
            ),
          ),
        ),
      ),
    );
  }

  /// 指数：单列滚动（盘口 → 成分股 → K 线）；A 股：行情 / 基本面 两个 Tab。
  Widget _buildBody(
    BuildContext context,
    WidgetRef ref,
    StockDetail detail,
    Valuation? valuation,
  ) {
    final instrument = detail.instrument;
    final isIndex =
        instrument?.assetType == AssetType.marketIndex ||
        isMarketIndexCode(thscode);
    final isAShare = _isAShareCode(
      _assetTypeOf(instrument, thscode),
      thscode,
      isIndex: isIndex,
    );
    final error = detail.error;

    if (isIndex) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: StaleNotice(error: error, onRetry: _reload),
            ),
          RepaintBoundary(
            key: _shareShotKey,
            child: _HeaderCard(detail: detail, isIndex: isIndex),
          ),
          const SizedBox(height: AppSpacing.md),
          _AreaCard(quote: detail.quote),
          const SizedBox(height: AppSpacing.md),
          _KlineChartSection(
            thscode: thscode,
            isIndex: true,
            name: detail.displayName,
            compact: true,
          ),
          const SizedBox(height: AppSpacing.md),
          _RecentKlineSection(thscode: thscode),
          const SizedBox(height: AppSpacing.md),
          // 先看走势与最近日 K，再看成分股构成的「板块」。
          _ConstituentsCard(thscode: thscode),
        ],
      );
    }

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.page,
              AppSpacing.page,
              AppSpacing.sm,
            ),
            child: Column(
              children: [
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: StaleNotice(error: error, onRetry: _reload),
                  ),
                RepaintBoundary(
                  key: _shareShotKey,
                  child: _HeaderCard(detail: detail, isIndex: isIndex),
                ),
              ],
            ),
          ),
          const AppTabBar(labels: ['行情', '资讯', '基本面']),
          Expanded(
            // 行情页内 K 线要吃掉水平拖动（平移图），与 TabBarView 的左右翻页
            // 手势冲突；这里关闭页面横滑，切 Tab 走点击。
            child: TabBarView(
              physics: const NeverScrollableScrollPhysics(),
              children: [
                ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.md,
                    AppSpacing.page,
                    AppSpacing.page,
                  ),
                  children: [
                    _AreaCard(quote: detail.quote),
                    // 集合竞价看当次开盘前的价与额；非 A 股没有该数据。
                    if (isAShare) StockAuctionSection(thscode: thscode),
                    const SizedBox(height: AppSpacing.md),
                    _KlineChartSection(
                      thscode: thscode,
                      isIndex: false,
                      name: detail.displayName,
                      compact: true,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _RecentKlineSection(thscode: thscode),
                    // 龙虎榜机构与热榜排名是 A 股独有的资金/人气视角。
                    // 三个次要区块在详情页默认折叠，点击标题行展开。
                    if (isAShare) ...[
                      StockHotRankTrendSection(
                        thscode: thscode,
                        collapsible: true,
                      ),
                      StockInstitutionSection(
                        thscode: thscode,
                        name: instrument?.name ?? '',
                        collapsible: true,
                      ),
                      StockAnomalySection(thscode: thscode, collapsible: true),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    // 板块与新闻放在 K 线之后：先看价格走势，再看归属与消息。
                    _SectorLinksCard(thscode: thscode),
                    if (instrument == null) ...[
                      const SizedBox(height: AppSpacing.md),
                      InfoBanner(message: '未匹配到名称，可能是代码有误，或搜索接口暂时不可用。'),
                    ],
                  ],
                ),
                ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.md,
                    AppSpacing.page,
                    AppSpacing.page,
                  ),
                  children: [
                    StockNewsSection(thscode: thscode),
                    const SizedBox(height: AppSpacing.md),
                    StockNoticesSection(thscode: thscode),
                    const SizedBox(height: AppSpacing.md),
                    const InfoBanner(message: '公告与新闻来自公开接口；解读仅供参考。'),
                  ],
                ),
                ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.md,
                    AppSpacing.page,
                    AppSpacing.page,
                  ),
                  children: [
                    _ProfileCard(thscode: thscode, instrument: instrument),
                    const SizedBox(height: AppSpacing.md),
                    if (valuation != null && valuation.hasAnyMetric)
                      _ValuationCard(valuation: valuation)
                    else
                      const InfoBanner(message: '估值数据暂不可用，稍后下拉刷新重试。'),
                    const SizedBox(height: AppSpacing.md),
                    _FinancialsSection(thscode: thscode),
                    const SizedBox(height: AppSpacing.md),
                    _AdjustmentEventsSection(thscode: thscode),
                    const SizedBox(height: AppSpacing.md),
                    const InfoBanner(
                      message: '概览与财务数据来自公开接口；缺失项显示「--」，不代表为 0。',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 公司概览：代码表/检索接口能拿到的静态信息 + 名称，不额外发请求。
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.thscode, this.instrument});

  final String thscode;
  final Instrument? instrument;

  String get _typeLabel {
    final type = instrument?.assetType;
    if (type == null) {
      return 'A 股';
    }
    return type.label;
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: '公司概览',
      child: Column(
        children: [
          InfoRow(label: '名称', value: instrument?.name ?? '--'),
          InfoRow(label: '代码', value: instrument?.ticker ?? thscode),
          InfoRow(label: '交易所', value: Fmt.exchange(instrument?.exchange)),
          InfoRow(label: '类型', value: _typeLabel),
          InfoRow(label: '币种', value: instrument?.currency ?? 'CNY'),
          InfoRow(label: '上市日期', value: instrument?.listDate ?? '--'),
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.detail, this.isIndex = false});

  final StockDetail detail;
  final bool isIndex;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final quote = detail.quote;
    final color = palette.riseFall(quote?.priceChange);
    return SectionCard(
      // 价格区信息密度高，上下留白略小于默认值，避免整卡显得松散。
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // 价格与涨跌幅紧邻左对齐（与基金详情一致），超长时等比缩小。
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    Fmt.price(quote?.lastPrice),
                    maxLines: 1,
                    style: tabular(
                      TextStyle(
                        fontSize: _priceFontSize,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              // 与 34 号主价同一行，底对齐后视觉重量相近。
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: ChangeBadge(
                  change: quote?.priceChange,
                  pct: quote?.priceChangeRatioPct,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            // freshness 会区分「刚刚 / x 分钟前 / x 小时前 / x 天前」，比绝对时间更直观。
            Fmt.freshness(quote?.asOf),
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
          if (isIndex && MarketClock.status() != MarketStatus.trading) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              // 指数快照的 timestamp 是服务器当前时间，价格却是最近交易日收盘，
              // 盘前/收盘后/休市时不标注会让人误以为是实时价。
              switch (MarketClock.status()) {
                MarketStatus.holiday => '休市 · 指数行情为最近交易日收盘',
                _ => '最近交易日收盘 · 指数行情可能延迟 1 个交易日',
              },
              style: textTheme.labelSmall?.copyWith(color: palette.muted),
            ),
          ],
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

/// 个股所属板块：行业 / 地域 / 概念（最多 6 个）快速跳转对应指数详情。
///
/// 数据一次请求（`ths-index-list-by-stock`）；同为 24 条时 `tszs`（规模指数）
/// 不属于「板块」语义，不在这里刷屏。
class _SectorLinksCard extends ConsumerWidget {
  const _SectorLinksCard({required this.thscode});

  final String thscode;

  /// 概念板块太多，只展示前几个常用入口。
  static const int _maxConcepts = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(stockIndexRefsProvider(thscode));
    final refs = async.valueOrNull;
    if (refs == null || refs.isEmpty) {
      return const SizedBox.shrink();
    }
    final industry = refs.where((item) => item.type == 'industry').toList();
    final region = refs.where((item) => item.type == 'region').toList();
    final concepts = refs
        .where((item) => item.type == 'cn_concept')
        .take(_maxConcepts)
        .toList();
    final visible = [...industry, ...region, ...concepts];
    if (visible.isEmpty) {
      return const SizedBox.shrink();
    }
    return SectionCard(
      title: '所属板块',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final item in visible)
                AppFilterChip(
                  label: '${item.typeLabel} · ${item.name}',
                  selected: false,
                  onTap: () => context.push('/stock/${item.thscode}'),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '点击查看对应指数行情；数据来自同花顺指数成分接口。',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppPalette.of(context).muted),
          ),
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
          SectionActionButton(
            label: '查看全部',
            onPressed: count == null
                ? null
                : () => context.push('/index/$thscode/constituents'),
          ),
        ],
      ),
    );
  }
}

class _FinancialsSection extends ConsumerWidget {
  const _FinancialsSection({required this.thscode});

  final String thscode;

  /// 能力分组的中文名（接口 `ability` 字段）。
  static const Map<String, String> _abilityLabels = {
    'growth': '成长性',
    'profitability': '盈利能力',
    'solvency': '偿债能力',
    'operation': '营运能力',
    'cash-flow': '现金流',
  };

  /// 指标中文名与单位；`percent=false` 按比率展示，不加 %。
  static const Map<String, ({String label, bool percent})> _labels = {
    'calculate_operating_income_yoy_growth_ratio': (
      label: '营收同比',
      percent: true,
    ),
    'calculate_operating_profit_yoy_growth_ratio': (
      label: '营业利润同比',
      percent: true,
    ),
    'total_assets_growth_ratio': (label: '总资产增速', percent: true),
    'calculate_parent_holder_net_profit_yoy_growth_ratio': (
      label: '归母净利同比',
      percent: true,
    ),
    'total_assets_net_ratio': (label: '总资产净利率', percent: true),
    'index_deduct_weighted_avg_roe': (label: '扣非加权 ROE', percent: true),
    'sale_gross_margin': (label: '毛利率', percent: true),
    'sale_net_interest_ratio': (label: '净利率', percent: true),
    'index_weighted_avg_roe': (label: '加权 ROE', percent: true),
    'current_ratio': (label: '流动比率', percent: false),
    'cash_ratio': (label: '现金比率', percent: true),
    'quick_ratio': (label: '速动比率', percent: false),
    'earned_interest_multiple': (label: '已获利息倍数', percent: false),
    'assets_debt_ratio': (label: '资产负债率', percent: true),
    'total_assets_turnover_ratio': (label: '总资产周转率', percent: false),
    'inventory_turnover_ratio': (label: '存货周转率', percent: false),
    'long_term_debt_equity_ratio': (label: '长期负债权益比', percent: false),
    'current_assets_turnover_ratio': (label: '流动资产周转率', percent: false),
    'receive_account_turnover_ratio': (label: '应收账款周转率', percent: false),
    'net_profit_cash_content': (label: '净利润现金含量', percent: true),
    'cash_operating_index': (label: '现金营运指数', percent: false),
    'operating_cash_flow_net_divide_income': (label: '经营现金流/营收', percent: true),
    'cash_meet_invest_ratio': (label: '现金满足投资比', percent: false),
  };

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
                child: Center(child: AppSpinner(size: 18)),
              ),
            )
          : const SizedBox.shrink();
    }
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SectionCard(
      title: '财务指标 · ${snapshot.reportLabel}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final group in snapshot.groups)
            if (group.metrics.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.md,
                  bottom: AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    Container(
                      width: _groupBarWidth,
                      height: _groupBarHeight,
                      decoration: BoxDecoration(
                        color: palette.brand,
                        borderRadius: BorderRadius.circular(_groupBarWidth / 2),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      _abilityLabels[group.ability] ?? group.ability,
                      style: textTheme.titleSmall?.copyWith(
                        color: palette.text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              for (final metric in group.metrics)
                InfoRow(
                  label: _labels[metric.indexId]?.label ?? metric.indexId,
                  value: _format(metric.indexId, metric.value),
                ),
            ],
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => context.push('/stock/$thscode/financials'),
              icon: const Icon(Icons.receipt_long_rounded, size: 16),
              label: const Text('查看完整报表'),
            ),
          ),
        ],
      ),
    );
  }

  static String _format(String indexId, double? value) {
    if (value == null) {
      return '--';
    }
    final percent = _labels[indexId]?.percent ?? true;
    return percent ? '${value.toStringAsFixed(2)}%' : value.toStringAsFixed(2);
  }
}

class _KlineChartSection extends ConsumerStatefulWidget {
  const _KlineChartSection({
    required this.thscode,
    required this.isIndex,
    required this.name,
    this.compact = false,
  });

  /// 指数只有日 K、没有复权概念：整个筛选栏都不展示。
  final bool isIndex;

  /// 列表页紧凑模式：只保留快速浏览（周期/周期范围/复权/区间预设），
  /// 图形切换、副图、内置指标、区间统计、周线概览全部收到全屏页。
  final bool compact;

  final String thscode;

  /// 个股/指数名称：趋势图图例用真实名称，不再写「本股」。
  final String name;

  @override
  ConsumerState<_KlineChartSection> createState() => _KlineChartSectionState();
}

/// K 线展示形态：单图（蜡烛）/ 对比图（个股与三条基准的折线叠加）。
enum KlineViewMode {
  candle('蜡烛图'),
  compare('趋势图');

  const KlineViewMode(this.label);

  final String label;
}

/// 续拉一页的自然日跨度：日 K 一页 1 年、周 K 3 年、月 K 10 年。
int klinePagingDays(KlineInterval interval) => switch (interval) {
  KlineInterval.day => 366,
  KlineInterval.week => 1096,
  KlineInterval.month => 3650,
};

class _KlineChartSectionState extends ConsumerState<_KlineChartSection> {
  KlineInterval _interval = KlineInterval.day;

  /// 列表页固定前复权（复权切换只在全屏页提供）。
  final AdjustType _adjust = AdjustType.forward;

  /// 蜡烛图 / 趋势图。
  KlineViewMode _viewMode = KlineViewMode.candle;

  /// 当前高亮的预设区间；用户捏合缩放后置空（视窗由图表自己维护）。
  KlineRange? _preset = KlineRange.oneMonth;

  /// 预设切换的令牌：只有它变化时图表才应用新根数，避免捏合后被刷回。
  int _zoomToken = 0;

  /// 上一次成功渲染的 K 线，用于刷新/切换时「保旧图」而不是闪一下骨架。
  List<Quote>? _lastBars;
  KlineQuery? _lastQuery;

  /// 滑到最早一根后继续右拖时，向更早区间补的数据（升序，拼在查询结果前面）。
  List<Quote> _olderBars = const [];
  bool _loadingOlder = false;
  bool _reachedFloor = false;

  /// 副图：成交量或 MACD。
  KlineSubchart _subchart = KlineSubchart.volume;

  /// 是否在蜡烛图上叠加均线（MA5/10/20/60）。
  bool _showMovingAverages = true;

  /// 图表当前视窗在整段数据里的根索引，用于区间统计。
  int? _visibleStart;
  int? _visibleEnd;
  int? _focusWeekStart;
  int? _focusEnd;
  int _focusToken = 0;

  void _resetPaging() {
    _olderBars = const [];
    _loadingOlder = false;
    _reachedFloor = false;
  }

  void _selectPreset(KlineRange value) {
    setState(() {
      _preset = value;
      _zoomToken++;
      _resetPaging();
    });
  }

  void _selectInterval(KlineInterval value) {
    setState(() {
      _interval = widget.isIndex ? KlineInterval.day : value;
      _preset = klineDefaultPreset(value);
      _zoomToken++;
      _resetPaging();
    });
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
            start: end.subtract(Duration(days: klinePagingDays(interval))),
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
          if (fresh.length < 20) {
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

  /// 预设区间对应的可见根数：按「最新一根往前 N 个自然日」数交易根。
  int _visibleForPreset(List<Quote> bars, KlineRange range) {
    if (bars.length < 2) {
      return bars.length;
    }
    final last = bars.last.timestamp;
    if (last == null) {
      return math.min(bars.length, 60);
    }
    final cutoff = last - range.days * 86400000;
    final count = bars.where((bar) => (bar.timestamp ?? 0) >= cutoff).length;
    // 至少留 2 根，否则极端停牌会退化成一根。
    return count < 2 ? 2 : math.min(count, bars.length);
  }

  /// 对比图：个股窗口 + 用户选择的基准，基准按日期对齐到个股交易日。
  Widget _buildCompareChart(
    AppPalette palette,
    List<Quote> allBars,
    int? visible,
  ) {
    final selected =
        ref.watch(klineComparePrefsProvider).valueOrNull ?? const [];
    final codesKey = selected.join(',');
    final async = selected.isEmpty
        ? const AsyncValue<Map<String, List<Quote>>>.data({})
        : ref.watch(compareBenchmarksProvider(codesKey));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppFilterChip(
              label: '对比基准',
              selected: false,
              onTap: () => showCompareBenchmarkSheet(context, ref),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        async.when(
          loading: () =>
              const SizedBox(height: kKlineChartHeight, child: LoadingView()),
          error: (error, _) => EmptyView(
            title: '对比指数加载失败',
            message: error is AppException
                ? error.error.userMessage
                : '可切回单图或稍后重试',
          ),
          data: (benchmarks) {
            if (allBars.length < 2) {
              return const EmptyView(title: '暂无对比数据', message: '窗口内没有可用行情');
            }
            final catalog = {
              for (final item in kCompareBenchmarkCatalog) item.thscode: item,
            };
            // 交给图表自己按视窗切窗口：拖动/捏合后的 tooltip 也才与横轴一致。
            var colorIndex = 0;
            return KlineCompareChart(
              height: kKlineChartHeight,
              normalizeTo100: true,
              lines: <CompareLine>[
                CompareLine(
                  label: widget.name,
                  bars: allBars,
                  color: palette.brand,
                ),
                for (final code in selected)
                  if ((benchmarks[code] ?? const <Quote>[]).isNotEmpty)
                    CompareLine(
                      label: catalog[code]?.label ?? code,
                      bars: benchmarks[code]!,
                      color:
                          palette.chartSeries[colorIndex++ %
                              palette.chartSeries.length],
                    ),
              ],
              visibleBars: visible,
              zoomToken: _zoomToken,
              onZoomChanged: (_) {
                if (!mounted || _preset == null) {
                  return;
                }
                setState(() => _preset = null);
              },
            );
          },
        ),
      ],
    );
  }

  /// 均线颜色顺序与图表叠加层一致（按周期升序取图表色板）。
  List<(int, Color)> _maLegend(AppPalette palette, List<int> periods) => [
    for (var i = 0; i < periods.length; i++)
      (periods[i], palette.chartSeries[i % palette.chartSeries.length]),
  ];

  void _openFullscreen(List<Quote> bars, KlineInterval interval) {
    if (bars.length < 2) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KlineFullscreenPage(
          thscode: widget.thscode,
          name: widget.name,
          isIndex: widget.isIndex,
          initialInterval: interval,
          initialAdjust: _adjust,
          initialBars: bars,
          subchart: _subchart,
          showMovingAverages: _showMovingAverages,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final indicatorSettings =
        ref.watch(klineIndicatorSettingsProvider).valueOrNull ??
        KlineIndicatorSettings.defaults;
    // 列表页只做日 K 快速浏览（不再提供日/周/月切换）；指数同样强制日 K。
    // provider 会兜底，这里保证 key 与请求一致。
    final interval = (widget.isIndex || widget.compact)
        ? KlineInterval.day
        : _interval;
    final adjust = widget.isIndex ? AdjustType.none : _adjust;
    final query = (thscode: widget.thscode, interval: interval, adjust: adjust);
    final async = ref.watch(stockKlineBarsProvider(query));
    // 除权除息事件与基本面「复权事件」同源；指数没有复权事件，跳过请求。
    final adjustmentEvents = widget.isIndex
        ? const <AdjustmentEvent>[]
        : ref.watch(adjustmentEventsProvider(widget.thscode)).valueOrNull ??
              const <AdjustmentEvent>[];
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
    final preset = _preset;
    final previewVisible = preset == null
        ? null
        : _visibleForPreset(allBars, preset);
    final presets = klinePresetsFor(interval);
    return SectionCard(
      title: 'K 线图',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '共 ${allBars.length} 根',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: palette.muted),
          ),
          if (widget.compact)
            IconButton(
              key: const Key('kline-fullscreen-button'),
              tooltip: '全屏分析',
              visualDensity: VisualDensity.compact,
              onPressed: allBars.length < 2
                  ? null
                  : () => _openFullscreen(allBars, interval),
              icon: const Icon(Icons.fullscreen, size: 20),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 选项优先横排（一行两个），窄屏也不降级成一行一个：
          // 周期 → 周期范围，图形 → 复权；指数只有 周期范围 → 图形。
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = AppSpacing.sm;
              final fieldWidth = (constraints.maxWidth - gap) / 2;
              final fields = <Widget>[
                if (!widget.isIndex && !widget.compact)
                  OptionField<KlineInterval>(
                    label: '周期',
                    valueLabel: _interval.label,
                    selected: _interval,
                    items: [
                      for (final value in KlineInterval.values)
                        OptionItem(value: value, label: value.label),
                    ],
                    onChanged: _selectInterval,
                  ),
                OptionField<KlineRange>(
                  label: '周期范围',
                  valueLabel: preset?.label ?? '自由缩放',
                  selected: preset,
                  items: [
                    for (final value in presets)
                      OptionItem(value: value, label: value.label),
                  ],
                  onChanged: _selectPreset,
                ),
                OptionField<KlineViewMode>(
                  label: '图形',
                  valueLabel: _viewMode.label,
                  selected: _viewMode,
                  items: [
                    for (final mode in KlineViewMode.values)
                      OptionItem(value: mode, label: mode.label),
                  ],
                  onChanged: (value) => setState(() => _viewMode = value),
                ),
                if (!widget.compact && _viewMode == KlineViewMode.candle)
                  OptionField<KlineSubchart>(
                    label: '副图',
                    valueLabel: _subchart.label,
                    selected: _subchart,
                    items: [
                      for (final value in KlineSubchart.values)
                        OptionItem(value: value, label: value.label),
                    ],
                    onChanged: (value) => setState(() => _subchart = value),
                  ),
              ];
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final field in fields)
                    SizedBox(width: fieldWidth, child: field),
                ],
              );
            },
          ),
          if (!widget.compact && _viewMode == KlineViewMode.candle) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AppFilterChip(
                  label: '均线',
                  selected: _showMovingAverages,
                  onTap: () => setState(
                    () => _showMovingAverages = !_showMovingAverages,
                  ),
                ),
                AppFilterChip(
                  label: '指标',
                  selected: false,
                  onTap: () => showKlineIndicatorSheet(context, ref),
                ),
                if (_showMovingAverages)
                  for (final (period, color) in _maLegend(
                    palette,
                    indicatorSettings.maPeriods,
                  ))
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(width: 10, height: 3, color: color),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          'MA$period',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: palette.muted),
                        ),
                      ],
                    ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            KlineRangeStatsBar(
              bars: allBars,
              start: _visibleStart,
              end: _visibleEnd,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          AnimatedSwitcher(
            duration: AppMotion.standard,
            child: KeyedSubtree(
              // 加载态与带数据的图共用 key 会跳过一次过渡，这里分开。
              key: ValueKey<String>(
                '${interval.name}-${query.adjust.name}-${async.isLoading ? 'loading' : 'content'}',
              ),
              child: _viewMode == KlineViewMode.compare
                  ? _buildCompareChart(palette, allBars, previewVisible)
                  : holdingOldChart
                  ? SizedBox(
                      height: kKlineChartHeight,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Opacity(
                            opacity: 0.45,
                            child: PannableKlineChart(
                              bars: _lastBars!,
                              adjustmentEvents: adjustmentEvents,
                              visibleBars: previewVisible,
                              zoomToken: _zoomToken,
                              subchart: _subchart,
                              showMovingAverages: _showMovingAverages,
                              maPeriods: indicatorSettings.maPeriods,
                              macdFast: indicatorSettings.macdFast,
                              macdSlow: indicatorSettings.macdSlow,
                              macdSignal: indicatorSettings.macdSignal,
                            ),
                          ),
                          const AppSpinner(),
                        ],
                      ),
                    )
                  : async.when(
                      loading: () => const SizedBox(
                        height: kKlineChartHeight,
                        child: LoadingView(),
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
                              message:
                                  '${preset?.label ?? _interval.label}内没有可用行情',
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                PannableKlineChart(
                                  bars: allBars,
                                  adjustmentEvents: adjustmentEvents,
                                  visibleBars: previewVisible,
                                  zoomToken: _zoomToken,
                                  focusStart: _focusWeekStart,
                                  focusEnd: _focusEnd,
                                  focusToken: _focusToken,
                                  subchart: _subchart,
                                  showMovingAverages: _showMovingAverages,
                                  maPeriods: indicatorSettings.maPeriods,
                                  macdFast: indicatorSettings.macdFast,
                                  macdSlow: indicatorSettings.macdSlow,
                                  macdSignal: indicatorSettings.macdSignal,
                                  onWindowChanged: (start, end) {
                                    setState(() {
                                      _visibleStart = start;
                                      _visibleEnd = end;
                                    });
                                  },
                                  onDoubleTap: () =>
                                      _openFullscreen(allBars, interval),
                                  loadingEarlier: _loadingOlder,
                                  onLoadEarlier: () =>
                                      _loadEarlier(allBars, interval, adjust),
                                  onZoomChanged: (_) {
                                    if (!mounted || _preset == null) {
                                      return;
                                    }
                                    // 捏合缩放后取消预设高亮，视窗完全交给图表。
                                    setState(() => _preset = null);
                                  },
                                ),
                                if (!widget.compact &&
                                    interval == KlineInterval.day &&
                                    allBars.length >= 10)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      top: AppSpacing.xs,
                                    ),
                                    child: KlineWeeklyOverview(
                                      dailyBars: allBars,
                                      selectedWeekStart: _focusWeekStart,
                                      onSelect: (start, end) {
                                        setState(() {
                                          _focusWeekStart = start;
                                          _focusEnd = end;
                                          _focusToken++;
                                        });
                                      },
                                    ),
                                  ),
                              ],
                            ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 小型筛选 chip：只用于周期（日/周/月）这类一级切换。
class _RecentKlineSection extends ConsumerWidget {
  const _RecentKlineSection({required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(stockRecentKlinesProvider(thscode));
    return SectionCard(
      title: '近期数据',
      trailing: SectionActionButton(
        label: '查看全部',
        onPressed: () => context.push('/stock/$thscode/daily-k'),
      ),
      child: async.when(
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
          child: LoadingView(),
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
                  ConstrainedBox(
                    // 不再把 5 根硬塞进卡片：列表固定在约 4 行高度内滚动。
                    constraints: const BoxConstraints(maxHeight: 176),
                    child: Scrollbar(
                      child: ListView(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        children: [
                          for (final bar in bars.reversed.take(20))
                            _KlineRow(bar: bar),
                        ],
                      ),
                    ),
                  ),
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
              style: AppTextStyles.body.copyWith(color: palette.textSecondary),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              Fmt.price(close),
              textAlign: TextAlign.right,
              style: tabular(
                AppTextStyles.body.copyWith(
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
              style: tabular(AppTextStyles.body.copyWith(color: color)),
            ),
          ),
        ],
      ),
    );
  }
}

/// 复权事件（除权除息）：只在有数据时展示，避免空白卡。
class _AdjustmentEventsSection extends ConsumerWidget {
  const _AdjustmentEventsSection({required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adjustmentEventsProvider(thscode));
    final events = async.valueOrNull ?? const <AdjustmentEvent>[];
    if (async.isLoading || events.isEmpty) {
      return const SizedBox.shrink();
    }
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SectionCard(
      title: '复权事件（共 ${events.length} 次）',
      child: Column(
        children: [
          for (var i = 0; i < events.length; i++) ...[
            if (i > 0) Divider(height: 1, color: palette.line),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      Fmt.date(
                        events[i].exDateMs == null
                            ? null
                            : DateTime.fromMillisecondsSinceEpoch(
                                events[i].exDateMs!,
                              ),
                      ),
                      style: textTheme.labelSmall,
                    ),
                  ),
                  Text(
                    '每股分红 ${Fmt.price(events[i].dividendPerShare)}'
                    ' · 送股 ${Fmt.price(events[i].perShareBonus)}',
                    style: textTheme.labelSmall?.copyWith(color: palette.muted),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '除权除息数据来自复权因子事件流；不含配股明细。',
              style: textTheme.labelSmall?.copyWith(color: palette.muted),
            ),
          ),
        ],
      ),
    );
  }
}
