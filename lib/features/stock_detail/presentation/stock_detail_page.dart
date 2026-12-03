import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/quote.dart';
import '../../../core/models/valuation.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/state_views.dart';
import '../../watchlist/presentation/widgets/watchlist_toggle_button.dart';
import '../application/stock_detail_provider.dart';
import 'widgets/kline_chart.dart';

/// 价格主视觉字号。设计稿把它单列为 34，其余字号仍走 textTheme，避免样式四处散落。
const double _priceFontSize = 34;

/// 个股详情页：行情/盘口 + 估值 + 最近日 K。
class StockDetailPage extends ConsumerWidget {
  const StockDetailPage({super.key, required this.thscode});

  final String thscode;

  /// 手动刷新：估值与日K各自独立失效，主行情结果直接 await，供 ErrorView 重试复用。
  Future<void> _reload(WidgetRef ref) async {
    ref.invalidate(stockValuationProvider(thscode));
    ref.invalidate(stockKlineBarsProvider(thscode));
    ref.invalidate(stockRecentKlinesProvider(thscode));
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
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: state.when(
        loading: () => const SkeletonDetail(),
        error: (error, _) => ErrorView(
          error: error is AppException ? error.error : const UnknownError(),
          onRetry: () => _reload(ref),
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
            const SizedBox(height: AppSpacing.md),
            _KlineChartSection(thscode: thscode),
            const SizedBox(height: AppSpacing.md),
            _RecentKlineSection(thscode: thscode),
            if (detail.instrument == null) ...[
              const SizedBox(height: AppSpacing.md),
              _HintCard(message: '未匹配到名称，可能是代码有误，或搜索接口暂时不可用。'),
            ],
          ],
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
            style: TextStyle(
              fontSize: _priceFontSize,
              fontWeight: FontWeight.w700,
              color: color,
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

/// 日 K 线图区块：与「最近 5 个交易日」列表共用同一份缓存数据。
class _KlineChartSection extends ConsumerWidget {
  const _KlineChartSection({required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final async = ref.watch(stockKlineBarsProvider(thscode));
    return SectionCard(
      title: '日 K 线',
      trailing: Text(
        '近 240 天',
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: palette.muted),
      ),
      child: async.when(
        loading: () => const SizedBox(
          height: 200,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (error, _) => EmptyView(
          title: 'K 线加载失败',
          message: error is AppException ? error.error.userMessage : '请稍后重试',
        ),
        data: (bars) => bars.length < 2
            ? const EmptyView(title: '暂无 K 线数据', message: '该区间没有可用的历史行情')
            : KlineChart(bars: bars),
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
                  for (final bar in bars) _KlineRow(bar: bar),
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
              style: textTheme.bodyMedium?.copyWith(
                color: palette.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              '${Fmt.change(change)}  ${Fmt.percent(pct)}',
              textAlign: TextAlign.right,
              style: textTheme.bodyMedium?.copyWith(color: color),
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
