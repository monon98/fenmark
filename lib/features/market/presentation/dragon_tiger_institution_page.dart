import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/market_clock.dart';
import '../../../core/error/app_error.dart';
import '../../../core/models/special_market.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/dragon_tiger_detail_providers.dart';
import '../../../shared/widgets/max_content_width.dart';

/// 个股龙虎榜机构交易详情：一日/三日买卖金额 + 买卖营业部。
class DragonTigerInstitutionPage extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(
      dragonTigerInstitutionProvider((thscode: thscode, date: date)),
    );
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(L10n.current.marketSpecialDragonInstitutionTitle),
      ),
      body: MaxContentWidth(
        child: async.when(
          loading: () => const LoadingView(),
          error: (error, _) => ErrorView(
            error: error is AppException ? error.error : const UnknownError(),
            onRetry: () => ref.invalidate(
              dragonTigerInstitutionProvider((thscode: thscode, date: date)),
            ),
          ),
          data: (detail) {
            if (detail.ranges.isEmpty) {
              return EmptyView(
                title: L10n.current.marketSpecialNoInstitutionRecords,
                message: L10n.current.marketSpecialNoInstitutionRecordsHint,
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
                if (_staleNotice(detail.tradeDate) case final notice?) ...[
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
                      ? L10n.current.marketSpecialTradeDetails
                      : detail.tradeDate,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (name.isNotEmpty)
                        Text(
                          name,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      Text(
                        L10n.current.marketSpecialDragonPublicDisclosureSource(
                          detail.thscode,
                        ),
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: AppPalette.of(context).muted),
                      ),
                    ],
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
      title: L10n.current.marketSpecialDayRange(range.rangeDays),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _kv(
            context,
            L10n.current.marketSpecialInstBuy,
            Fmt.amount(range.orgBuyValue),
            L10n.current.marketSpecialInstSell,
            Fmt.amount(range.orgSellValue),
          ),
          _kv(
            context,
            L10n.current.marketSpecialInstNetBuy,
            Fmt.amount(range.orgNetValue),
            L10n.current.marketSpecialNetBuyRatio,
            Fmt.percent(
              range.orgNetRate == null ? null : range.orgNetRate! * 100,
            ),
            highlight: range.orgNetValue,
          ),
          _kv(
            context,
            L10n.current.marketSpecialBuyCount,
            range.orgBuyNum?.toString() ?? '--',
            L10n.current.marketSpecialSellCount,
            range.orgSellNum?.toString() ?? '--',
          ),
          if (range.buyDepartments.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _Departments(
              title: L10n.current.marketSpecialBuySeats,
              departments: range.buyDepartments,
            ),
          ],
          if (range.sellDepartments.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            _Departments(
              title: L10n.current.marketSpecialSellSeats,
              departments: range.sellDepartments,
            ),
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
        : (highlight >= 0 ? palette.upText : palette.downText);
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
        title: Text(L10n.current.marketSpecialDepartmentData),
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
                          ? L10n.current.marketSpecialSeat
                          : L10n.current.marketSpecialSeatId(
                              widget.departmentId,
                            ),
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: palette.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            SectionCard(
              title: L10n.current.marketSpecialClassicTrackRecord,
              child: classic.when(
                loading: () => const SizedBox(
                  height: 40,
                  child: Center(child: AppSpinner()),
                ),
                error: (error, _) => Text(
                  L10n.current.marketSpecialTrackRecordLoadFailed,
                  style: TextStyle(color: palette.muted),
                ),
                data: (record) {
                  final thscode = record.thscode ?? '';
                  if (!record.hasRecord) {
                    return Text(
                      L10n.current.marketSpecialNoTrackRecord,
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
                error: error is AppException
                    ? error.error
                    : const UnknownError(),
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
                    title: L10n.current.marketSpecialHistoricalListRecords,
                    child: page.items.isEmpty
                        ? Text(
                            L10n.current.marketSpecialNoHistory,
                            style: TextStyle(color: palette.muted),
                          )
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
                  L10n.current.marketSpecialNetBuy(
                    Fmt.amount(item.netBuyAmount),
                  ),
                  style: textTheme.bodySmall,
                ),
                Text(
                  Fmt.percent(change),
                  style: textTheme.labelSmall?.copyWith(
                    color: change == null
                        ? palette.muted
                        : (change >= 0 ? palette.upText : palette.downText),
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
            child: Text(
              L10n.current.marketSpecialPreviousPage,
              style: textTheme.bodySmall,
            ),
          ),
          Text('${page.page} / $pages', style: textTheme.labelSmall),
          TextButton(
            onPressed: page.page < pages ? () => onPrev(page.page + 1) : null,
            child: Text(
              L10n.current.marketSpecialNextPage,
              style: textTheme.bodySmall,
            ),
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
  return L10n.current.marketSpecialStaleDragonDataNotice(short);
}
