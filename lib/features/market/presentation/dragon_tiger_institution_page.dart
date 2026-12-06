import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/special_market.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/dragon_tiger_detail_providers.dart';

/// 个股龙虎榜机构交易详情：一日/三日买卖金额 + 买卖营业部。
class DragonTigerInstitutionPage extends ConsumerWidget {
  const DragonTigerInstitutionPage({
    super.key,
    required this.thscode,
    this.date = '',
  });

  final String thscode;
  final String date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(
      dragonTigerInstitutionProvider((thscode: thscode, date: date)),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('龙虎榜机构详情')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          error: error is AppException ? error.error : const UnknownError(),
          onRetry: () => ref.invalidate(
            dragonTigerInstitutionProvider((thscode: thscode, date: date)),
          ),
        ),
        data: (detail) {
          if (detail.ranges.isEmpty) {
            return const EmptyView(
              title: '暂无机构上榜记录',
              message: '该股票在该交易日没有机构专用席位数据。',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            children: [
              SectionCard(
                title: detail.tradeDate.isEmpty ? '交易详情' : detail.tradeDate,
                child: Text(
                  '${detail.thscode} · 数据来自龙虎榜公开披露',
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: AppPalette.of(context).muted),
                ),
              ),
              for (final range in detail.ranges) ...[
                const SizedBox(height: AppSpacing.lg),
                _RangeCard(range: range),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _RangeCard extends StatelessWidget {
  const _RangeCard({required this.range});

  final DragonTigerInstitutionRange range;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: '${range.rangeDays} 日区间',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _kv(
            context,
            '机构买入',
            Fmt.amount(range.orgBuyValue),
            '机构卖出',
            Fmt.amount(range.orgSellValue),
          ),
          _kv(
            context,
            '机构净买',
            Fmt.amount(range.orgNetValue),
            '净买占比',
            Fmt.percent(range.orgNetRate),
            highlight: range.orgNetValue,
          ),
          _kv(
            context,
            '买入家数',
            range.orgBuyNum?.toString() ?? '--',
            '卖出家数',
            range.orgSellNum?.toString() ?? '--',
          ),
          if (range.buyDepartments.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _Departments(title: '买入营业部', departments: range.buyDepartments),
          ],
          if (range.sellDepartments.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            _Departments(title: '卖出营业部', departments: range.sellDepartments),
          ],
        ],
      ),
    );
  }

  Widget _kv(
    BuildContext context,
    String label1,
    String value1,
    String label2,
    String value2, {
    double? highlight,
  }) {
    final palette = AppPalette.of(context);
    final color = highlight == null
        ? palette.text
        : (highlight >= 0 ? palette.up : palette.down);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: _field(
              context,
              label1,
              value1,
              highlight == null ? null : color,
            ),
          ),
          Expanded(child: _field(context, label2, value2, null)),
        ],
      ),
    );
  }

  Widget _field(
    BuildContext context,
    String label,
    String value,
    Color? color,
  ) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(color: palette.muted),
        ),
        Text(value, style: textTheme.bodyMedium?.copyWith(color: color)),
      ],
    );
  }
}

class _Departments extends StatelessWidget {
  const _Departments({required this.title, required this.departments});

  final String title;
  final List<DragonTigerDepartment> departments;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: textTheme.labelSmall),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            for (final department in departments)
              ActionChip(
                label: Text(
                  department.name.isEmpty ? department.id : department.name,
                  style: textTheme.labelSmall,
                ),
                onPressed: () => context.push(
                  '/department/${Uri.encodeComponent(department.id)}'
                  '?name=${Uri.encodeComponent(department.name)}',
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// 营业部：经典战绩 + 历史记录。
class DepartmentPage extends ConsumerStatefulWidget {
  const DepartmentPage({
    super.key,
    required this.departmentId,
    this.departmentName = '',
  });

  final String departmentId;
  final String departmentName;

  @override
  ConsumerState<DepartmentPage> createState() => _DepartmentPageState();
}

class _DepartmentPageState extends ConsumerState<DepartmentPage> {
  int _page = 1;

  void _go(int page) => setState(() => _page = page);

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final classic = ref.watch(departmentClassicProvider(widget.departmentId));
    final history = ref.watch(
      departmentHistoryProvider((
        departmentId: widget.departmentId,
        page: _page,
      )),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.departmentName.isEmpty ? '营业部' : widget.departmentName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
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
            title: '经典战绩',
            child: classic.when(
              loading: () => const SizedBox(
                height: 40,
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              ),
              error: (error, _) =>
                  Text('战绩加载失败', style: TextStyle(color: palette.muted)),
              data: (record) {
                final thscode = record.thscode ?? '';
                if (!record.hasRecord) {
                  return Text(
                    '该营业部暂无代表战绩',
                    style: TextStyle(color: palette.muted),
                  );
                }
                final textTheme = Theme.of(context).textTheme;
                return InkWell(
                  onTap: thscode.isEmpty
                      ? null
                      : () => context.push('/stock/$thscode'),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              record.stockName ?? thscode,
                              style: textTheme.bodyMedium,
                            ),
                            Text(
                              record.boardPattern ?? '',
                              style: textTheme.labelSmall?.copyWith(
                                color: palette.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (thscode.isNotEmpty)
                        const Icon(Icons.chevron_right_rounded, size: 18),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          history.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => ErrorView(
              error: error is AppException ? error.error : const UnknownError(),
              onRetry: () => ref.invalidate(
                departmentHistoryProvider((
                  departmentId: widget.departmentId,
                  page: _page,
                )),
              ),
            ),
            data: (page) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionCard(
                  title: '历史上榜记录',
                  child: page.items.isEmpty
                      ? Text('暂无历史记录', style: TextStyle(color: palette.muted))
                      : Column(
                          children: [
                            for (var i = 0; i < page.items.length; i++) ...[
                              if (i > 0)
                                Divider(height: 1, color: palette.line),
                              _HistoryRow(item: page.items[i]),
                            ],
                          ],
                        ),
                ),
                _Pagination(page: page, onPrev: _go),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.item});

  final DepartmentHistoryItem item;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final change = item.changeRatio;
    return InkWell(
      onTap: item.thscode.isEmpty
          ? null
          : () => context.push('/stock/${item.thscode}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name.isEmpty ? item.thscode : item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium,
                  ),
                  Text(
                    item.tradeDate,
                    style: textTheme.labelSmall?.copyWith(color: palette.muted),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '净买 ${Fmt.amount(item.netBuyAmount)}',
                  style: textTheme.bodySmall,
                ),
                Text(
                  Fmt.percent(change),
                  style: textTheme.labelSmall?.copyWith(
                    color: change == null
                        ? palette.muted
                        : (change >= 0 ? palette.up : palette.down),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Pagination extends StatelessWidget {
  const _Pagination({required this.page, required this.onPrev});

  final DepartmentHistoryPage page;
  final ValueChanged<int> onPrev;

  @override
  Widget build(BuildContext context) {
    final pages = page.pages ?? 0;
    if (pages <= 1) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TextButton(
            onPressed: page.page > 1 ? () => onPrev(page.page - 1) : null,
            child: Text('上一页', style: textTheme.bodySmall),
          ),
          Text('${page.page} / $pages', style: textTheme.labelSmall),
          TextButton(
            onPressed: page.page < pages ? () => onPrev(page.page + 1) : null,
            child: Text('下一页', style: textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
