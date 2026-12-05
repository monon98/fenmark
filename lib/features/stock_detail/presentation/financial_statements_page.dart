import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/financial_statement.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/stock_detail_provider.dart';

/// 财务报表页：利润表 / 资产负债表 / 现金流量表，按年报或季报展示最近 4 期。
class FinancialStatementsPage extends ConsumerStatefulWidget {
  const FinancialStatementsPage({super.key, required this.thscode});

  final String thscode;

  @override
  ConsumerState<FinancialStatementsPage> createState() =>
      _FinancialStatementsPageState();
}

class _FinancialStatementsPageState
    extends ConsumerState<FinancialStatementsPage> {
  StatementPeriod _period = StatementPeriod.annual;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return DefaultTabController(
      length: StatementKind.values.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('财务报表'),
          bottom: TabBar(
            tabs: [
              for (final kind in StatementKind.values) Tab(text: kind.label),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                0,
              ),
              child: Row(
                children: [
                  for (final period in StatementPeriod.values) ...[
                    AppFilterChip(
                      label: period.label,
                      selected: _period == period,
                      onTap: () => setState(() => _period = period),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Expanded(
                    child: Text(
                      '数据来自最近 4 期财报',
                      textAlign: TextAlign.right,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: palette.muted),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  for (final kind in StatementKind.values)
                    _StatementView(
                      thscode: widget.thscode,
                      kind: kind,
                      period: _period,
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

class _StatementView extends ConsumerWidget {
  const _StatementView({
    required this.thscode,
    required this.kind,
    required this.period,
  });

  final String thscode;
  final StatementKind kind;
  final StatementPeriod period;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(
      financialStatementProvider((
        thscode: thscode,
        kind: kind,
        period: period,
      )),
    );
    return async.when(
      loading: () => const Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
      error: (error, _) => ErrorView(
        error: error is AppException ? error.error : const UnknownError(),
        onRetry: () => ref.invalidate(
          financialStatementProvider((
            thscode: thscode,
            kind: kind,
            period: period,
          )),
        ),
      ),
      data: (statement) => statement.isEmpty
          ? const EmptyView(title: '暂无数据', message: '暂无该口径的报表数据')
          : _StatementTable(statement: statement),
    );
  }
}

class _StatementTable extends StatelessWidget {
  const _StatementTable({required this.statement});

  final FinancialStatement statement;

  static const double _labelWidth = 132;
  static const double _cellWidth = 104;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.md,
        ),
        child: Table(
          defaultColumnWidth: const FixedColumnWidth(_cellWidth),
          columnWidths: const {0: FixedColumnWidth(_labelWidth)},
          border: TableBorder(
            horizontalInside: BorderSide(color: palette.line),
            bottom: BorderSide(color: palette.line),
          ),
          children: [
            TableRow(
              children: [
                _Cell(
                  text: '指标',
                  style: textTheme.bodySmall?.copyWith(color: palette.muted),
                  header: true,
                ),
                for (final period in statement.periods)
                  _Cell(
                    text: period,
                    style: textTheme.bodySmall?.copyWith(color: palette.muted),
                    header: true,
                  ),
              ],
            ),
            for (final line in statement.lines)
              TableRow(
                children: [
                  _Cell(text: line.label, style: textTheme.bodySmall),
                  for (final value in line.values)
                    _Cell(
                      text: _format(line, value),
                      style: textTheme.bodySmall?.copyWith(
                        color: value == null ? palette.muted : palette.text,
                      ),
                      alignRight: true,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  static String _format(StatementLine line, double? value) {
    if (value == null) {
      return '--';
    }
    if (line.percent) {
      return '${value.toStringAsFixed(2)}%';
    }
    // 每股收益是「元/股」，不按亿/万缩写。
    if (line.label == '基本每股收益') {
      return value.toStringAsFixed(2);
    }
    return Fmt.compact(value);
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.text,
    this.style,
    this.header = false,
    this.alignRight = false,
  });

  final String text;
  final TextStyle? style;
  final bool header;
  final bool alignRight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.sm,
        header ? AppSpacing.md : AppSpacing.sm,
        AppSpacing.sm,
        header ? AppSpacing.md : AppSpacing.sm,
      ),
      child: Text(
        text,
        style: style,
        textAlign: alignRight ? TextAlign.right : TextAlign.left,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
