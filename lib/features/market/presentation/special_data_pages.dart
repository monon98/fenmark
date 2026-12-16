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
import '../../watchlist/application/watchlist_providers.dart';
import '../application/special_data_providers.dart';
import 'auction_opportunities_page.dart';
import 'limit_pool_page.dart';
import 'trade_date_picker.dart';
import '../../../shared/widgets/auto_refresh.dart';
import '../../../shared/widgets/top_toast.dart';
import '../../../shared/widgets/app_sheet.dart';

/// 特色数据页面集合（涨跌停专题 / 龙虎榜 / 热股 / 异动 / 新股 / 集合竞价）。
///
/// 数据都是「当日快照」，页面内统一用 `ref.invalidate` 下拉刷新。
/// 依赖的接口见 `docs/api-contract.md` 与 `docs/feature-catalog.md`。

AppError _asAppError(Object error) =>
    error is AppException ? error.error : const UnknownError();

/// `yyyyMMdd` → `MM-dd`，用于天梯日期标题的紧凑展示。
String _shortDate(String value) {
  if (value.length != 8) {
    return value;
  }
  return '${value.substring(4, 6)}-${value.substring(6, 8)}';
}

/// `DateTime` → `yyyy-MM-dd`。
String _ymd(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// 取自然日零点后再减一天，得到「昨天」。
DateTime _previousDay(DateTime date) =>
    DateTime(date.year, date.month, date.day).subtract(const Duration(days: 1));

/// 龙虎榜 T 日盘后发布：盘中/盘后未发布时展示的是上一交易日，红字声明。
///
/// 交易日 15:30 前取上一交易日属于预期；15:30 后当天榜单尚未发布时会回退
/// 到最近交易日，同样需要声明，避免看起来像数据过期。
/// 涨跌方向配色：正数用红、负数用绿、零用中性色。
Color _amountColor(num value, AppPalette palette) {
  if (value > 0) return palette.upText;
  if (value < 0) return palette.downText;
  return palette.muted;
}

String? _dragonTigerStaleNotice(String tradeDate) {
  if (tradeDate.isEmpty) {
    return null;
  }
  final now = DateTime.now();
  if (!MarketClock.isTradingDay(now) || tradeDate == _ymd(now)) {
    return null;
  }
  return '当前为上一交易日（${_shortMonthDay(tradeDate)}）数据，今日榜单盘后更新';
}

/// `yyyy-MM-dd` → `MM-dd`。
String _shortMonthDay(String value) =>
    value.length == 10 ? value.substring(5) : value;

Future<void> _retry(WidgetRef ref, Future<Object?> Function() reload) async {
  try {
    await reload();
  } catch (_) {
    // 错误由 AsyncValue 呈现，这里只负责结束下拉动画。
  }
}

/// 涨跌停专题：涨停统计 / 连板天梯 / 涨停池 / 跌停池 / 炸板池 合并为一个页面。
class LimitUpTopicPage extends StatelessWidget {
  const LimitUpTopicPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: const Text('涨跌停专题'),
          bottom: const TabBar(
            // 5 个固定 Tab 均分宽度、文字居中，不需要横向滚动。
            labelPadding: EdgeInsets.symmetric(horizontal: 4),
            padding: EdgeInsets.symmetric(horizontal: 8),
            tabs: [
              Tab(text: '统计'),
              Tab(text: '连板天梯'),
              Tab(text: '涨停池'),
              Tab(text: '跌停池'),
              Tab(text: '炸板池'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _LimitUpStatsTab(),
            _LimitUpLadderTab(),
            LimitPoolTab.up(),
            LimitPoolTab.down(),
            LimitPoolTab.breakBoard(),
          ],
        ),
      ),
    );
  }
}

class _LimitUpStatsTab extends ConsumerWidget {
  const _LimitUpStatsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final stats = ref.watch(limitUpStatisticsProvider);

    Future<void> refresh() async {
      ref.invalidate(limitUpStatisticsProvider);
      try {
        await ref.read(limitUpStatisticsProvider.future);
      } catch (_) {}
    }

    return RefreshIndicator(
      color: palette.brand,
      onRefresh: refresh,
      child: stats.when(
        loading: () => const _LoadingList(),
        error: (error, _) =>
            _ErrorList(error: _asAppError(error), onRetry: refresh),
        data: (data) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          children: [
            const TradeDatePicker(),
            const SizedBox(height: AppSpacing.md),
            _MetricCard(stats: data),
            const SizedBox(height: AppSpacing.lg),
            _SectionTitle(
              title: '连板层级',
              trailing: data.tradeDate.isEmpty ? null : data.tradeDate,
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final board in data.pageBoards) _BoardRow(board: board),
            if (data.exactBoards.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              const _SectionTitle(title: '精确连板分布'),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final exact in data.exactBoards)
                    _ExactBoardChip(exact: exact),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LimitUpLadderTab extends ConsumerWidget {
  const _LimitUpLadderTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final ladder = ref.watch(limitUpLadderProvider);

    Future<void> refresh() async {
      ref.invalidate(limitUpLadderProvider);
      try {
        await ref.read(limitUpLadderProvider.future);
      } catch (_) {}
    }

    return RefreshIndicator(
      color: palette.brand,
      onRefresh: refresh,
      child: ladder.when(
        loading: () => const _LoadingList(),
        error: (error, _) =>
            _ErrorList(error: _asAppError(error), onRetry: refresh),
        data: (data) {
          // 接口固定返回 30 个交易日：按日期倒序整段滚动，不再用日期按钮切换。
          final days = [...data.days]..sort((a, b) => b.date.compareTo(a.date));
          if (days.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.md,
                AppSpacing.page,
                AppSpacing.xxl,
              ),
              children: const [EmptyView(title: '暂无连板数据', message: '稍后再看')],
            );
          }
          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            itemCount: days.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.lg),
            itemBuilder: (_, index) => _LadderDaySection(day: days[index]),
          );
        },
      ),
    );
  }
}

/// 天梯里的单个交易日：日期标题 + 当天全部连板层级。
class _LadderDaySection extends StatelessWidget {
  const _LadderDaySection({required this.day});

  final LadderDay day;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final total = day.nonEmptyBoards.fold<int>(
      0,
      (sum, entry) => sum + entry.value.length,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
          title: _shortDate(day.date),
          trailing: total == 0 ? null : '共 $total 只',
        ),
        const SizedBox(height: AppSpacing.sm),
        if (day.nonEmptyBoards.isEmpty)
          Text(
            '当日没有连板股',
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          )
        else
          for (final entry in day.nonEmptyBoards) _LadderGroup(entry: entry),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.stats});

  final LimitUpStatistics stats;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final sealRate = stats.sealRate;
    final metrics = <(String, String, Color)>[
      (
        '封板率',
        sealRate == null ? '--' : Fmt.ratio(sealRate * 100),
        palette.brand,
      ),
      ('涨停', '${stats.limitUpStockCount}', palette.upText),
      ('触板', '${stats.touchedLimitUpStockCount}', palette.warningText),
      ('开板', '${stats.openStockCount}', palette.downText),
    ];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '涨停统计',
            style: textTheme.bodyMedium?.copyWith(
              color: palette.text,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              for (final (index, metric) in metrics.indexed) ...[
                if (index > 0) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          metric.$2,
                          maxLines: 1,
                          style: textTheme.headlineSmall?.copyWith(
                            color: metric.$3,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        metric.$1,
                        style: textTheme.bodySmall?.copyWith(
                          color: palette.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _BoardRow extends StatelessWidget {
  const _BoardRow({required this.board});

  final BoardLevelStat board;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final rate = board.promotionRate;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(
              board.label,
              style: textTheme.bodyMedium?.copyWith(color: palette.text),
            ),
          ),
          Text(
            '${board.stockCount} 只',
            style: textTheme.bodyMedium?.copyWith(color: palette.textSecondary),
          ),
          const Spacer(),
          Text(
            rate == null ? '—' : '晋级率 ${Fmt.ratio(rate * 100)}',
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
        ],
      ),
    );
  }
}

