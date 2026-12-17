import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/quote.dart';
import '../../../core/models/special_market.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/option_sheet.dart';
import '../../../shared/widgets/state_views.dart';
import '../../stock_detail/presentation/widgets/kline_compare_chart.dart';
import '../application/backtest_providers.dart';
import '../../../shared/widgets/app_sheet.dart';
import '../../../shared/widgets/max_content_width.dart';

/// 基金在线回测（买入/卖出条件均支持多条，条件以 JSON 传给上游）。
class FundBacktestPage extends ConsumerStatefulWidget {
  const FundBacktestPage({super.key, required this.thscode});

  final String thscode;

  @override
  ConsumerState<FundBacktestPage> createState() => _FundBacktestPageState();
}

/// 一条条件（指标 + 操作符 + 阈值）；多条时按 JSON 数组提交。
class _ConditionDraft {
  _ConditionDraft({this.op = '>', String value = '0.5'})
    : value = TextEditingController(text: value);

  String code = 'rsi_pct';
  String op;
  final TextEditingController value;

  void dispose() => value.dispose();

  Map<String, Object?> toJson() => {
    'indicator_code': code,
    'operator': op,
    'value': double.tryParse(value.text.trim()) ?? 0,
  };
}

class _FundBacktestPageState extends ConsumerState<FundBacktestPage> {
  List<FundBacktestIndicator> _fallbackIndicators(AppLocalizations l10n) => [
    FundBacktestIndicator(
      code: 'rsi_pct',
      name: l10n.fundBacktestIndicatorRsiPct,
      operations: '>,<',
    ),
    FundBacktestIndicator(
      code: 'donchianChannel',
      name: l10n.fundBacktestIndicatorDonchianChannel,
      operations: '=',
    ),
    FundBacktestIndicator(
      code: 'positionGain',
      name: l10n.fundBacktestIndicatorPositionGain,
      operations: '>,<',
    ),
    FundBacktestIndicator(
      code: 'track_index_pettm_fyear_pct',
      name: l10n.fundBacktestIndicatorTrackIndexValuation,
      operations: '>,<',
    ),
  ];

  final _times = TextEditingController(text: '5');
  final _amount = TextEditingController(text: '100');
  final List<_ConditionDraft> _buy = [_ConditionDraft(op: '>')];
  final List<_ConditionDraft> _sell = [_ConditionDraft(op: '<')];

  String _frequency = 'WEEKLY';
  BacktestQuery? _query;
  bool _invalidInput = false;

  @override
  void dispose() {
    _times.dispose();
    _amount.dispose();
    for (final draft in [..._buy, ..._sell]) {
      draft.dispose();
    }
    super.dispose();
  }

  void _addCondition(List<_ConditionDraft> drafts) {
    setState(() => drafts.add(_ConditionDraft()));
  }

  void _removeCondition(List<_ConditionDraft> drafts, int index) {
    if (drafts.length <= 1) return;
    setState(() => drafts.removeAt(index).dispose());
  }

  void _run() {
    final times = int.tryParse(_times.text.trim());
    final amount = int.tryParse(_amount.text.trim());
    final invalid = [
      ..._buy,
      ..._sell,
    ].any((draft) => double.tryParse(draft.value.text.trim()) == null);
    if (invalid ||
        times == null ||
        times <= 0 ||
        amount == null ||
        amount <= 0) {
      setState(() => _invalidInput = true);
      return;
    }
    setState(() {
      _invalidInput = false;
      _query = (
        thscode: widget.thscode,
        buyConditions: jsonEncode(_encode(_buy)),
        sellConditions: jsonEncode(_encode(_sell)),
        frequency: _frequency,
        maxBuyTimes: times,
        perBuyAmount: amount,
      );
    });
  }

