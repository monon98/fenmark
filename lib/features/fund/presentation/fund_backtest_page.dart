import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/quote.dart';
import '../../../core/models/special_market.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/option_sheet.dart';
import '../../../shared/widgets/state_views.dart';
import '../../stock_detail/presentation/widgets/kline_compare_chart.dart';
import '../application/backtest_providers.dart';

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

  final _times = TextEditingController(text: '5');
  final _amount = TextEditingController(text: '100');
  final List<_ConditionDraft> _buy = [_ConditionDraft(op: '>')];
  final List<_ConditionDraft> _sell = [_ConditionDraft(op: '<')];

  String _frequency = 'WEEKLY';
  BacktestQuery? _query;
  String? _error;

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
      setState(() => _error = '请填写有效的阈值、买入次数与单次金额');
      return;
    }
    setState(() {
      _error = null;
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
    final indicators = ref.watch(backtestIndicatorsProvider(null));
    final items = (indicators.valueOrNull ?? const [])
        .where((item) => item.code.isNotEmpty)
        .toList();
    final all = items.isEmpty ? _fallbackIndicators : items;
    final metaByCode = {for (final item in all) item.code: item};
    final options = [
      for (final item in all)
        OptionItem(value: item.code, label: item.name, hint: item.operations),
    ];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: const Text('基金回测'),
        actions: [
          IconButton(
            tooltip: '指标说明',
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showIndicatorsSheet(context, all),
          ),
        ],
      ),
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
                  '买入与卖出条件都支持多条：单条按对象、多条按数组传给上游。'
                  '频率支持 WEEKLY / MONTHLY。',
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: palette.muted),
                ),
                const SizedBox(height: AppSpacing.md),
                _conditionGroup(
                  title: '买入条件',
                  drafts: _buy,
                  metaByCode: metaByCode,
                  options: options,
                ),
                const SizedBox(height: AppSpacing.md),
                _conditionGroup(
                  title: '卖出条件',
                  drafts: _sell,
                  metaByCode: metaByCode,
                  options: options,
                ),
                const SizedBox(height: AppSpacing.md),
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
                AppButton('运行回测', expanded: true, onPressed: _run),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _ResultCard(query: _query, thscode: widget.thscode),
        ],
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
                '清空',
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
          '添加条件',
          icon: Icons.add,
          variant: AppButtonVariant.text,
          onPressed: () => _addCondition(drafts),
        ),
        if (drafts.length > 1)
          Text(
            '${drafts.length} 条条件将以 JSON 数组提交，需同时满足。',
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
                  label: '指标',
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
                  tooltip: '删除该条件',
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
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: '阈值',
                  ),
                ),
              ),
            ],
          ),
          if (info != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              _metaLine(info),
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: palette.muted),
            ),
            if (info.stateRules.isNotEmpty)
              Text(
                '状态规则：${info.stateRules.map((rule) => rule.rangeLabel).join('；')}',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: palette.muted),
              ),
          ],
        ],
      ),
    );
  }

  /// 指标元信息说明（description / unit / 操作符 / type / value_kind）。
  String _metaLine(FundBacktestIndicator info) {
    final parts = <String>[
      if (info.description.isNotEmpty) '说明：${info.description}',
      '支持操作符：${info.operations.isEmpty ? '--' : info.operations}',
      '单位：${info.unit ?? '--'}',
      '类型：${info.type ?? '--'}（上游定义）',
      info.isStateKind ? '值类型：状态型（按下方区间填阈值）' : '值类型：数值型',
    ];
    return parts.join(' · ');
  }

  void _showIndicatorsSheet(
    BuildContext context,
    List<FundBacktestIndicator> indicators,
  ) {
    final palette = AppPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.panel,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheetTop),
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
                    const Text(
                      '可用指标说明',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'type / value_kind 为上游定义值；状态型指标按 state_rules 的区间填写阈值，'
                      '如「走强」对应 0 < 值 < 10。',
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
                            '${item.name}（${item.code}）',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _metaLine(item),
                            style: Theme.of(sheetContext).textTheme.labelSmall
                                ?.copyWith(color: palette.muted),
                          ),
                          if (item.stateRules.isNotEmpty)
                            Text(
                              '状态规则：${item.stateRules.map((rule) => rule.rangeLabel).join('；')}',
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
            child: AppSpinner(size: 24),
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
                title: '收益曲线（相对起始日）',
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 82,
                            child: Text(
                              '日期',
                              style: textTheme.labelSmall?.copyWith(
                                color: palette.muted,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 36,
                            child: Text(
                              '类型',
                              style: textTheme.labelSmall?.copyWith(
                                color: palette.muted,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              '价格 / 份额 / 金额',
                              style: textTheme.labelSmall?.copyWith(
                                color: palette.muted,
                              ),
                            ),
                          ),
                          Text(
                            '交易收益',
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
                                          ? palette.up
                                          : palette.down),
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