class _ExactBoardChip extends StatelessWidget {
  const _ExactBoardChip({required this.exact});

  final ExactBoardStat exact;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: palette.panel2,
        borderRadius: AppRadius.smAll,
      ),
      child: Text(
        '${exact.boardNum}连板 · ${exact.stockCount}只',
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: palette.text),
      ),
    );
  }
}

/// 连板高度配色：板数越高越暖，颜色只取设计 Token 及其插值。
Color _boardColor(String boardKey, AppPalette palette) => switch (boardKey) {
  'two_board' => palette.muted,
  'three_board' => palette.infoText,
  'four_board' => palette.brand,
  'five_board' => palette.warningText,
  'six_board' => palette.upText,
  'seven_over' => Color.lerp(palette.upText, palette.brand, 0.45)!,
  _ => palette.text,
};

class _LadderGroup extends StatelessWidget {
  const _LadderGroup({required this.entry});

  final MapEntry<String, List<LadderStock>> entry;

  static const _labels = {
    'two_board': '二板',
    'three_board': '三板',
    'four_board': '四板',
    'five_board': '五板',
    'six_board': '六板',
    'seven_over': '七板以上',
  };

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_labels[entry.key] ?? entry.key} · ${entry.value.length} 只',
            style: textTheme.bodySmall?.copyWith(
              color: palette.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final stock in entry.value)
                InkWell(
                  onTap: () => context.push('/stock/${stock.thscode}'),
                  borderRadius: AppRadius.smAll,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: palette.panel2,
                      borderRadius: AppRadius.smAll,
                    ),
                    child: Text(
                      stock.name,
                      style: textTheme.bodySmall?.copyWith(
                        color: _boardColor(entry.key, palette),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 龙虎榜：全部 / 机构榜 / 游资榜。
class DragonTigerPage extends StatelessWidget {
  const DragonTigerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: const Text('龙虎榜'),
          bottom: const TabBar(
            tabs: [
              Tab(text: '全部'),
              Tab(text: '机构榜'),
              Tab(text: '游资榜'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _DragonTigerStockTab(boardType: 'all'),
            _DragonTigerStockTab(boardType: 'org', institution: true),
            _DragonTigerHotMoneyTab(),
          ],
        ),
      ),
    );
  }
}

/// 个股榜（全部 / 机构榜共用的股票列表）。
class _DragonTigerStockTab extends ConsumerStatefulWidget {
  const _DragonTigerStockTab({
    required this.boardType,
    this.institution = false,
  });

  final String boardType;
  final bool institution;

  @override
  ConsumerState<_DragonTigerStockTab> createState() =>
      _DragonTigerStockTabState();
}