  /// 单条条件传对象，多条传数组（契约要求对象或数组）。
  Object _encode(List<_ConditionDraft> drafts) => drafts.length == 1
      ? drafts.single.toJson()
      : [for (final draft in drafts) draft.toJson()];

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final indicators = ref.watch(backtestIndicatorsProvider(null));
    final items = (indicators.valueOrNull ?? const [])
        .where((item) => item.code.isNotEmpty)
        .toList();
    final all = items.isEmpty ? _fallbackIndicators(l10n) : items;
    final metaByCode = {for (final item in all) item.code: item};
    final options = [
      for (final item in all)
        OptionItem(value: item.code, label: item.name, hint: item.operations),
    ];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(l10n.fundBacktestTitle),
        actions: [
          IconButton(
            tooltip: l10n.fundBacktestIndicatorsTooltip,
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showIndicatorsSheet(context, all),
          ),
        ],
      ),
      body: MaxContentWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          children: [
            SectionCard(
              title: l10n.fundBacktestConditionsTitle,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.fundBacktestConditionsDescription,
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: palette.muted),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _conditionGroup(
                    title: l10n.fundBacktestBuyConditions,
                    drafts: _buy,
                    metaByCode: metaByCode,
                    options: options,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _conditionGroup(
                    title: l10n.fundBacktestSellConditions,
                    drafts: _sell,
                    metaByCode: metaByCode,
                    options: options,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OptionField<String>(
                    label: l10n.fundBacktestFrequency,
                    valueLabel: _frequency == 'WEEKLY'
                        ? l10n.fundBacktestFrequencyWeekly
                        : l10n.fundBacktestFrequencyMonthly,
                    selected: _frequency,
                    items: [
                      OptionItem(
                        value: 'WEEKLY',
                        label: l10n.fundBacktestFrequencyWeekly,
                      ),
                      OptionItem(
                        value: 'MONTHLY',
                        label: l10n.fundBacktestFrequencyMonthly,
                      ),
                    ],
                    onChanged: (value) => setState(() => _frequency = value),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: _field(l10n.fundBacktestMaxBuyCount, _times),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _field(l10n.fundBacktestPerBuyAmount, _amount),
                      ),
                    ],
                  ),
                  if (_invalidInput) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      l10n.fundBacktestInvalidInput,
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: palette.downText),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    l10n.fundBacktestRun,
                    expanded: true,
                    onPressed: _run,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _ResultCard(query: _query, thscode: widget.thscode),
          ],
        ),
      ),
    );
  }

  Widget _conditionGroup({
    required String title,
    required List<_ConditionDraft> drafts,
    required Map<String, FundBacktestIndicator> metaByCode,
    required List<OptionItem<String>> options,
  }) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (drafts.length > 1)
              AppButton(
                l10n.fundBacktestClear,
                variant: AppButtonVariant.text,
                onPressed: () {
                  setState(() {
                    for (final draft in drafts.skip(1)) {
                      draft.dispose();
                    }
                    drafts.removeRange(1, drafts.length);
                  });
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        for (var index = 0; index < drafts.length; index++)
          _conditionRow(drafts, index, metaByCode, options),
        AppButton(
          l10n.fundBacktestAddCondition,
          icon: Icons.add,
          variant: AppButtonVariant.text,
          onPressed: () => _addCondition(drafts),
        ),
        if (drafts.length > 1)
          Text(
            l10n.fundBacktestArrayHint(drafts.length),
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: palette.muted),
          ),
      ],
    );
  }

  Widget _conditionRow(
    List<_ConditionDraft> drafts,
    int index,
    Map<String, FundBacktestIndicator> metaByCode,
    List<OptionItem<String>> options,
  ) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final draft = drafts[index];
    final info = metaByCode[draft.code];
    final label = info?.name ?? draft.code;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: OptionField<String>(
                  label: l10n.fundBacktestIndicatorFieldLabel,
                  valueLabel: label,
                  selected: draft.code,
                  items: options,
                  onChanged: (value) {
                    setState(() {
                      draft.code = value;
                      final allowed = metaByCode[value]?.operations ?? '';
                      if (allowed.isNotEmpty && !allowed.contains(draft.op)) {
                        draft.op = allowed.split(',').first;
                      }
                    });
                  },
                ),
              ),
              if (drafts.length > 1)
                IconButton(
                  tooltip: l10n.fundBacktestDeleteCondition,
                  onPressed: () => _removeCondition(drafts, index),
                  icon: const Icon(Icons.delete_outline, size: 20),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final op in const ['>', '<', '='])
                      AppFilterChip(
                        label: op,
                        selected: draft.op == op,
                        onTap: () => setState(() => draft.op = op),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              SizedBox(
                width: 96,
                child: TextField(
                  controller: draft.value,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    labelText: l10n.fundBacktestThreshold,
                  ),
                ),
              ),
            ],
          ),
          if (info != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              _metaLine(l10n, info),
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: palette.muted),
            ),
            if (info.stateRules.isNotEmpty)
              Text(
                l10n.fundBacktestStateRules(
                  info.stateRules
                      .map((rule) => rule.rangeLabel)
                      .join(l10n.fundBacktestStateRuleSeparator),
                ),
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: palette.muted),
              ),
          ],
        ],
      ),
    );
  }

  /// 指标元信息说明（description / unit / 操作符 / type / value_kind）。
  String _metaLine(AppLocalizations l10n, FundBacktestIndicator info) {
    final parts = <String>[
      if (info.description.isNotEmpty)
        l10n.fundBacktestMetaDescription(info.description),
      l10n.fundBacktestMetaOperations(
        info.operations.isEmpty ? '--' : info.operations,
      ),
      l10n.fundBacktestMetaUnit(info.unit ?? '--'),
      l10n.fundBacktestMetaType(info.type?.toString() ?? '--'),
      info.isStateKind
          ? l10n.fundBacktestValueKindState
          : l10n.fundBacktestValueKindNumeric,
    ];
    return parts.join(' · ');
  }

  void _showIndicatorsSheet(
    BuildContext context,
    List<FundBacktestIndicator> indicators,
  ) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    showAppSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.78,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.lg,
                  AppSpacing.page,
                  AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSheetTitle(title: l10n.fundBacktestIndicatorsSheetTitle),
                    Text(
                      l10n.fundBacktestIndicatorsSheetDescription,
                      style: Theme.of(sheetContext).textTheme.labelSmall
                          ?.copyWith(color: palette.muted),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    0,
                    AppSpacing.page,
                    AppSpacing.lg,
                  ),
                  itemCount: indicators.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: palette.line),
                  itemBuilder: (context, index) {
                    final item = indicators[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.fundBacktestIndicatorLabel(
                              item.name,
                              item.code,
                            ),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _metaLine(l10n, item),
                            style: Theme.of(sheetContext).textTheme.labelSmall
                                ?.copyWith(color: palette.muted),
                          ),
                          if (item.stateRules.isNotEmpty)
                            Text(
                              l10n.fundBacktestStateRules(
                                item.stateRules
                                    .map((rule) => rule.rangeLabel)
                                    .join(l10n.fundBacktestStateRuleSeparator),
                              ),
                              style: Theme.of(sheetContext).textTheme.labelSmall
                                  ?.copyWith(color: palette.muted),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
    final l10n = L10n.current;
    if (query == null) {
      return SectionCard(
        title: l10n.fundBacktestResultTitle,
        child: EmptyView(
          title: l10n.fundBacktestNotRunTitle,
          message: l10n.fundBacktestNotRunMessage,
        ),
      );
    }
    final async = ref.watch(backtestResultProvider(query!));
    return async.when(
      loading: () => SectionCard(
        title: l10n.fundBacktestResultTitle,
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: AppSpinner(size: 24),
          ),
        ),
      ),
      error: (error, _) => SectionCard(
        title: l10n.fundBacktestResultTitle,
        child: ErrorView(
          error: error is AppException ? error.error : const UnknownError(),
          onRetry: () => ref.invalidate(backtestResultProvider(query!)),
        ),
      ),
      data: (result) {
        // 曲线值是相对起始日的累计收益率（0.05 = +5%）；转成「1 + 收益率」
        // 的虚拟价格，交给对比图按涨跌幅口径绘制，首点 0 也不会除零。
        final quotes = [
          for (final point in result.points)
            Quote(
              thscode: thscode,
              timestamp: DateTime.tryParse(point.date)?.millisecondsSinceEpoch,
              lastPrice: 1 + point.value,
            ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionCard(
              title: l10n.fundBacktestResultTitle,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.fundBacktestSummary(
                      result.startDate,
                      result.endDate,
                      result.tradeCount,
                    ),
                    style: textTheme.labelSmall?.copyWith(color: palette.muted),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _metric(
                    l10n.fundBacktestMetricStrategyReturn,
                    result.metrics.strategyReturn,
                  ),
                  _metric(
                    l10n.fundBacktestMetricFundReturn,
                    result.metrics.fundReturn,
                  ),
                  _metric(
                    l10n.fundBacktestMetricExcessReturn,
                    result.metrics.excessReturn,
                  ),
                  _metric(l10n.fundMaxDrawdown, result.metrics.maxDrawdown),
                  _metric(
                    l10n.fundBacktestMetricWinRate,
                    result.metrics.winRate,
                  ),
                ],
              ),
            ),
            if (quotes.length > 1) ...[
              const SizedBox(height: AppSpacing.lg),
              SectionCard(
                title: l10n.fundBacktestCurveTitle,
                child: KlineCompareChart(
                  lines: [
                    CompareLine(
                      label: l10n.fundBacktestMetricStrategyReturn,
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
                title: l10n.fundBacktestTradesTitle,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 82,
                            child: Text(
                              l10n.fundBacktestTradeDate,
                              style: textTheme.labelSmall?.copyWith(
                                color: palette.muted,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 36,
                            child: Text(
                              l10n.fundBacktestTradeType,
                              style: textTheme.labelSmall?.copyWith(
                                color: palette.muted,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              l10n.fundBacktestTradePriceSharesAmount,
                              style: textTheme.labelSmall?.copyWith(
                                color: palette.muted,
                              ),
                            ),
                          ),
                          Text(
                            l10n.fundBacktestTradeProfit,
                            style: textTheme.labelSmall?.copyWith(
                              color: palette.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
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
                                trade.type == 'BUY'
                                    ? l10n.fundBacktestTradeBuy
                                    : l10n.fundBacktestTradeSell,
                                style: textTheme.labelSmall?.copyWith(
                                  color: trade.type == 'BUY'
                                      ? palette.upText
                                      : palette.downText,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                '${Fmt.price(trade.price, highPrecision: true)}'
                                ' / ${Fmt.amount(trade.shares)}'
                                ' / ${Fmt.amount(trade.amount)}',
                                style: textTheme.labelSmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              trade.profit == null
                                  ? '--'
                                  : Fmt.amount(trade.profit),
                              style: textTheme.labelSmall?.copyWith(
                                color: trade.profit == null
                                    ? palette.muted
                                    : (trade.profit! >= 0
                                          ? palette.upText
                                          : palette.downText),
                              ),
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
