import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/market_clock.dart';
import '../../../core/error/app_error.dart';
import '../../../core/models/special_market.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/dragon_tiger_detail_providers.dart';

/// 个股龙虎榜机构交易详情：一日/三日买卖金额 + 买卖营业部。
class DragonTigerInstitutionPage extends ConsumerStatefulWidget {
  const DragonTigerInstitutionPage({
    super.key,
    required this.thscode,
    this.name = '',
    this.date = '',
  });

  final String thscode;
  final String name;
  final String date;

  @override
  ConsumerState<DragonTigerInstitutionPage> createState() =>
      _DragonTigerInstitutionPageState();
}

class _DragonTigerInstitutionPageState
    extends ConsumerState<DragonTigerInstitutionPage> {
  late String _date = widget.date;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final current = DateTime.tryParse(_date) ?? MarketClock.dragonTigerDate();
    final picked = await showDatePicker(
      context: context,
      initialDate: current.isAfter(today) ? today : current,
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today,
    );
    if (picked == null) return;
    setState(() => _date = _ymd(picked));
  }

  Widget _dateRow(BuildContext context) {
    return Row(
      children: [
        AppFilterChip(
          label: _date.isEmpty ? '最近交易日' : _date,
          selected: _date.isNotEmpty,
          onTap: _pickDate,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            '可回看近一年任意交易日',
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(
      dragonTigerInstitutionProvider((thscode: widget.thscode, date: _date)),
    );
    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('龙虎榜机构详情')),
      body: async.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(
          error: error is AppException ? error.error : const UnknownError(),
          onRetry: () => ref.invalidate(
            dragonTigerInstitutionProvider((
              thscode: widget.thscode,
              date: _date,
            )),
          ),
        ),
        data: (detail) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.md,
                  AppSpacing.page,
                  0,
                ),
                child: _dateRow(context),
              ),
              Expanded(
                child: detail.ranges.isEmpty
                    ? const EmptyView(
                        title: '暂无机构上榜记录',
                        message: '该股票在该交易日没有机构专用席位数据。',
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          AppSpacing.sm,
                          AppSpacing.page,
                          AppSpacing.xxl,
                        ),
                        children: [
                          if (_staleNotice(detail.tradeDate)
                              case final notice?) ...[
                            Text(
                              notice,
                              style: TextStyle(
                                color: AppPalette.of(context).up,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                          SectionCard(
                            title: detail.tradeDate.isEmpty
                                ? '交易详情'
                                : detail.tradeDate,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (widget.name.isNotEmpty)
                                  Text(
                                    widget.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall,
                                  ),
                                Text(
                                  '${detail.thscode} · 数据来自龙虎榜公开披露',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: AppPalette.of(context).muted,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          for (final range in detail.ranges) ...[
                            const SizedBox(height: AppSpacing.lg),
                            _RangeCard(range: range),
                          ],
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

String _ymd(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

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
            Fmt.percent(
              range.orgNetRate == null ? null : range.orgNetRate! * 100,
            ),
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
            for (final entry in _groupDepartments(departments))
              ActionChip(
                label: Text(
                  _departmentLabel(entry),
                  style: textTheme.labelSmall,
                ),
                // 「机构专用」不是可点击的营业部，避免跳到空的营业部页。
                onPressed: _isInstitutionSeat(entry.$1)
                    ? null
                    : () => context.push(
                        '/department/${Uri.encodeComponent(entry.$1.id)}'
                        '?name=${Uri.encodeComponent(entry.$1.name)}',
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
        titleSpacing: 0,
        // 标题固定为「营业部数据」：席位名可能是「机构专用」，放进标题会误导。
        title: const Text('营业部数据'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          AppSpacing.xxl,
        ),
        children: [
          if (widget.departmentName.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: palette.panel,
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: palette.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.departmentName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.departmentId.isEmpty
                        ? '席位'
                        : '席位 ID ${widget.departmentId}',
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: palette.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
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
              child: LoadingView(),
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

/// 同一席位（机构专用）在榜单里会重复出现，按 id 聚合后保留次数。
List<(DragonTigerDepartment, int)> _groupDepartments(
  List<DragonTigerDepartment> departments,
) {
  final order = <String>[];
  final counts = <String, int>{};
  final byKey = <String, DragonTigerDepartment>{};
  for (final department in departments) {
    final key = department.id.isEmpty ? department.name : department.id;
    if (counts[key] == null) {
      order.add(key);
      byKey[key] = department;
    }
    counts[key] = (counts[key] ?? 0) + 1;
  }
  return [for (final key in order) (byKey[key]!, counts[key]!)];
}

String _departmentLabel((DragonTigerDepartment, int) entry) {
  final name = entry.$1.name.isEmpty ? entry.$1.id : entry.$1.name;
  return entry.$2 > 1 ? '$name ×${entry.$2}' : name;
}

bool _isInstitutionSeat(DragonTigerDepartment department) =>
    department.id == 'THS59' || department.name == '机构专用';

/// 龙虎榜 T 日盘后发布：交易日当天榜单未发布时，页面展示的是上一交易日数据。
String? _staleNotice(String tradeDate) {
  if (tradeDate.isEmpty) {
    return null;
  }
  final now = DateTime.now();
  if (!MarketClock.isTradingDay(now)) {
    return null;
  }
  final ymd =
      '${now.year.toString().padLeft(4, '0')}-'
      '${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';
  if (tradeDate == ymd) {
    return null;
  }
  final short = tradeDate.length >= 10 ? tradeDate.substring(5) : tradeDate;
  return '当前为上一交易日（$short）数据，今日榜单盘后更新';
}