class _DragonTigerStockTabState extends ConsumerState<_DragonTigerStockTab>
    with AutomaticKeepAliveClientMixin {
  bool _byNet = true;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final palette = AppPalette.of(context);
    final async = ref.watch(dragonTigerListProvider(widget.boardType));

    Future<void> refresh() async {
      ref.invalidate(dragonTigerListProvider(widget.boardType));
      await _retry(
        ref,
        () => ref.read(dragonTigerListProvider(widget.boardType).future),
      );
    }

    return RefreshIndicator(
      color: palette.brand,
      onRefresh: refresh,
      child: async.when(
        loading: () => const _LoadingList(),
        error: (error, _) =>
            _ErrorList(error: _asAppError(error), onRetry: refresh),
        data: (data) {
          final stocks = [...data.stocks]
            ..sort(
              _byNet
                  ? widget.institution
                        ? (a, b) => (b.orgNetValue ?? b.netValue ?? 0)
                              .compareTo(a.orgNetValue ?? a.netValue ?? 0)
                        : (a, b) => (b.netValue ?? 0).compareTo(a.netValue ?? 0)
                  : (a, b) => (b.change ?? 0).compareTo(a.change ?? 0),
            );
          if (stocks.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                EmptyView(title: '当日暂无上榜个股', message: '交易日盘后更新'),
              ],
            );
          }
          return ListView.separated(
            key: PageStorageKey('dragon_tiger_${widget.boardType}'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            itemCount: stocks.length + 2,
            separatorBuilder: (_, _) => Divider(height: 1, color: palette.line),
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_dragonTigerStaleNotice(data.tradeDate)
                          case final hint?)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: Text(
                            hint,
                            style: TextStyle(
                              color: palette.upText,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      Row(
                        children: [
                          Text(
                            data.tradeDate.isEmpty ? '最近交易日' : data.tradeDate,
                            style: TextStyle(
                              color: palette.muted,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            '${data.stockCount} 只',
                            style: TextStyle(
                              color: palette.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: [
                          AppFilterChip(
                            label: widget.institution ? '机构净买' : '净买额',
                            selected: _byNet,
                            onTap: () => setState(() => _byNet = true),
                          ),
                          AppFilterChip(
                            label: '涨幅',
                            selected: !_byNet,
                            onTap: () => setState(() => _byNet = false),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }
              if (index == 1) return const SizedBox.shrink();
              return _DragonTigerRow(
                stock: stocks[index - 2],
                showOrg: widget.institution,
              );
            },
          );
        },
      ),
    );
  }
}

/// 游资榜：按游资聚合，展开查看关联个股。
class _DragonTigerHotMoneyTab extends ConsumerWidget {
  const _DragonTigerHotMoneyTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final async = ref.watch(dragonTigerListProvider('hot_money'));

    Future<void> refresh() async {
      ref.invalidate(dragonTigerListProvider('hot_money'));
      await _retry(
        ref,
        () => ref.read(dragonTigerListProvider('hot_money').future),
      );
    }

    return RefreshIndicator(
      color: palette.brand,
      onRefresh: refresh,
      child: async.when(
        loading: () => const _LoadingList(),
        error: (error, _) =>
            _ErrorList(error: _asAppError(error), onRetry: refresh),
        data: (data) {
          final items = [...data.hotMoneyItems]
            ..sort((a, b) => (b.buying ?? 0).compareTo(a.buying ?? 0));
          if (items.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [EmptyView(title: '暂无游资上榜', message: '交易日盘后更新')],
            );
          }
          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            itemCount: items.length + 1,
            separatorBuilder: (_, _) => Divider(height: 1, color: palette.line),
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_dragonTigerStaleNotice(data.tradeDate)
                          case final hint?)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: Text(
                            hint,
                            style: TextStyle(
                              color: palette.upText,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      Row(
                        children: [
                          Text(
                            data.tradeDate.isEmpty ? '最近交易日' : data.tradeDate,
                            style: TextStyle(
                              color: palette.muted,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            '${items.length} 家游资',
                            style: TextStyle(
                              color: palette.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }
              return _HotMoneyTile(item: items[index - 1]);
            },
          );
        },
      ),
    );
  }
}

class _HotMoneyTile extends StatelessWidget {
  const _HotMoneyTile({required this.item});

  final HotMoneyItem item;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final buying = item.buying;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: AppSpacing.md),
        title: Row(
          children: [
            Expanded(
              child: Text(
                item.name,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  color: palette.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              buying == null ? '--' : Fmt.amount(buying),
              style: textTheme.bodyMedium?.copyWith(
                color: (buying ?? 0) >= 0 ? palette.upText : palette.downText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        subtitle: Text(
          '${item.rows.length} 只关联个股',
          style: textTheme.bodySmall?.copyWith(color: palette.muted),
        ),
        children: [for (final row in item.rows) _HotMoneyStockTile(stock: row)],
      ),
    );
  }
}

class _HotMoneyStockTile extends StatelessWidget {
  const _HotMoneyStockTile({required this.stock});

  final DragonTigerStock stock;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final change = stock.change;
    return InkWell(
      onTap: () => _showDragonTigerDetail(
        context,
        stock,
        // 游资榜 rows 的机构字段通常为空，只有上游实际提供时才展示机构区。
        showOrg:
            stock.orgNetValue != null ||
            stock.orgNetRate != null ||
            stock.orgBuyNum != null ||
            stock.orgSellNum != null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.sm,
          horizontal: AppSpacing.sm,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () => context.push('/stock/${stock.thscode}'),
                    child: Text(
                      stock.name,
                      style: textTheme.bodySmall?.copyWith(color: palette.text),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => context.push('/stock/${stock.thscode}'),
                    child: Text(
                      stock.thscode,
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              change == null ? '--' : Fmt.percent(change * 100),
              style: textTheme.bodySmall?.copyWith(
                color: change == null
                    ? palette.muted
                    : change >= 0
                    ? palette.upText
                    : palette.downText,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Text(
              '净买 ${Fmt.amount(stock.netValue)}',
              style: textTheme.bodySmall?.copyWith(
                color: palette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DragonTigerRow extends StatelessWidget {
  const _DragonTigerRow({required this.stock, this.showOrg = false});

  final DragonTigerStock stock;

  /// 机构榜展示机构净买额。
  final bool showOrg;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final change = stock.change;
    final color = change == null
        ? palette.muted
        : change >= 0
        ? palette.upText
        : palette.downText;
    return InkWell(
      onTap: () => _showDragonTigerDetail(context, stock, showOrg: showOrg),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: GestureDetector(
                          onTap: () => context.push('/stock/${stock.thscode}'),
                          child: Text(
                            stock.name,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              color: palette.text,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      GestureDetector(
                        onTap: () => context.push('/stock/${stock.thscode}'),
                        child: Text(
                          stock.thscode,
                          style: textTheme.bodySmall?.copyWith(
                            color: palette.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  change == null ? '--' : Fmt.percent(change * 100),
                  style: textTheme.bodyMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                IconButton(
                  tooltip: '机构买卖',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.account_balance_rounded, size: 18),
                  onPressed: () => context.push(
                    '/dragon-tiger/${stock.thscode}'
                    '?name=${Uri.encodeComponent(stock.name)}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: 2,
              children: [
                Text(
                  '净买 ${Fmt.amount(stock.netValue)}',
                  style: textTheme.bodySmall?.copyWith(color: palette.text),
                ),
                Text(
                  '买 ${Fmt.amount(stock.buyValue)}',
                  style: textTheme.bodySmall?.copyWith(color: palette.upText),
                ),
                Text(
                  '卖 ${Fmt.amount(stock.sellValue)}',
                  style: textTheme.bodySmall?.copyWith(color: palette.downText),
                ),
                if (showOrg && stock.orgNetValue != null)
                  Text(
                    '机构净买 ${Fmt.amount(stock.orgNetValue)}',
                    style: textTheme.bodySmall?.copyWith(color: palette.brand),
                  )
                else if (stock.hotRank != null)
                  Text(
                    '热度 ${stock.hotRank}',
                    style: textTheme.bodySmall?.copyWith(color: palette.muted),
                  ),
              ],
            ),
            if (stock.limitReason.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                stock.limitReason,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(color: palette.muted),
              ),
            ],
            if (stock.concepts.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final concept in stock.concepts.take(3))
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: palette.panel2,
                        borderRadius: AppRadius.smAll,
                      ),
                      child: Text(
                        concept,
                        style: textTheme.labelSmall?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 龙虎榜个股详情弹层：展示列表行放不下的字段，并提供进入个股详情的入口。
void _showDragonTigerDetail(
  BuildContext context,
  DragonTigerStock stock, {
  bool showOrg = false,
}) {
  showAppSheet<void>(
    context: context,
    builder: (context) =>
        _DragonTigerDetailSheet(stock: stock, showOrg: showOrg),
  );
}

class _DragonTigerDetailSheet extends StatelessWidget {
  const _DragonTigerDetailSheet({required this.stock, required this.showOrg});

  final DragonTigerStock stock;
  final bool showOrg;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.extension<AppPalette>()!;
    final textTheme = theme.textTheme;
    final concepts = stock.concepts.join('、');
    final change = stock.change;
    final netValue = stock.netValue;
    final netRate = stock.netRate;
    final amount = stock.amount;
    final hotMoneyNet = stock.hotMoneyNetValue;
    final orgNetValue = stock.orgNetValue;
    final orgNetRate = stock.orgNetRate;
    Color tone(double? value) =>
        value == null ? palette.muted : _amountColor(value, palette);
    final fields = <({String label, String value, Color? color})>[
      (
        label: '涨跌幅',
        value: change == null ? '--' : Fmt.percent(change * 100),
        color: tone(change),
      ),
      (
        label: '上榜原因',
        value: stock.limitReason.isEmpty ? '--' : stock.limitReason,
        color: null,
      ),
      (label: '统计区间', value: '${stock.rangeDays} 日', color: null),
      (label: '热度排名', value: '第 ${stock.hotRank} 名', color: null),
      (
        label: '净买额',
        value: netValue == null ? '--' : Fmt.compact(netValue),
        color: tone(netValue),
      ),
      (
        label: '净买占比',
        value: netRate == null || netRate == 0
            ? '--'
            : Fmt.percent(netRate * 100),
        color: netRate == null || netRate == 0 ? palette.muted : tone(netRate),
      ),
      (label: '买入额', value: Fmt.compact(stock.buyValue), color: null),
      (label: '卖出额', value: Fmt.compact(stock.sellValue), color: null),
      (
        label: '成交额',
        value: amount == null || amount <= 0 ? '--' : Fmt.compact(amount),
        color: null,
      ),
      (
        label: '游资净买',
        value: hotMoneyNet == null || hotMoneyNet == 0
            ? '--'
            : Fmt.compact(hotMoneyNet),
        color: hotMoneyNet == null || hotMoneyNet == 0
            ? palette.muted
            : tone(hotMoneyNet),
      ),
      if (stock.hotMoneyItemNetValue != null && stock.hotMoneyItemNetValue != 0)
        (
          label: '该游资净买',
          value: Fmt.compact(stock.hotMoneyItemNetValue!),
          color: tone(stock.hotMoneyItemNetValue),
        ),
      if (stock.hotMoneyItemNetRate != null && stock.hotMoneyItemNetRate != 0)
        (
          label: '该游资净买占比',
          value: Fmt.percent(stock.hotMoneyItemNetRate! * 100),
          color: tone(stock.hotMoneyItemNetRate),
        ),
      (label: '概念', value: concepts.isEmpty ? '--' : concepts, color: null),
      if (showOrg) ...[
        // 游资榜只有机构净买是常见情况，缺失字段直接不渲染，避免整行 --。
        if (orgNetValue != null && orgNetValue != 0)
          (
            label: '机构净买',
            value: Fmt.compact(orgNetValue),
            color: tone(orgNetValue),
          ),
        if (orgNetRate != null && orgNetRate != 0)
          (
            label: '机构净买占比',
            value: Fmt.percent(orgNetRate * 100),
            color: tone(orgNetRate),
          ),
        if (stock.orgBuyNum != null)
          (label: '机构买入家数', value: '${stock.orgBuyNum} 家', color: null),
        if (stock.orgSellNum != null)
          (label: '机构卖出家数', value: '${stock.orgSellNum} 家', color: null),
      ],
    ];
    return Container(
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.lg),
        ),
        border: Border.all(color: palette.line),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.md + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              decoration: BoxDecoration(
                color: palette.line,
                borderRadius: AppRadius.pillAll,
              ),
            ),
            AppSheetTitle(
              title: stock.name,
              subtitle:
                  '${stock.thscode} · 游资净买 ${hotMoneyNet == null ? '--' : Fmt.compact(hotMoneyNet)}',
              trailing: Text(
                change == null ? '--' : Fmt.percent(change * 100),
                style: textTheme.titleMedium?.copyWith(
                  color: tone(change),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final field in fields)
                      _DragonTigerDetailField(
                        label: field.label,
                        value: field.value,
                        color: field.color,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push('/stock/${stock.thscode}');
                },
                icon: const Icon(Icons.candlestick_chart_outlined),
                label: const Text('进入个股详情'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DragonTigerDetailField extends StatelessWidget {
  const _DragonTigerDetailField({
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.extension<AppPalette>()!;
    final textTheme = theme.textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: textTheme.bodyMedium?.copyWith(
                color: color ?? palette.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 同花顺热榜：飙升榜 / 热股榜 / 历史排行。
class HotStockPage extends StatelessWidget {
  const HotStockPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: const Text('同花顺热榜'),
          bottom: const TabBar(
            tabs: [
              Tab(text: '飙升榜'),
              Tab(text: '热股榜'),
              Tab(text: '历史排行'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _HotRankTab(skyrocket: true, emptyTitle: '暂无飙升数据'),
            _HotRankTab(skyrocket: false, emptyTitle: '暂无热股数据'),
            _HotHistoryTab(),
          ],
        ),
      ),
    );
  }
}

/// 飙升榜 / 热股榜：同一套榜单 UI，支持日榜与小时榜。
class _HotRankTab extends ConsumerStatefulWidget {
  const _HotRankTab({required this.skyrocket, required this.emptyTitle});

  final bool skyrocket;
  final String emptyTitle;

  @override
  ConsumerState<_HotRankTab> createState() => _HotRankTabState();
}

class _HotRankTabState extends ConsumerState<_HotRankTab>
    with AutomaticKeepAliveClientMixin {
  HotListPeriod _period = HotListPeriod.day;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final palette = AppPalette.of(context);
    final period = _period;
    final async = widget.skyrocket
        ? ref.watch(skyrocketListProvider(period))
        : ref.watch(hotStockListProvider(period));

    Future<void> refresh() async {
      if (widget.skyrocket) {
        ref.invalidate(skyrocketListProvider(period));
        await _retry(ref, () => ref.read(skyrocketListProvider(period).future));
      } else {
        ref.invalidate(hotStockListProvider(period));
        await _retry(ref, () => ref.read(hotStockListProvider(period).future));
      }
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            0,
          ),
          child: Row(
            children: [
              for (final option in HotListPeriod.values) ...[
                AppFilterChip(
                  label: option.label,
                  selected: _period == option,
                  onTap: () => setState(() => _period = option),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: palette.brand,
            onRefresh: refresh,
            child: async.when(
              loading: () => const _LoadingList(),
              error: (error, _) =>
                  _ErrorList(error: _asAppError(error), onRetry: refresh),
              data: (items) {
                if (items.isEmpty) {
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      EmptyView(title: widget.emptyTitle, message: '稍后再看'),
                    ],
                  );
                }
                return ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.sm,
                    AppSpacing.page,
                    AppSpacing.xxl,
                  ),
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: palette.line),
                  itemBuilder: (context, index) =>
                      _HotStockRow(stock: items[index]),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// 历史排行：按自然日回看，默认昨天。
class _HotHistoryTab extends ConsumerStatefulWidget {
  const _HotHistoryTab();

  @override
  ConsumerState<_HotHistoryTab> createState() => _HotHistoryTabState();
}

class _HotHistoryTabState extends ConsumerState<_HotHistoryTab>
    with AutomaticKeepAliveClientMixin {
  DateTime _date = _previousDay(DateTime.now());

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final date = _date;
    final async = ref.watch(hotStockHistoryProvider(date));

    Future<void> refresh() async {
      ref.invalidate(hotStockHistoryProvider(date));
      await _retry(ref, () => ref.read(hotStockHistoryProvider(date).future));
    }

    Future<void> pickDate() async {
      final now = DateTime.now();
      final picked = await showDatePicker(
        context: context,
        initialDate: date,
        firstDate: _previousDay(now.subtract(const Duration(days: 365))),
        lastDate: _previousDay(now),
        helpText: '选择历史热股日期',
      );
      if (picked != null) {
        setState(() => _date = DateTime(picked.year, picked.month, picked.day));
      }
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            0,
          ),
          child: Row(
            children: [
              Text(
                _ymd(date),
                style: textTheme.bodyMedium?.copyWith(
                  color: palette.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '近一年可查',
                style: textTheme.bodySmall?.copyWith(color: palette.muted),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: pickDate,
                icon: const Icon(Icons.calendar_month_rounded, size: 18),
                label: const Text('选择日期'),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: palette.brand,
            onRefresh: refresh,
            child: async.when(
              loading: () => const _LoadingList(),
              error: (error, _) =>
                  _ErrorList(error: _asAppError(error), onRetry: refresh),
              data: (history) {
                if (history.items.isEmpty) {
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      EmptyView(title: '该日暂无热股排行', message: '换一天看看'),
                    ],
                  );
                }
                return ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.sm,
                    AppSpacing.page,
                    AppSpacing.xxl,
                  ),
                  itemCount: history.items.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: palette.line),
                  itemBuilder: (context, index) =>
                      _HotHistoryRow(stock: history.items[index]),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _HotHistoryRow extends StatelessWidget {
  const _HotHistoryRow({required this.stock});

  final HotStock stock;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => context.push('/stock/${stock.thscode}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          children: [
            SizedBox(
              width: 32,
              child: Text(
                '${stock.rank}',
                style: textTheme.titleMedium?.copyWith(
                  color: stock.rank <= 3 ? palette.brand : palette.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stock.name,
                    style: textTheme.bodyMedium?.copyWith(
                      color: palette.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    stock.thscode,
                    style: textTheme.bodySmall?.copyWith(color: palette.muted),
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

class _HotStockRow extends StatelessWidget {
  const _HotStockRow({required this.stock});

  final HotStock stock;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final arrow = switch (stock.rankTrend) {
      'up' => '↑${stock.rankChange.abs()}',
      'down' => '↓${stock.rankChange.abs()}',
      _ => '—',
    };
    final color = switch (stock.rankTrend) {
      'up' => palette.upText,
      'down' => palette.downText,
      _ => palette.muted,
    };
    return InkWell(
      onTap: () => context.push('/stock/${stock.thscode}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          children: [
            SizedBox(
              width: 32,
              child: Text(
                '${stock.rank}',
                style: textTheme.titleMedium?.copyWith(
                  color: stock.rank <= 3 ? palette.brand : palette.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stock.name,
                    style: textTheme.bodyMedium?.copyWith(
                      color: palette.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    stock.thscode,
                    style: textTheme.bodySmall?.copyWith(color: palette.muted),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '热度 ${Fmt.compact(stock.heat.toDouble())}',
                  style: textTheme.bodySmall?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(arrow, style: textTheme.bodySmall?.copyWith(color: color)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 异动监控。
class AbnormalMonitorPage extends ConsumerWidget {
  const AbnormalMonitorPage({super.key, this.embedded = false});

  /// 作为「异动」页的 Tab 内容时不再包一层 Scaffold。
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final async = ref.watch(abnormalMonitorControllerProvider);
    final controller = ref.read(abnormalMonitorControllerProvider.notifier);

    Future<void> refresh() async {
      ref.invalidate(abnormalMonitorControllerProvider);
      await _retry(
        ref,
        () => ref.read(abnormalMonitorControllerProvider.future),
      );
    }

    final view = async.valueOrNull;
    final selected = view?.state ?? AbnMonitorState.current;

    final body = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.xs,
          ),
          child: Row(
            children: [
              for (final state in AbnMonitorState.values) ...[
                AppFilterChip(
                  label: state.label,
                  selected: selected == state,
                  onTap: () => controller.switchState(state),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              const Spacer(),
              if (view?.total != null)
                Text(
                  '共 ${view?.total} 条',
                  style: textTheme.labelSmall?.copyWith(color: palette.muted),
                ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: palette.brand,
            onRefresh: refresh,
            child: async.when(
              loading: () => const _LoadingList(),
              error: (error, _) =>
                  _ErrorList(error: _asAppError(error), onRetry: refresh),
              data: (data) => data.items.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 120),
                        EmptyView(title: '暂无监管异动', message: '交易日盘后会更新'),
                      ],
                    )
                  : NotificationListener<ScrollNotification>(
                      onNotification: (notification) {
                        if (notification.metrics.axis == Axis.vertical &&
                            notification.metrics.extentAfter < 240) {
                          controller.loadMore();
                        }
                        return false;
                      },
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          AppSpacing.sm,
                          AppSpacing.page,
                          AppSpacing.xxl,
                        ),
                        itemCount: data.items.length + 1,
                        separatorBuilder: (_, _) =>
                            Divider(height: 1, color: palette.line),
                        itemBuilder: (context, index) {
                          if (index == data.items.length) {
                            if (!data.loadingMore) {
                              return const SizedBox.shrink();
                            }
                            return const Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: AppSpacing.md,
                              ),
                              child: Center(child: AppSpinner(size: 18)),
                            );
                          }
                          return _MonitorRow(item: data.items[index]);
                        },
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
    if (embedded) {
      return body;
    }
    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: const Text('异动监控')),
      body: body,
    );
  }
}

class _MonitorRow extends StatelessWidget {
  const _MonitorRow({required this.item});

  final AbnormalMonitor item;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final monitoring = item.endDateMs == null;
    final label = item.monitorLabel.isEmpty ? '异动' : item.monitorLabel;
    final accent = monitoring ? palette.brand : palette.warningText;
    return InkWell(
      onTap: () => context.push('/stock/${item.thscode}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: textTheme.bodyMedium?.copyWith(
                      color: palette.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.thscode,
                    style: textTheme.bodySmall?.copyWith(color: palette.muted),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: AppRadius.smAll,
                  ),
                  child: Text(
                    monitoring ? '$label · 监控中' : label,
                    style: textTheme.labelSmall?.copyWith(color: accent),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _rangeText(item),
                  style: textTheme.labelSmall?.copyWith(color: palette.muted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _rangeText(AbnormalMonitor item) {
    final start = item.startDateMs;
    final end = item.endDateMs;
    if (start == null) {
      return '监控区间 --';
    }
    final startText = Fmt.msDateTime(start).split(' ').first;
    if (end == null) {
      return '$startText ~ 监控中';
    }
    return '$startText ~ ${Fmt.msDateTime(end).split(' ').first}';
  }
}

class IpoCalendarView extends ConsumerStatefulWidget {
  const IpoCalendarView({super.key});

  @override
  ConsumerState<IpoCalendarView> createState() => _IpoCalendarViewState();
}

class _IpoCalendarViewState extends ConsumerState<IpoCalendarView> {
  String _market = 'sh_sz';
  String _status = 'upcoming';

  static const _markets = [('sh_sz', '沪深'), ('bj', '北交所')];
  static const _statuses = [
    ('upcoming', '待申购'),
    ('subscribable', '可申购'),
    ('awaiting_listing', '待上市'),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final query = (market: _market, status: _status);
    final async = ref.watch(ipoCalendarProvider(query));

    Future<void> refresh() async {
      ref.invalidate(ipoCalendarProvider(query));
      await _retry(ref, () => ref.read(ipoCalendarProvider(query).future));
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            0,
          ),
          child: Row(
            children: [
              for (final (value, label) in _markets) ...[
                AppFilterChip(
                  label: label,
                  selected: _market == value,
                  onTap: () => setState(() => _market = value),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              const Spacer(),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              for (final (value, label) in _statuses) ...[
                AppFilterChip(
                  label: label,
                  selected: _status == value,
                  onTap: () => setState(() => _status = value),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: palette.brand,
            onRefresh: refresh,
            child: async.when(
              loading: () => const _LoadingList(),
              error: (error, _) =>
                  _ErrorList(error: _asAppError(error), onRetry: refresh),
              data: (items) => items.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 96),
                        EmptyView(title: '该阶段暂无新股', message: '切换市场或发行阶段看看'),
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.page,
                        AppSpacing.sm,
                        AppSpacing.page,
                        AppSpacing.xxl,
                      ),
                      itemCount: items.length,
                      separatorBuilder: (_, _) =>
                          Divider(height: 1, color: palette.line),
                      itemBuilder: (context, index) =>
                          _IpoRow(item: items[index]),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _IpoRow extends StatelessWidget {
  const _IpoRow({required this.item});

  final IpoCalendarItem item;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: textTheme.bodyMedium?.copyWith(
                    color: palette.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.thscode} · 申购码 ${item.subscriptionCode}',
                  style: textTheme.bodySmall?.copyWith(color: palette.muted),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '申购 ${item.subscriptionDate}',
                style: textTheme.bodySmall?.copyWith(
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.issuePrice == null
                    ? '发行价 待定'
                    : '发行价 ${Fmt.price(item.issuePrice)}',
                style: textTheme.bodySmall?.copyWith(color: palette.muted),
              ),
              if (item.listingDate != null) ...[
                const SizedBox(height: 2),
                Text(
                  '上市 ${item.listingDate}',
                  style: textTheme.labelSmall?.copyWith(color: palette.upText),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class HkIpoView extends StatefulWidget {
  const HkIpoView({super.key});

  @override
  State<HkIpoView> createState() => _HkIpoViewState();
}

class _HkIpoViewState extends State<HkIpoView> {
  String _section = 'subscribable';

  static const _sections = [
    ('subscribable', '认购中'),
    ('awaiting_listing', '待上市'),
    ('application', '递表记录'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            0,
          ),
          child: Row(
            children: [
              for (final (value, label) in _sections) ...[
                AppFilterChip(
                  label: label,
                  selected: _section == value,
                  onTap: () => setState(() => _section = value),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
            ],
          ),
        ),
        Expanded(
          child: switch (_section) {
            'awaiting_listing' => const _HkIpoCalendarTab(
              status: 'awaiting_listing',
            ),
            'application' => const _HkIpoApplicationTab(),
            _ => const _HkIpoCalendarTab(status: 'subscribable'),
          },
        ),
      ],
    );
  }
}

class _HkIpoCalendarTab extends ConsumerWidget {
  const _HkIpoCalendarTab({required this.status});

  final String status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final async = ref.watch(hkIpoCalendarProvider(status));

    Future<void> refresh() async {
      ref.invalidate(hkIpoCalendarProvider(status));
      await _retry(ref, () => ref.read(hkIpoCalendarProvider(status).future));
    }

    return RefreshIndicator(
      color: palette.brand,
      onRefresh: refresh,
      child: async.when(
        loading: () => const _LoadingList(),
        error: (error, _) =>
            _ErrorList(error: _asAppError(error), onRetry: refresh),
        data: (items) => items.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 96),
                  EmptyView(
                    title: status == 'subscribable'
                        ? '当前没有可认购的新股'
                        : '当前没有待上市的港股新股',
                    message: '港股招股与上市节奏不定期，换到另一个阶段看看',
                  ),
                ],
              )
            : ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  AppSpacing.xxl,
                ),
                itemCount: items.length,
                separatorBuilder: (_, _) =>
                    Divider(height: 1, color: palette.line),
                itemBuilder: (context, index) => _HkIpoRow(item: items[index]),
              ),
      ),
    );
  }
}

class _HkIpoRow extends StatelessWidget {
  const _HkIpoRow({required this.item});

  final HkIpoCalendarItem item;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final priceText =
        item.issuePriceText != null && item.issuePriceText!.isNotEmpty
        ? item.issuePriceText!
        : (item.issuePrice == null ? '待定' : Fmt.price(item.issuePrice));
    final code = item.thscode == null || item.thscode!.isEmpty
        ? item.issueCode
        : '${item.issueCode} · ${item.thscode}';
    return InkWell(
      onTap: () => _showHkIpoDetail(context, item),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      color: palette.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    code,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(color: palette.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '招股价 $priceText',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  if (item.entryFee != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      '入场费 ${Fmt.price(item.entryFee)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                  ],
                  if (item.subscriptionEndDate != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      '截止 ${item.subscriptionEndDate}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                  ],
                  if (item.listingDate != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      '上市 ${item.listingDate}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.upText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showHkIpoDetail(BuildContext context, HkIpoCalendarItem item) {
  return showAppSheet<void>(
    context: context,
    builder: (context) => _HkIpoDetailSheet(item: item),
  );
}

class _HkIpoDetailSheet extends ConsumerWidget {
  const _HkIpoDetailSheet({required this.item});

  final HkIpoCalendarItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final async = ref.watch(hkIpoIssueDetailProvider(item.issueCode));
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSheetTitle(
            title: item.name,
            subtitle: '${item.issueCode} · ${item.currency ?? 'HKD'}',
          ),
          async.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Center(child: AppSpinner(size: 18)),
            ),
            error: (error, _) => Text(
              '发行详情暂时不可用',
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
            data: (detail) => Column(
              children: [
                _HkDetailRow(label: '招股价区间', value: _hkPriceRange(detail)),
                _HkDetailRow(
                  label: '每手股数',
                  value: detail.lotSize == null ? '--' : '${detail.lotSize} 股',
                ),
                _HkDetailRow(
                  label: '入场费',
                  value: detail.entryFee == null
                      ? '--'
                      : Fmt.price(detail.entryFee),
                ),
                _HkDetailRow(
                  label: '截止申购',
                  value: item.subscriptionEndDate ?? '--',
                ),
                _HkDetailRow(label: '上市日期', value: item.listingDate ?? '--'),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '发行详情只表示招股价格区间与费用，不代表当前仍可认购。',
            style: textTheme.labelSmall?.copyWith(color: palette.muted),
          ),
        ],
      ),
    );
  }
}

String _hkPriceRange(HkIpoIssueDetail detail) {
  final lower = detail.issuePriceLower;
  final upper = detail.issuePriceUpper;
  if (lower == null && upper == null) {
    return '--';
  }
  if (lower != null && upper != null) {
    return '${Fmt.price(lower)} – ${Fmt.price(upper)}';
  }
  return Fmt.price(lower ?? upper);
}

class _HkDetailRow extends StatelessWidget {
  const _HkDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
          const Spacer(),
          Text(
            value,
            style: textTheme.bodyMedium?.copyWith(
              color: palette.text,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _HkIpoApplicationTab extends ConsumerStatefulWidget {
  const _HkIpoApplicationTab();

  @override
  ConsumerState<_HkIpoApplicationTab> createState() =>
      _HkIpoApplicationTabState();
}

class _HkIpoApplicationTabState extends ConsumerState<_HkIpoApplicationTab> {
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final async = ref.watch(hkIpoApplicationProvider(_page));

    Future<void> refresh() async {
      ref.invalidate(hkIpoApplicationProvider(_page));
      await _retry(ref, () => ref.read(hkIpoApplicationProvider(_page).future));
    }

    return RefreshIndicator(
      color: palette.brand,
      onRefresh: refresh,
      child: async.when(
        loading: () => const _LoadingList(),
        error: (error, _) =>
            _ErrorList(error: _asAppError(error), onRetry: refresh),
        data: (data) => data.items.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 96),
                  EmptyView(title: '暂无递表记录', message: '港股公司递交上市申请后会按申请时间展示'),
                ],
              )
            : ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  AppSpacing.xxl,
                ),
                itemCount: data.items.length + 1,
                separatorBuilder: (_, _) =>
                    Divider(height: 1, color: palette.line),
                itemBuilder: (context, index) {
                  if (index == data.items.length) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          TextButton(
                            onPressed: _page > 1
                                ? () => setState(() => _page -= 1)
                                : null,
                            child: const Text('上一页'),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                            ),
                            child: Text(
                              '第 $_page 页',
                              style: textTheme.labelSmall?.copyWith(
                                color: palette.muted,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: data.hasNext
                                ? () => setState(() => _page += 1)
                                : null,
                            child: const Text('下一页'),
                          ),
                        ],
                      ),
                    );
                  }
                  final item = data.items[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.companyName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              color: palette.text,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          item.applicationDate ?? '--',
                          style: textTheme.bodySmall?.copyWith(
                            color: palette.muted,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}

/// 集合竞价：默认拉自选股，也可手动输入代码。
/// 集合竞价：短线风向标基准 / 竞价机会 / A 股快照（默认带出自选）。
class AuctionPage extends StatelessWidget {
  const AuctionPage({super.key, this.clock});

  /// 时间源；测试可注入固定时间。
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: const Text('集合竞价'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelPadding: EdgeInsets.symmetric(horizontal: 8),
            padding: EdgeInsets.symmetric(horizontal: 8),
            tabs: [
              Tab(text: '短线风向标竞价基准'),
              Tab(text: '竞价机会'),
              Tab(text: 'A股集合竞价快照'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _AuctionBenchmarkTab(clock: clock),
            const AuctionOpportunitiesView(),
            _AuctionSnapshotTab(clock: clock),
          ],
        ),
      ),
    );
  }
}

class _AuctionBenchmarkTab extends ConsumerStatefulWidget {
  const _AuctionBenchmarkTab({this.clock});

  final DateTime Function()? clock;

  @override
  ConsumerState<_AuctionBenchmarkTab> createState() =>
      _AuctionBenchmarkTabState();
}

class _AuctionBenchmarkTabState extends ConsumerState<_AuctionBenchmarkTab>
    with AutoRefreshMixin<_AuctionBenchmarkTab> {
  @override
  DateTime get autoRefreshNow => widget.clock?.call() ?? DateTime.now();

  bool get _isCurrentTab => DefaultTabController.maybeOf(context)?.index == 0;

  @override
  bool get autoRefreshEnabled {
    final now = autoRefreshNow;
    if (!MarketClock.isAuctionLive(now) || !_isCurrentTab) {
      return false;
    }
    final today = DateTime(now.year, now.month, now.day);
    final selected = ref.read(auctionTradeDateProvider) ?? today;
    return selected == today;
  }

  @override
  Future<void> onAutoRefresh() async {
    if (!mounted) return;
    final now = autoRefreshNow;
    final date =
        ref.read(auctionTradeDateProvider) ?? MarketClock.tradeDate(now);
    await ref.read(auctionBenchmarkProvider(date).notifier).refresh();
  }

  Future<void> _pickDate() async {
    final current =
        ref.read(auctionTradeDateProvider) ?? MarketClock.tradeDate();
    final now = autoRefreshNow;
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: current.isAfter(today) ? today : current,
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today,
      selectableDayPredicate: (day) =>
          day.weekday != DateTime.saturday && day.weekday != DateTime.sunday,
    );
    if (picked == null || !mounted) return;
    ref.read(auctionTradeDateProvider.notifier).state = DateTime(
      picked.year,
      picked.month,
      picked.day,
    );
  }

  @override
  Widget build(BuildContext context) {
    final date =
        ref.watch(auctionTradeDateProvider) ??
        MarketClock.tradeDate(autoRefreshNow);
    final async = ref.watch(auctionBenchmarkProvider(date));
    final palette = AppPalette.of(context);
    return async.when(
      loading: () => const LoadingView(),
      error: (error, _) => ErrorView(
        error: _asAppError(error),
        onRetry: () => ref.invalidate(auctionBenchmarkProvider(date)),
      ),
      data: (benchmark) => RefreshIndicator(
        color: palette.brand,
        onRefresh: () async {
          ref.invalidate(auctionBenchmarkProvider(date));
          try {
            await ref.read(auctionBenchmarkProvider(date).future);
          } catch (_) {
            // 错误由 provider 状态展示，这里只负责结束刷新动画。
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          children: [
            Row(
              children: [
                AppFilterChip(
                  label: '基准日 ${_ymd(date)}',
                  selected: false,
                  onTap: _pickDate,
                ),
                if (ref.watch(auctionTradeDateProvider) != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  AppFilterChip(
                    label: '自动',
                    selected: false,
                    onTap: () =>
                        ref.read(auctionTradeDateProvider.notifier).state =
                            null,
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (benchmark.items.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 48),
                child: EmptyView(
                  title: '暂无竞价基准',
                  message: '该交易日可能尚未生成，下拉刷新',
                  icon: Icons.insights_rounded,
                ),
              )
            else ...[
              _AuctionBenchmarkCard(async: async),
              Text(
                '基准取自所选交易日集合竞价表现突出的个股，点击名称进入个股详情。',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: palette.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AuctionSnapshotTab extends ConsumerStatefulWidget {
  const _AuctionSnapshotTab({this.clock});

  final DateTime Function()? clock;

  @override
  ConsumerState<_AuctionSnapshotTab> createState() =>
      _AuctionSnapshotTabState();
}

class _AuctionSnapshotTabState extends ConsumerState<_AuctionSnapshotTab>
    with AutomaticKeepAliveClientMixin, AutoRefreshMixin<_AuctionSnapshotTab> {
  static const int _auctionStartMinute = 9 * 60 + 15;
  static const int _auctionEndMinute = 9 * 60 + 25;
  static const int _settleEndMinute = 9 * 60 + 35;

  @override
  bool get wantKeepAlive => true;

  @override
  DateTime get autoRefreshNow => widget.clock?.call() ?? DateTime.now();

  bool get _isCurrentTab => DefaultTabController.maybeOf(context)?.index == 2;

  /// 盘面实时竞价窗口：交易日 09:15–09:25（不含 09:25）。
  bool _isLiveAuctionTime(DateTime now) {
    if (!MarketClock.isTradingDay(now)) return false;
    final minutes = now.hour * 60 + now.minute;
    return minutes >= _auctionStartMinute && minutes < _auctionEndMinute;
  }

  /// 09:25 竞价结束后留 10 分钟收尾窗口，用于把 live 切回 final 并补刷一次。
  bool _inSettleWindow(DateTime now) {
    if (!MarketClock.isTradingDay(now)) return false;
    final minutes = now.hour * 60 + now.minute;
    return minutes >= _auctionEndMinute && minutes < _settleEndMinute;
  }

  @override
  bool get autoRefreshEnabled {
    final now = autoRefreshNow;
    if (!_isCurrentTab) return false;
    if (_isLiveAuctionTime(now)) return true;
    return _inSettleWindow(now) && !_settleRefreshed;
  }

  @override
  Future<void> onAutoRefresh() async {
    if (!mounted || _codes.isEmpty) return;
    final now = autoRefreshNow;
    var target = _stage;
    if (_isLiveAuctionTime(now)) {
      if (!_manualStage) target = 'live';
    } else {
      // 竞价窗口结束后统一回到终态，避免停留在旧 live 快照。
      target = 'final';
    }
    if (target != _stage) {
      setState(() => _stage = target);
    }
    final settle = !_isLiveAuctionTime(now);
    await ref
        .read(auctionSnapshotProvider((codes: _codes, stage: target)).notifier)
        .refresh();
    if (settle) {
      // 收盘收尾只自动补刷一次，之后等待用户手动刷新。
      _settleRefreshed = true;
    }
  }

  /// 集合竞价只覆盖 A 股；自选里的指数/ETF/场外基金不参与快照。
  static final _aShareCodePattern = RegExp(r'^(\d{6})\.(SH|SZ|BJ)$');

  static bool _isAShareStock(String thscode) {
    final match = _aShareCodePattern.firstMatch(thscode);
    if (match == null) return false;
    final ticker = match.group(1)!;
    return switch (match.group(2)!) {
      'SH' => ticker.startsWith('6'),
      'SZ' => ticker.startsWith('0') || ticker.startsWith('3'),
      'BJ' => true,
      _ => false,
    };
  }

  final _controller = TextEditingController();
  String _codes = '';
  bool _loaded = false;
  String _stage = 'final';
  bool _manualStage = false;
  bool _settleRefreshed = false;

  @override
  void initState() {
    super.initState();
    final now = widget.clock?.call() ?? DateTime.now();
    _stage = _isLiveAuctionTime(now) ? 'live' : 'final';
    _initFromWatchlist();
  }

  Future<void> _initFromWatchlist() async {
    final codes = await ref.read(watchlistCodesProvider.future);
    if (!mounted) return;
    final aShare = _aShareCodes(codes);
    if (aShare.isEmpty) {
      setState(() => _loaded = true);
      return;
    }
    final text = aShare.join(',');
    _controller.text = text;
    setState(() {
      _codes = text;
      _loaded = true;
    });
  }

  List<String> _aShareCodes(Iterable<String> codes) => [
    for (final code in codes)
      if (_isAShareStock(code.trim())) code.trim(),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _query() async {
    final codes = [
      for (final code in _controller.text.split(RegExp(r'[,，\s]+')))
        if (code.trim().isNotEmpty) code.trim(),
    ];
    if (codes.isEmpty) {
      showAppNotice(context, '请输入至少一个股票代码');
      return;
    }
    final aShare = _aShareCodes(codes);
    final ignored = codes.length - aShare.length;
    if (aShare.isEmpty) {
      showAppNotice(context, '集合竞价仅支持 A 股代码');
      return;
    }
    if (ignored > 0) {
      showAppNotice(context, '已忽略 $ignored 个非 A 股代码', success: false);
    }
    setState(() => _codes = aShare.join(','));
    await _retry(
      ref,
      () => ref.read(
        auctionSnapshotProvider((codes: _codes, stage: _stage)).future,
      ),
    );
  }

  void _switchStage(String stage) {
    if (stage == _stage) {
      return;
    }
    setState(() {
      _stage = stage;
      _manualStage = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final query = (codes: _codes, stage: _stage);
    final async = _codes.isEmpty
        ? const AsyncValue<AuctionSnapshot>.data(AuctionSnapshot())
        : ref.watch(auctionSnapshotProvider(query));
    super.build(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  style: textTheme.bodyMedium,
                  decoration: const InputDecoration(
                    isDense: true,
                    hintText: '代码用逗号分隔，如 600519.SH,000001.SZ',
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _query(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilledButton(onPressed: _query, child: const Text('查询')),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Row(
            children: [
              AppFilterChip(
                label: '实时',
                selected: _stage == 'live',
                onTap: () => _switchStage('live'),
              ),
              const SizedBox(width: AppSpacing.xs),
              AppFilterChip(
                label: '终态',
                selected: _stage == 'final',
                onTap: () => _switchStage('final'),
              ),
              const Spacer(),
              Text(
                _isLiveAuctionTime(autoRefreshNow)
                    ? '竞价进行中 09:15–09:25'
                    : '非竞价时段，快照为开盘终态',
                style: textTheme.labelSmall?.copyWith(color: palette.muted),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: palette.brand,
            onRefresh: () async {
              if (_codes.isNotEmpty) {
                ref.invalidate(auctionSnapshotProvider(query));
              }
              await _retry(
                ref,
                () => _codes.isEmpty
                    ? Future<void>.value()
                    : ref.read(auctionSnapshotProvider(query).future),
              );
            },
            child: async.when(
              loading: () => const _LoadingList(),
              error: (error, _) =>
                  _ErrorList(error: _asAppError(error), onRetry: _query),
              data: (snapshot) {
                if (!_loaded) {
                  return const _LoadingList();
                }
                final items = snapshot.items;
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.sm,
                    AppSpacing.page,
                    AppSpacing.xxl,
                  ),
                  children: [
                    if (_codes.isNotEmpty && snapshot.isReady)
                      _AuctionSnapshotMeta(snapshot: snapshot),
                    if (_codes.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 64),
                        child: EmptyView(
                          title: '输入股票代码查看竞价',
                          message: '默认带出自选中的 A 股；集合竞价 09:15–09:25 更新',
                          icon: Icons.gavel_rounded,
                        ),
                      )
                    else if (!snapshot.isReady)
                      Padding(
                        padding: const EdgeInsets.only(top: 64),
                        child: EmptyView(
                          title: '竞价数据未就绪',
                          message: snapshot.dataStatus.isEmpty
                              ? '服务端尚未生成当日快照，稍后下拉刷新'
                              : '服务端状态：${snapshot.dataStatus}',
                        ),
                      )
                    else if (items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 64),
                        child: EmptyView(
                          title: '没有竞价数据',
                          message: '非交易时段或代码无效时可能为空',
                        ),
                      )
                    else ...[
                      for (final quote in items) _AuctionRow(quote: quote),
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.lg),
                        child: Text(
                          '竞价价为匹配价；未匹配量正数表示买方占优、负数卖方占优；'
                          '点击行查看竞价额、换手与流通市值等完整字段。',
                          style: textTheme.bodySmall?.copyWith(
                            color: palette.muted,
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _AuctionSnapshotMeta extends StatelessWidget {
  const _AuctionSnapshotMeta({required this.snapshot});

  final AuctionSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final time = snapshot.timestamp;
    final updated = time == null ? '--' : _hhmmss(time);
    final phase = switch (snapshot.phase) {
      'live' => '实时快照',
      'final' => '开盘终态',
      _ => '快照',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Text(
            '$phase · 更新 $updated',
            style: textTheme.labelSmall?.copyWith(color: palette.muted),
          ),
          const Spacer(),
          Text(
            'A 股 ${snapshot.items.length} 只',
            style: textTheme.labelSmall?.copyWith(color: palette.muted),
          ),
        ],
      ),
    );
  }
}

class _AuctionBenchmarkCard extends StatelessWidget {
  const _AuctionBenchmarkCard({required this.async});

  final AsyncValue<AuctionBenchmark> async;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return async.maybeWhen(
      data: (benchmark) {
        if (benchmark.items.isEmpty) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionTitle(
                title: '短线风向标竞价基准',
                trailing: benchmark.date.isEmpty
                    ? null
                    : _shortDate(benchmark.date),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final item in benchmark.items)
                    ActionChip(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(item.name),
                          if (item.auctionPct != null) ...[
                            const SizedBox(width: 4),
                            Text(
                              Fmt.percent(item.auctionPct!),
                              style: textTheme.labelSmall?.copyWith(
                                color: item.auctionPct! >= 0
                                    ? palette.upText
                                    : palette.downText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          if (item.tags.isNotEmpty) ...[
                            const SizedBox(width: 4),
                            Text(
                              item.tags.first,
                              style: textTheme.labelSmall?.copyWith(
                                color: palette.muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                      onPressed: item.thscode.isEmpty
                          ? null
                          : () => context.push('/stock/${item.thscode}'),
                    ),
                ],
              ),
            ],
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

String _hhmmss(int timestamp) {
  final time = DateTime.fromMillisecondsSinceEpoch(timestamp);
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
}

Color _auctionColor(AppPalette palette, double? value) => value == null
    ? palette.muted
    : (value >= 0 ? palette.upText : palette.downText);

class _AuctionRow extends StatelessWidget {
  const _AuctionRow({required this.quote});

  final AuctionQuote quote;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final pct = quote.auctionPct;
    return InkWell(
      onTap: () => _showAuctionDetail(context, quote),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    quote.name,
                    style: textTheme.bodyMedium?.copyWith(
                      color: palette.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    quote.thscode,
                    style: textTheme.labelSmall?.copyWith(color: palette.muted),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: _Cell(
                value: Fmt.price(quote.auctionPrice),
                caption: '竞价价',
              ),
            ),
            Expanded(
              flex: 2,
              child: _Cell(
                value: pct == null ? '--' : Fmt.percent(pct),
                caption: '竞价涨幅',
                color: _auctionColor(palette, pct),
              ),
            ),
            Expanded(
              flex: 2,
              child: _Cell(
                value: quote.auctionUnmatched == null
                    ? '--'
                    : Fmt.compact(quote.auctionUnmatched),
                caption: '未匹配',
              ),
            ),
            Expanded(
              flex: 2,
              child: _Cell(
                value: quote.auctionVolumeRatio == null
                    ? '--'
                    : quote.auctionVolumeRatio!.toStringAsFixed(2),
                caption: '量比',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _showAuctionDetail(BuildContext context, AuctionQuote quote) {
  showAppSheet<void>(
    context: context,
    builder: (sheetContext) {
      final palette = AppPalette.of(sheetContext);
      final textTheme = Theme.of(sheetContext).textTheme;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSheetTitle(
                title: quote.name,
                subtitle: quote.thscode,
                trailing: Text(
                  Fmt.price(quote.auctionPrice),
                  style: textTheme.headlineSmall?.copyWith(
                    color: _auctionColor(palette, quote.auctionPct),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _AuctionDetailRow('竞价涨幅', Fmt.percent(quote.auctionPct)),
              _AuctionDetailRow('开盘价', Fmt.price(quote.openPrice)),
              _AuctionDetailRow('昨收', Fmt.price(quote.preClosePrice)),
              _AuctionDetailRow('最新价', Fmt.price(quote.lastPrice)),
              _AuctionDetailRow(
                '竞价量',
                quote.auctionVolume == null
                    ? '--'
                    : Fmt.compact(quote.auctionVolume),
              ),
              _AuctionDetailRow(
                '竞价额',
                quote.auctionAmount == null
                    ? '--'
                    : Fmt.compact(quote.auctionAmount),
              ),
              _AuctionDetailRow(
                '未匹配量',
                quote.auctionUnmatched == null
                    ? '--'
                    : Fmt.compact(quote.auctionUnmatched),
              ),
              _AuctionDetailRow('竞价换手', Fmt.percent(quote.auctionTurnoverPct)),
              _AuctionDetailRow(
                '昨日成交比',
                Fmt.percent(quote.auctionYesterdayRatioPct),
              ),
              _AuctionDetailRow(
                '量比',
                quote.auctionVolumeRatio?.toStringAsFixed(2) ?? '--',
              ),
              _AuctionDetailRow(
                '流通市值',
                quote.floatMarketCap == null
                    ? '--'
                    : Fmt.compact(quote.floatMarketCap),
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    context.push('/stock/${quote.thscode}');
                  },
                  child: const Text('进入个股详情'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _AuctionDetailRow extends StatelessWidget {
  const _AuctionDetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
          const Spacer(),
          Text(
            value,
            style: textTheme.bodyMedium?.copyWith(
              color: palette.text,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.value, required this.caption, this.color});

  final String value;
  final String caption;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          value,
          style: textTheme.bodySmall?.copyWith(
            color: color ?? palette.text,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          caption,
          style: textTheme.labelSmall?.copyWith(color: palette.muted),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// 共用小部件
// -----------------------------------------------------------------------------

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Text(
          title,
          style: textTheme.bodyMedium?.copyWith(
            color: palette.text,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        if (trailing != null)
          Text(
            trailing!,
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
      ],
    );
  }
}

class _LoadingList extends StatelessWidget {
  const _LoadingList();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: const [SizedBox(height: 96), LoadingView()],
    );
  }
}

class _ErrorList extends StatelessWidget {
  const _ErrorList({required this.error, required this.onRetry});

  final AppError error;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.2),
        ErrorView(error: error, onRetry: onRetry),
      ],
    );
  }
}
