import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/futures_receipts_provider.dart';

/// 期货历史仓单：按合约 + 日期区间查询。
class FuturesReceiptsPage extends ConsumerStatefulWidget {
  const FuturesReceiptsPage({super.key});

  @override
  ConsumerState<FuturesReceiptsPage> createState() =>
      _FuturesReceiptsPageState();
}

class _FuturesReceiptsPageState extends ConsumerState<FuturesReceiptsPage> {
  final _contract = TextEditingController(text: 'CU2612.SHF');
  String _contractValue = 'CU2612.SHF';
  int _days = 30;
  ReceiptQuery? _query;
  String? _error;

  @override
  void initState() {
    super.initState();
    _query = _buildQuery(_contractValue, _days);
  }

  @override
  void dispose() {
    _contract.dispose();
    super.dispose();
  }

  ReceiptQuery _buildQuery(String contract, int days) {
    final now = DateTime.now();
    final start = now.subtract(Duration(days: days));
    String fmt(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
    return (thscode: contract, startDate: fmt(start), endDate: fmt(now));
  }

  void _submit() {
    final contract = _contract.text.trim().toUpperCase();
    if (contract.isEmpty) {
      setState(() => _error = '请输入期货合约代码，例如 CU2612.SHF');
      return;
    }
    setState(() {
      _error = null;
      _contractValue = contract;
      _query = _buildQuery(contract, _days);
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final query = _query;
    return Scaffold(
      appBar: AppBar(title: const Text('期货仓单')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          AppSpacing.xxl,
        ),
        children: [
          SectionCard(
            title: '查询条件',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _contract,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: '合约代码',
                    hintText: 'CU2612.SHF',
                    isDense: true,
                  ),
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final days in const [30, 90, 180])
                      AppFilterChip(
                        label:
                            '近 ${days == 30 ? '1' : (days == 90 ? '3' : '6')} 月',
                        selected: _days == days,
                        onTap: () {
                          setState(() => _days = days);
                          _submit();
                        },
                      ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _error!,
                    style: textTheme.labelSmall?.copyWith(color: palette.down),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _submit,
                    child: const Text('查询'),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '合约必须是上游在库合约；不在库的代码会返回 3001。',
                  style: textTheme.labelSmall?.copyWith(color: palette.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (query != null) _ReceiptsCard(query: query),
        ],
      ),
    );
  }
}

class _ReceiptsCard extends ConsumerWidget {
  const _ReceiptsCard({required this.query});

  final ReceiptQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final async = ref.watch(warehouseReceiptsProvider(query));
    return async.when(
      loading: () => const SectionCard(
        title: '仓单数据',
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: CircularProgressIndicator(),
          ),
        ),
      ),
      error: (error, _) => SectionCard(
        title: '仓单数据',
        child: ErrorView(
          error: error is AppException ? error.error : const UnknownError(),
          onRetry: () => ref.invalidate(warehouseReceiptsProvider(query)),
        ),
      ),
      data: (points) {
        if (points.isEmpty) {
          return SectionCard(
            title: '仓单数据',
            child: EmptyView(
              title: '该区间暂无仓单数据',
              message:
                  '${query.thscode} · ${query.startDate} ~ ${query.endDate}',
            ),
          );
        }
        final sorted = [...points]..sort((a, b) => a.date.compareTo(b.date));
        return SectionCard(
          title: '仓单数据（${sorted.length} 个交易日）',
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: Text('日期', style: textTheme.labelSmall)),
                  Expanded(child: Text('仓单量', style: textTheme.labelSmall)),
                  Expanded(child: Text('增减', style: textTheme.labelSmall)),
                  Expanded(child: Text('折合手数', style: textTheme.labelSmall)),
                ],
              ),
              for (final point in sorted) ...[
                Divider(height: 1, color: palette.line),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(point.date, style: textTheme.labelSmall),
                      ),
                      Expanded(
                        child: Text(
                          Fmt.compact(point.amount),
                          style: textTheme.labelSmall,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          _signed(point.amountChange),
                          style: textTheme.labelSmall?.copyWith(
                            color: (point.amountChange ?? 0) >= 0
                                ? palette.up
                                : palette.down,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          Fmt.compact(point.equivalentLots),
                          style: textTheme.labelSmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  static String _signed(double? value) {
    if (value == null) return '--';
    final text = value >= 0
        ? '+${Fmt.compact(value)}'
        : '-${Fmt.compact(value.abs())}';
    return text;
  }
}
