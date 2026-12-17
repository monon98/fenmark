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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final period in StatementPeriod.values)
                          AppFilterChip(
                            label: period.label,
                            selected: _period == period,
                            onTap: () => setState(() => _period = period),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Align(
                      alignment: Alignment.centerRight,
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

class _StatementTable extends StatefulWidget {
  const _StatementTable({required this.statement});

  final FinancialStatement statement;

  @override
  State<_StatementTable> createState() => _StatementTableState();
}

class _StatementTableState extends State<_StatementTable> {
  static const double _labelWidth = 132;
  static const double _cellWidth = 104;
  static const double _minRowHeight = 44;

  final ScrollController _scrollController = ScrollController();
  bool _syncing = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// 各数据行共用横向滚动位置，保证表头与所有行同步滑动。
  bool _syncScroll(ScrollNotification notification) {
    if (_syncing || notification is! ScrollUpdateNotification) {
      return false;
    }
    final target = notification.metrics.pixels;
    _syncing = true;
    for (final position in _scrollController.positions) {
      if ((position.pixels - target).abs() > 0.5 &&
          position.hasContentDimensions) {
        position.jumpTo(
          target
              .clamp(position.minScrollExtent, position.maxScrollExtent)
              .toDouble(),
        );
      }
    }
    _syncing = false;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final headerStyle = AppTextStyles.caption.copyWith(color: palette.muted);
    final statement = widget.statement;
    final bodyStyle = AppTextStyles.caption.copyWith(color: palette.text);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildRow(
            palette: palette,
            label: _cell(
              L10n.current.stockStatementMetricCol,
              style: headerStyle,
              width: _labelWidth,
            ),
            cells: [
              for (final period in statement.periods)
                _cell(period, style: headerStyle, alignRight: true),
            ],
          ),
          for (final line in statement.lines)
            _buildRow(
              palette: palette,
              label: _cell(line.label, style: bodyStyle, width: _labelWidth),
              cells: [
                for (final value in line.values)
                  _cell(
                    _format(line, value),
                    style: tabular(
                      AppTextStyles.caption.copyWith(
                        color: value == null ? palette.muted : palette.text,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    alignRight: true,
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildRow({
    required AppPalette palette,
    required Widget label,
    required List<Widget> cells,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: palette.line)),
      ),
      child: Stack(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              label,
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: _syncScroll,
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: _cellWidth * cells.length,
                      child: Row(children: cells),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            left: _labelWidth,
            top: 0,
            bottom: 0,
            child: SizedBox(width: 1, child: ColoredBox(color: palette.line)),
          ),
        ],
      ),
    );
  }

  Widget _cell(
    String text, {
    required TextStyle style,
    bool alignRight = false,
    double width = _cellWidth,
  }) {
    return SizedBox(
      width: width,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _minRowHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Align(
            alignment: alignRight
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: Text(text, style: style),
          ),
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
    if (line.isBasicEps) {
      return value.toStringAsFixed(2);
    }
    return Fmt.compact(value);
  }
}
