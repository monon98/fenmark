import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/quote.dart';
import '../../../core/models/special_market.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/option_sheet.dart';
import '../../../shared/widgets/state_views.dart';
import '../../stock_detail/presentation/widgets/kline_compare_chart.dart';
import '../application/backtest_providers.dart';

/// 基金在线回测（条件以 JSON 传给上游）。
class FundBacktestPage extends ConsumerStatefulWidget {
  const FundBacktestPage({super.key, required this.thscode});

  final String thscode;

  @override
  ConsumerState<FundBacktestPage> createState() => _FundBacktestPageState();
}

class _FundBacktestPageState extends ConsumerState<FundBacktestPage> {
  static const _fallbackIndicators = [
    FundBacktestIndicator(code: 'rsi_pct', name: '净值波动', operations: '>,<'),
    FundBacktestIndicator(
      code: 'donchianChannel',
      name: '趋势强弱',
      operations: '=',
    ),
    FundBacktestIndicator(
      code: 'positionGain',
      name: '持仓收益率',
      operations: '>,<',
    ),
    FundBacktestIndicator(
      code: 'track_index_pettm_fyear_pct',
      name: '跟踪指数估值百分位',
      operations: '>,<',
    ),
  ];

  final _threshold = TextEditingController(text: '0.5');
  final _times = TextEditingController(text: '5');
  final _amount = TextEditingController(text: '100');

  String _indicator = 'rsi_pct';
  String _operator = '>';
  String _frequency = 'WEEKLY';
  BacktestQuery? _query;
  String? _error;

  @override
  void dispose() {
    _threshold.dispose();
    _times.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _run() {
    final value = double.tryParse(_threshold.text.trim());
    final times = int.tryParse(_times.text.trim());
    final amount = int.tryParse(_amount.text.trim());
    if (value == null ||
        times == null ||
        times <= 0 ||
        amount == null ||
        amount <= 0) {
      setState(() => _error = '请填写有效的阈值、买入次数与单次金额');
      return;
    }
    setState(() {
      _error = null;
      _query = (
        thscode: widget.thscode,
        buyConditions: jsonEncode({
          'indicator_code': _indicator,
          'operator': _operator,
          'value': value,
        }),
        sellConditions: jsonEncode({
          'indicator_code': _indicator,
          'operator': _operator == '>' ? '<' : '>',
          'value': value,
        }),
        frequency: _frequency,
        maxBuyTimes: times,
        perBuyAmount: amount,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final indicators = ref.watch(backtestIndicatorsProvider(null));
    final items = (indicators.valueOrNull ?? const [])
        .where((item) => item.code.isNotEmpty)
        .toList();
    final options = [
      for (final item in items.isEmpty ? _fallbackIndicators : items)
        OptionItem(value: item.code, label: item.name, hint: item.operations),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('基金回测')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          AppSpacing.xxl,
        ),
        children: [
          SectionCard(
            title: '回测条件',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '买入条件：${_indicatorLabel(_indicator)} $_operator 阈值；'
                  '卖出条件取反向操作。频率支持 WEEKLY / MONTHLY。',
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: palette.muted),
                ),
                const SizedBox(height: AppSpacing.md),
                OptionField<String>(
                  label: '指标',
                  valueLabel: _indicatorLabel(_indicator),
                  selected: _indicator,
                  items: options,
                  onChanged: (value) => setState(() => _indicator = value),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final op in const ['>', '<', '='])
                      AppFilterChip(
                        label: op,
                        selected: _operator == op,
                        onTap: () => setState(() => _operator = op),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                _field('阈值（rsi_pct 为小数，如 0.5）', _threshold),
                const SizedBox(height: AppSpacing.sm),
                OptionField<String>(
                  label: '买入频率',
                  valueLabel: _frequency == 'WEEKLY' ? '每周' : '每月',
                  selected: _frequency,
                  items: const [
                    OptionItem(value: 'WEEKLY', label: '每周'),
                    OptionItem(value: 'MONTHLY', label: '每月'),
                  ],
                  onChanged: (value) => setState(() => _frequency = value),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(child: _field('最大买入次数', _times)),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: _field('单次金额（元）', _amount)),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _error!,
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: palette.down),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _run,
                    child: const Text('运行回测'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _ResultCard(query: _query, thscode: widget.thscode),
        ],
      ),
    );
  }

  String _indicatorLabel(String code) {
    for (final item in [..._fallbackIndicators]) {
      if (item.code == code) return item.name;
    }
    return code;
  }

  Widget _field(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: AppSpacing.xs),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(isDense: true),
        ),
      ],
    );
  }
}

class _ResultCard extends ConsumerWidget {
  const _ResultCard({required this.query, required this.thscode});

  final BacktestQuery? query;
  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    if (query == null) {
      return const SectionCard(
        title: '回测结果',
        child: EmptyView(title: '尚未运行回测', message: '设置条件后点「运行回测」，结果按上游口径展示。'),
      );
    }
    final async = ref.watch(backtestResultProvider(query!));
    return async.when(
      loading: () => const SectionCard(
        title: '回测结果',
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: CircularProgressIndicator(),
          ),
        ),
      ),
      error: (error, _) => SectionCard(
        title: '回测结果',
        child: ErrorView(
          error: error is AppException ? error.error : const UnknownError(),
          onRetry: () => ref.invalidate(backtestResultProvider(query!)),
        ),
      ),
      data: (result) {
        final quotes = [
          for (final point in result.points)
            Quote(
              thscode: thscode,
              timestamp: DateTime.tryParse(point.date)?.millisecondsSinceEpoch,
              lastPrice: point.value,
            ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionCard(
              title: '回测结果',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${result.startDate} ~ ${result.endDate} · '
                    '${result.tradeCount} 笔交易',
                    style: textTheme.labelSmall?.copyWith(color: palette.muted),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _metric('策略收益', result.metrics.strategyReturn),
                  _metric('基金收益', result.metrics.fundReturn),
                  _metric('超额收益', result.metrics.excessReturn),
                  _metric('最大回撤', result.metrics.maxDrawdown),
                  _metric('胜率', result.metrics.winRate),
                ],
              ),
            ),
            if (quotes.length > 1) ...[
              const SizedBox(height: AppSpacing.lg),
              SectionCard(
                title: '收益曲线',
                child: KlineCompareChart(
                  lines: [
                    CompareLine(
                      label: '策略收益',
                      bars: quotes,
                      color: palette.brand,
                    ),
                  ],
                  height: 220,
                ),
              ),
            ],
            if (result.trades.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              SectionCard(
                title: '交易明细（前 20 笔）',
                child: Column(
                  children: [
                    for (final trade in result.trades.take(20))
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xs,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 82,
                              child: Text(
                                trade.tradeDate,
                                style: textTheme.labelSmall,
                              ),
                            ),
                            SizedBox(
                              width: 36,
                              child: Text(
                                trade.type == 'BUY' ? '买入' : '卖出',
                                style: textTheme.labelSmall?.copyWith(
                                  color: trade.type == 'BUY'
                                      ? palette.up
                                      : palette.down,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                '价格 ${Fmt.price(trade.price, highPrecision: true)}'
                                ' · ${Fmt.amount(trade.amount)}',
                                style: textTheme.labelSmall,
                              ),
                            ),
                            Text(
                              trade.profit == null
                                  ? ''
                                  : '盈亏 ${Fmt.amount(trade.profit)}',
                              style: textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _metric(String label, double? value) {
    // 上游收益率/回撤/胜率均为比例值（0.23 = 23%），展示前 ×100。
    final percent = value == null ? '--' : Fmt.percent(value * 100);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 12))),
          Text(percent, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
