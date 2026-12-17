import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/financial_statement.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/app_tab_bar.dart';
import '../../../shared/widgets/numeric.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/stock_detail_provider.dart';
import '../../../shared/widgets/max_content_width.dart';

/// 财务报表页：利润表 / 资产负债表 / 现金流量表，按年报或季报展示最近 20 期。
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
          titleSpacing: 0,
          title: Text(L10n.current.stockFinancialStatementsTitle),
          bottom: AppTabBar(
            labels: [for (final kind in StatementKind.values) kind.label],
          ),
        ),
        body: MaxContentWidth(
          child: Column(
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
                        L10n.current.stockFinancialsSourceNote,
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
      loading: () => const Center(child: AppSpinner()),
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
          ? EmptyView(
              title: L10n.current.commonNoData,
              message: L10n.current.stockStatementNoDataMessage,
            )
          : _StatementTable(statement: statement),
    );
  }
}

class _StatementTable extends StatelessWidget {
  const _StatementTable({required this.statement});

  final FinancialStatement statement;

  static const double _labelWidth = 132;
  static const double _cellWidth = 104;
  static const double _headerHeight = 44;
  static const double _rowHeight = 44;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final headerStyle = AppTextStyles.caption.copyWith(color: palette.muted);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 固定首列：指标名不随横向滚动。
          SizedBox(
            width: _labelWidth,
            child: Column(
              children: [
                _StaticCell(
                  text: L10n.current.stockStatementMetricCol,
                  height: _headerHeight,
                  style: headerStyle,
                  borderBottom: true,
                  borderRight: true,
                ),
                for (final line in statement.lines)
                  _StaticCell(
                    text: line.label,
                    height: _rowHeight,
                    style: AppTextStyles.caption.copyWith(color: palette.text),
                    borderBottom: true,
                    borderRight: true,
                  ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
                children: [
                  Row(
                    children: [
                      for (final period in statement.periods)
                        _StaticCell(
                          text: period,
                          height: _headerHeight,
                          width: _cellWidth,
                          style: headerStyle,
                          alignRight: true,
                          borderBottom: true,
                        ),
                    ],
                  ),
                  for (final line in statement.lines)
                    Row(
                      children: [
                        for (final value in line.values)
                          _StaticCell(
                            text: _format(line, value),
                            height: _rowHeight,
                            width: _cellWidth,
                            alignRight: true,
                            style: tabular(
                              AppTextStyles.caption.copyWith(
                                color: value == null
                                    ? palette.muted
                                    : palette.text,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            borderBottom: true,
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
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
    if (line.isBasicEps) {
      return value.toStringAsFixed(2);
    }
    return Fmt.compact(value);
  }
}

class _StaticCell extends StatelessWidget {
  const _StaticCell({
    required this.text,
    required this.height,
    this.width,
    this.style,
    this.alignRight = false,
    this.borderBottom = false,
    this.borderRight = false,
  });

  final String text;
  final double height;
  final double? width;
  final TextStyle? style;
  final bool alignRight;
  final bool borderBottom;
  final bool borderRight;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
      decoration: BoxDecoration(
        border: Border(
          bottom: borderBottom
              ? BorderSide(color: palette.line)
              : BorderSide.none,
          right: borderRight
              ? BorderSide(color: palette.line)
              : BorderSide.none,
        ),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: style,
      ),
    );
  }
}
