import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/market_clock.dart';
import '../../../core/error/app_error.dart';
import '../../../core/models/special_market.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/app_tab_bar.dart';
import '../../../shared/widgets/state_views.dart';
import '../../watchlist/application/watchlist_providers.dart';
import '../application/special_data_providers.dart';
import 'auction_opportunities_page.dart';
import 'limit_pool_page.dart';
import 'trade_date_picker.dart';
import '../../../shared/widgets/auto_refresh.dart';
import '../../../shared/widgets/top_toast.dart';
import '../../../shared/widgets/app_sheet.dart';
import '../../../shared/widgets/max_content_width.dart';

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
  return L10n.current.marketSpecialStaleDragonDataNotice(
    _shortMonthDay(tradeDate),
  );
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
          title: Text(L10n.current.marketSpecialLimitTopicTitle),
          bottom: AppTabBar(
            labels: [
              L10n.current.marketSpecialTabStats,
              L10n.current.marketSpecialTabLadder,
              L10n.current.marketSpecialTabLimitUpPool,
              L10n.current.marketSpecialTabLimitDownPool,
              L10n.current.marketSpecialTabBrokenPool,
            ],
          ),
        ),
        body: const MaxContentWidth(
          child: TabBarView(
            children: [
              _LimitUpStatsTab(),
              _LimitUpLadderTab(),
              LimitPoolTab.up(),
              LimitPoolTab.down(),
              LimitPoolTab.breakBoard(),
            ],
          ),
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
              title: L10n.current.marketSpecialBoardTiers,
              trailing: data.tradeDate.isEmpty ? null : data.tradeDate,
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final board in data.pageBoards) _BoardRow(board: board),
            if (data.exactBoards.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              _SectionTitle(
                title: L10n.current.marketSpecialExactBoardDistribution,
              ),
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
              children: [
                EmptyView(
                  title: L10n.current.marketSpecialNoLadderData,
                  message: L10n.current.marketSpecialCheckBackLater,
                ),
              ],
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
          trailing: total == 0
              ? null
              : L10n.current.marketSpecialTotalStocks(total),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (day.nonEmptyBoards.isEmpty)
          Text(
            L10n.current.marketSpecialNoConsecutiveBoardStocks,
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
        L10n.current.marketSpecialMetricSealRate,
        sealRate == null ? '--' : Fmt.ratio(sealRate * 100),
        palette.brand,
      ),
      (
        L10n.current.marketSpecialMetricLimitUp,
        '${stats.limitUpStockCount}',
        palette.upText,
      ),
      (
        L10n.current.marketSpecialMetricTouched,
        '${stats.touchedLimitUpStockCount}',
        palette.warningText,
      ),
      (
        L10n.current.marketSpecialMetricOpened,
        '${stats.openStockCount}',
        palette.downText,
      ),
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
            L10n.current.marketSpecialLimitUpStats,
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
            L10n.current.marketSpecialStockCount(board.stockCount),
            style: textTheme.bodyMedium?.copyWith(color: palette.textSecondary),
          ),
          const Spacer(),
          Text(
            rate == null
                ? '—'
                : L10n.current.marketSpecialPromotionRate(
                    Fmt.ratio(rate * 100),
                  ),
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
        L10n.current.marketSpecialExactBoardChip(
          exact.boardNum,
          exact.stockCount,
        ),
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

/// 天梯层级身份值（`two_board` 等）→ 展示名。
String _ladderGroupLabel(String key) => switch (key) {
  'two_board' => L10n.current.marketSpecialLadderTwo,
  'three_board' => L10n.current.marketSpecialLadderThree,
  'four_board' => L10n.current.marketSpecialLadderFour,
  'five_board' => L10n.current.marketSpecialLadderFive,
  'six_board' => L10n.current.marketSpecialLadderSix,
  'seven_over' => L10n.current.marketSpecialLadderSevenPlus,
  _ => key,
};

class _LadderGroup extends StatelessWidget {
  const _LadderGroup({required this.entry});

  final MapEntry<String, List<LadderStock>> entry;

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
            L10n.current.marketSpecialLadderGroupTitle(
              _ladderGroupLabel(entry.key),
              entry.value.length,
            ),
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
          title: Text(L10n.current.marketSpecialDragonTigerTitle),
          bottom: AppTabBar(
            labels: [
              L10n.current.commonAll,
              L10n.current.marketSpecialDragonInstitutionTab,
              L10n.current.marketSpecialDragonHotMoneyTab,
            ],
          ),
        ),
        body: const MaxContentWidth(
          child: TabBarView(
            children: [
              _DragonTigerStockTab(boardType: 'all'),
              _DragonTigerStockTab(boardType: 'org', institution: true),
              _DragonTigerHotMoneyTab(),
            ],
          ),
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
              children: [
                EmptyView(
                  title: L10n.current.marketSpecialNoDragonListedStocks,
                  message: L10n.current.marketSpecialUpdatedAfterClose,
                ),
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
                            data.tradeDate.isEmpty
                                ? L10n.current.marketSpecialLatestTradeDate
                                : data.tradeDate,
                            style: TextStyle(
                              color: palette.muted,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            L10n.current.marketSpecialStockCount(
                              data.stockCount,
                            ),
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
                            label: widget.institution
                                ? L10n.current.marketSpecialInstNetBuy
                                : L10n.current.marketSpecialNetBuyAmount,
                            selected: _byNet,
                            onTap: () => setState(() => _byNet = true),
                          ),
                          AppFilterChip(
                            label: L10n.current.marketSpecialGain,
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
              children: [
                EmptyView(
                  title: L10n.current.marketSpecialNoHotMoneyListed,
                  message: L10n.current.marketSpecialUpdatedAfterClose,
                ),
              ],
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
                            data.tradeDate.isEmpty
                                ? L10n.current.marketSpecialLatestTradeDate
                                : data.tradeDate,
                            style: TextStyle(
                              color: palette.muted,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            L10n.current.marketSpecialHotMoneyCount(
                              items.length,
                            ),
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
          L10n.current.marketSpecialRelatedStockCount(item.rows.length),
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
              L10n.current.marketSpecialNetBuy(Fmt.amount(stock.netValue)),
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
                  tooltip: L10n.current.marketSpecialInstTrading,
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
                  L10n.current.marketSpecialNetBuy(Fmt.amount(stock.netValue)),
                  style: textTheme.bodySmall?.copyWith(color: palette.text),
                ),
                Text(
                  L10n.current.marketSpecialBuyValue(
                    Fmt.amount(stock.buyValue),
                  ),
                  style: textTheme.bodySmall?.copyWith(color: palette.upText),
                ),
                Text(
                  L10n.current.marketSpecialSellValue(
                    Fmt.amount(stock.sellValue),
                  ),
                  style: textTheme.bodySmall?.copyWith(color: palette.downText),
                ),
                if (showOrg && stock.orgNetValue != null)
                  Text(
                    L10n.current.marketSpecialInstNetBuyValue(
                      Fmt.amount(stock.orgNetValue),
                    ),
                    style: textTheme.bodySmall?.copyWith(color: palette.brand),
                  )
                else if (stock.hotRank != null)
                  Text(
                    L10n.current.marketSpecialHeatValue('${stock.hotRank}'),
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
        label: L10n.current.marketSpecialChangePct,
        value: change == null ? '--' : Fmt.percent(change * 100),
        color: tone(change),
      ),
      (
        label: L10n.current.marketSpecialListingReason,
        value: stock.limitReason.isEmpty ? '--' : stock.limitReason,
        color: null,
      ),
      (
        label: L10n.current.marketSpecialStatRange,
        value: L10n.current.marketSpecialDaysCount(stock.rangeDays),
        color: null,
      ),
      (
        label: L10n.current.marketSpecialHotRankTitle,
        value: stock.hotRank == null
            ? '--'
            : L10n.current.marketSpecialRankNumber(stock.hotRank!),
        color: null,
      ),
      (
        label: L10n.current.marketSpecialNetBuyAmount,
        value: netValue == null ? '--' : Fmt.compact(netValue),
        color: tone(netValue),
      ),
      (
        label: L10n.current.marketSpecialNetBuyRatio,
        value: netRate == null || netRate == 0
            ? '--'
            : Fmt.percent(netRate * 100),
        color: netRate == null || netRate == 0 ? palette.muted : tone(netRate),
      ),
      (
        label: L10n.current.marketSpecialBuyAmount,
        value: Fmt.compact(stock.buyValue),
        color: null,
      ),
      (
        label: L10n.current.marketSpecialSellAmount,
        value: Fmt.compact(stock.sellValue),
        color: null,
      ),
      (
        label: L10n.current.marketSpecialTurnoverLabel,
        value: amount == null || amount <= 0 ? '--' : Fmt.compact(amount),
        color: null,
      ),
      (
        label: L10n.current.marketSpecialHotMoneyNetBuy,
        value: hotMoneyNet == null || hotMoneyNet == 0
            ? '--'
            : Fmt.compact(hotMoneyNet),
        color: hotMoneyNet == null || hotMoneyNet == 0
            ? palette.muted
            : tone(hotMoneyNet),
      ),
      if (stock.hotMoneyItemNetValue != null && stock.hotMoneyItemNetValue != 0)
        (
          label: L10n.current.marketSpecialThisHotMoneyNetBuy,
          value: Fmt.compact(stock.hotMoneyItemNetValue!),
          color: tone(stock.hotMoneyItemNetValue),
        ),
      if (stock.hotMoneyItemNetRate != null && stock.hotMoneyItemNetRate != 0)
        (
          label: L10n.current.marketSpecialThisHotMoneyNetBuyRatio,
          value: Fmt.percent(stock.hotMoneyItemNetRate! * 100),
          color: tone(stock.hotMoneyItemNetRate),
        ),
      (
        label: L10n.current.marketSpecialConcepts,
        value: concepts.isEmpty ? '--' : concepts,
        color: null,
      ),
      if (showOrg) ...[
        // 游资榜只有机构净买是常见情况，缺失字段直接不渲染，避免整行 --。
        if (orgNetValue != null && orgNetValue != 0)
          (
            label: L10n.current.marketSpecialInstNetBuy,
            value: Fmt.compact(orgNetValue),
            color: tone(orgNetValue),
          ),
        if (orgNetRate != null && orgNetRate != 0)
          (
            label: L10n.current.marketSpecialInstNetBuyRatio,
            value: Fmt.percent(orgNetRate * 100),
            color: tone(orgNetRate),
          ),
        if (stock.orgBuyNum != null)
          (
            label: L10n.current.marketSpecialInstitutionBuyCount,
            value: L10n.current.marketSpecialInstitutionCount(stock.orgBuyNum!),
            color: null,
          ),
        if (stock.orgSellNum != null)
          (
            label: L10n.current.marketSpecialInstitutionSellCount,
            value: L10n.current.marketSpecialInstitutionCount(
              stock.orgSellNum!,
            ),
            color: null,
          ),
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
              subtitle: L10n.current.marketSpecialDragonSheetSubtitle(
                stock.thscode,
                hotMoneyNet == null ? '--' : Fmt.compact(hotMoneyNet),
              ),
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
                label: Text(L10n.current.marketSpecialOpenStockDetail),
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
          title: Text(L10n.current.marketSpecialHotListTitle),
          bottom: AppTabBar(
            labels: [
              L10n.current.marketSpecialTabSkyrocket,
              L10n.current.marketSpecialTabHotStocks,
              L10n.current.marketSpecialTabHistory,
            ],
          ),
        ),
        body: const MaxContentWidth(
          child: TabBarView(
            children: [
              _HotRankTab(skyrocket: true),
              _HotRankTab(skyrocket: false),
              _HotHistoryTab(),
            ],
          ),
        ),
      ),
    );
  }
}

/// 飙升榜 / 热股榜：同一套榜单 UI，支持日榜与小时榜。
class _HotRankTab extends ConsumerStatefulWidget {
  const _HotRankTab({required this.skyrocket});

  final bool skyrocket;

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

    final emptyTitle = widget.skyrocket
        ? L10n.current.marketSpecialNoSkyrocketData
        : L10n.current.marketSpecialNoHotStockData;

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
                      EmptyView(
                        title: emptyTitle,
                        message: L10n.current.marketSpecialCheckBackLater,
                      ),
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
        helpText: L10n.current.marketSpecialPickHotHistoryDate,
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
                L10n.current.marketSpecialOneYearHistoryAvailable,
                style: textTheme.bodySmall?.copyWith(color: palette.muted),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: pickDate,
                icon: const Icon(Icons.calendar_month_rounded, size: 18),
                label: Text(L10n.current.marketSpecialSelectDate),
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
                    children: [
                      EmptyView(
                        title: L10n.current.marketSpecialNoHotHistoryForDate,
                        message: L10n.current.marketSpecialTryAnotherDay,
                      ),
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
                  L10n.current.marketSpecialHeatValue(
                    Fmt.compact(stock.heat.toDouble()),
                  ),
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
                  L10n.current.marketSpecialTotalRecords(view!.total!),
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
                      children: [
                        const SizedBox(height: 120),
                        EmptyView(
                          title:
                              L10n.current.marketSpecialNoRegulatoryAnomalies,
                          message: L10n
                              .current
                              .marketSpecialUpdatesAfterCloseOnTradingDays,
                        ),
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
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(L10n.current.marketSpecialAbnormalMonitorTitle),
      ),
      body: MaxContentWidth(child: body),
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
    final label = item.monitorLabel.isEmpty
        ? L10n.current.marketSpecialAnomalyFallbackTag
        : item.monitorLabel;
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
                    monitoring
                        ? L10n.current.marketSpecialMonitoringTag(label)
                        : label,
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
      return L10n.current.marketSpecialMonitorRangeUnknown;
    }
    final startText = Fmt.date(DateTime.fromMillisecondsSinceEpoch(start));
    if (end == null) {
      return L10n.current.marketSpecialMonitoringSince(startText);
    }
    final endText = Fmt.date(DateTime.fromMillisecondsSinceEpoch(end));
    return '$startText ~ $endText';
  }
}

/// A 股新股发行阶段身份值（`upcoming` 等）→ 展示名。
String _ipoStatusLabel(String code) => switch (code) {
  'upcoming' => L10n.current.marketSpecialIpoStatusUpcoming,
  'subscribable' => L10n.current.marketSpecialIpoStatusSubscribable,
  'awaiting_listing' => L10n.current.marketSpecialIpoStatusAwaitingListing,
  _ => code,
};

/// A 股新股市场身份值（`sh_sz` / `bj`）→ 展示名。
String _ipoMarketLabel(String code) => switch (code) {
  'sh_sz' => L10n.current.marketSpecialIpoMarketShanghaiShenzhen,
  'bj' => L10n.current.marketSpecialIpoMarketBeijing,
  _ => code,
};

class IpoCalendarView extends ConsumerStatefulWidget {
  const IpoCalendarView({super.key});

  @override
  ConsumerState<IpoCalendarView> createState() => _IpoCalendarViewState();
}

class _IpoCalendarViewState extends ConsumerState<IpoCalendarView> {
  String _market = 'sh_sz';
  String _status = 'upcoming';

  static const _markets = ['sh_sz', 'bj'];
  static const _statuses = ['upcoming', 'subscribable', 'awaiting_listing'];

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
              for (final value in _markets) ...[
                AppFilterChip(
                  label: _ipoMarketLabel(value),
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
              for (final value in _statuses) ...[
                AppFilterChip(
                  label: _ipoStatusLabel(value),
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
                      children: [
                        const SizedBox(height: 96),
                        EmptyView(
                          title: L10n.current.marketSpecialNoIpoAtStage,
                          message:
                              L10n.current.marketSpecialTryAnotherMarketOrStage,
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
                  L10n.current.marketSpecialIpoRowSubtitle(
                    item.thscode,
                    item.subscriptionCode,
                  ),
                  style: textTheme.bodySmall?.copyWith(color: palette.muted),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                L10n.current.marketSpecialSubscriptionDateLabel(
                  item.subscriptionDate,
                ),
                style: textTheme.bodySmall?.copyWith(
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.issuePrice == null
                    ? L10n.current.marketSpecialIssuePriceTbd
                    : L10n.current.marketSpecialIssuePrice(
                        Fmt.price(item.issuePrice),
                      ),
                style: textTheme.bodySmall?.copyWith(color: palette.muted),
              ),
              if (item.listingDate != null) ...[
                const SizedBox(height: 2),
                Text(
                  L10n.current.marketSpecialListingDate(item.listingDate!),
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

/// 港股新股阶段身份值（`subscribable` 等）→ 展示名。
String _hkIpoSectionLabel(String code) => switch (code) {
  'subscribable' => L10n.current.marketSpecialHkIpoSectionSubscribing,
  'awaiting_listing' => L10n.current.marketSpecialHkIpoSectionAwaitingListing,
  'application' => L10n.current.marketSpecialHkIpoSectionApplications,
  _ => code,
};

class HkIpoView extends StatefulWidget {
  const HkIpoView({super.key});

  @override
  State<HkIpoView> createState() => _HkIpoViewState();
}

class _HkIpoViewState extends State<HkIpoView> {
  String _section = 'subscribable';

  static const _sections = ['subscribable', 'awaiting_listing', 'application'];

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
              for (final value in _sections) ...[
                AppFilterChip(
                  label: _hkIpoSectionLabel(value),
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
                        ? L10n.current.marketSpecialNoHkIpoSubscribable
                        : L10n.current.marketSpecialNoHkIpoAwaitingListing,
                    message: L10n.current.marketSpecialNoHkIpoHint,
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
        : (item.issuePrice == null
              ? L10n.current.marketSpecialIpoPriceTbd
              : Fmt.price(item.issuePrice));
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
                    L10n.current.marketSpecialOfferPrice(priceText),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  if (item.entryFee != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      L10n.current.marketSpecialEntryFee(
                        Fmt.price(item.entryFee),
                      ),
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
                      L10n.current.marketSpecialSubscriptionDeadline(
                        item.subscriptionEndDate!,
                      ),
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
                      L10n.current.marketSpecialListingDate(item.listingDate!),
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
              L10n.current.marketSpecialIssueDetailUnavailable,
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
            data: (detail) => Column(
              children: [
                _HkDetailRow(
                  label: L10n.current.marketSpecialOfferPriceRange,
                  value: _hkPriceRange(detail),
                ),
                _HkDetailRow(
                  label: L10n.current.marketSpecialLotSize,
                  value: detail.lotSize == null
                      ? '--'
                      : L10n.current.marketSpecialSharesCount(detail.lotSize!),
                ),
                _HkDetailRow(
                  label: L10n.current.marketSpecialEntryFeeLabel,
                  value: detail.entryFee == null
                      ? '--'
                      : Fmt.price(detail.entryFee),
                ),
                _HkDetailRow(
                  label: L10n.current.marketSpecialSubscriptionDeadlineLabel,
                  value: item.subscriptionEndDate ?? '--',
                ),
                _HkDetailRow(
                  label: L10n.current.marketSpecialListingDateLabel,
                  value: item.listingDate ?? '--',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            L10n.current.marketSpecialIssueDetailDisclaimer,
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
                children: [
                  const SizedBox(height: 96),
                  EmptyView(
                    title: L10n.current.marketSpecialNoFiledApplications,
                    message: L10n.current.marketSpecialFiledApplicationsHint,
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
                            child: Text(L10n.current.marketSpecialPreviousPage),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                            ),
                            child: Text(
                              L10n.current.marketSpecialPageNumber(_page),
                              style: textTheme.labelSmall?.copyWith(
                                color: palette.muted,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: data.hasNext
                                ? () => setState(() => _page += 1)
                                : null,
                            child: Text(L10n.current.marketSpecialNextPage),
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
          title: Text(L10n.current.marketSpecialAuctionTitle),
          bottom: AppTabBar(
            labels: [
              L10n.current.marketSpecialAuctionTabBenchmark,
              L10n.current.marketSpecialAuctionTabOpportunities,
              L10n.current.marketSpecialAuctionTabSnapshot,
            ],
          ),
        ),
        body: MaxContentWidth(
          child: TabBarView(
            children: [
              _AuctionBenchmarkTab(clock: clock),
              const AuctionOpportunitiesView(),
              _AuctionSnapshotTab(clock: clock),
            ],
          ),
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
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AppFilterChip(
                  label: L10n.current.marketSpecialBenchmarkDate(_ymd(date)),
                  selected: false,
                  onTap: _pickDate,
                ),
                if (ref.watch(auctionTradeDateProvider) != null) ...[
                  AppFilterChip(
                    label: L10n.current.marketSpecialAuto,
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
              Padding(
                padding: const EdgeInsets.only(top: 48),
                child: EmptyView(
                  title: L10n.current.marketSpecialNoAuctionBenchmarks,
                  message: L10n.current.marketSpecialNoAuctionBenchmarkHint,
                  icon: Icons.insights_rounded,
                ),
              )
            else ...[
              _AuctionBenchmarkCard(async: async),
              Text(
                L10n.current.marketSpecialAuctionBenchmarkDescription,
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
      showAppNotice(context, L10n.current.marketSpecialEnterAtLeastOneCode);
      return;
    }
    final aShare = _aShareCodes(codes);
    final ignored = codes.length - aShare.length;
    if (aShare.isEmpty) {
      showAppNotice(context, L10n.current.marketSpecialAuctionAShareOnly);
      return;
    }
    if (ignored > 0) {
      showAppNotice(
        context,
        L10n.current.marketSpecialIgnoredNonAShareCodes(ignored),
        success: false,
      );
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
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: L10n.current.marketSpecialAuctionCodeHint,
                    border: const OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _query(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilledButton(
                onPressed: _query,
                child: Text(L10n.current.marketSpecialQuery),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Row(
            children: [
              AppFilterChip(
                label: L10n.current.marketSpecialRealtime,
                selected: _stage == 'live',
                onTap: () => _switchStage('live'),
              ),
              const SizedBox(width: AppSpacing.xs),
              AppFilterChip(
                label: L10n.current.marketSpecialFinalState,
                selected: _stage == 'final',
                onTap: () => _switchStage('final'),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  _isLiveAuctionTime(autoRefreshNow)
                      ? L10n.current.marketSpecialAuctionLiveWindow
                      : L10n.current.marketSpecialAuctionOutsideWindow,
                  textAlign: TextAlign.end,
                  style: textTheme.labelSmall?.copyWith(color: palette.muted),
                ),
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
                      Padding(
                        padding: const EdgeInsets.only(top: 64),
                        child: EmptyView(
                          title: L10n.current.marketSpecialAuctionInputPrompt,
                          message: L10n.current.marketSpecialAuctionInputHint,
                          icon: Icons.gavel_rounded,
                        ),
                      )
                    else if (!snapshot.isReady)
                      Padding(
                        padding: const EdgeInsets.only(top: 64),
                        child: EmptyView(
                          title: L10n.current.marketSpecialAuctionNotReady,
                          message: snapshot.dataStatus.isEmpty
                              ? L10n.current.marketSpecialAuctionSnapshotPending
                              : L10n.current.marketSpecialServerStatus(
                                  snapshot.dataStatus,
                                ),
                        ),
                      )
                    else if (items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 64),
                        child: EmptyView(
                          title: L10n.current.marketSpecialNoAuctionData,
                          message: L10n.current.marketSpecialNoAuctionDataHint,
                        ),
                      )
                    else ...[
                      for (final quote in items) _AuctionRow(quote: quote),
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.lg),
                        child: Text(
                          L10n.current.marketSpecialAuctionSnapshotFootnote,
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
      'live' => L10n.current.marketSpecialLiveSnapshot,
      'final' => L10n.current.marketSpecialFinalOpeningSnapshot,
      _ => L10n.current.marketSpecialSnapshot,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Text(
            L10n.current.marketSpecialSnapshotUpdatedAt(phase, updated),
            style: textTheme.labelSmall?.copyWith(color: palette.muted),
          ),
          const Spacer(),
          Text(
            L10n.current.marketSpecialAShareStockCount(snapshot.items.length),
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
                title: L10n.current.marketSpecialAuctionBenchmarkTitle,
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
                caption: L10n.current.marketSpecialAuctionPriceCaption,
              ),
            ),
            Expanded(
              flex: 2,
              child: _Cell(
                value: pct == null ? '--' : Fmt.percent(pct),
                caption: L10n.current.marketSpecialAuctionChangePct,
                color: _auctionColor(palette, pct),
              ),
            ),
            Expanded(
              flex: 2,
              child: _Cell(
                value: quote.auctionUnmatched == null
                    ? '--'
                    : Fmt.compact(quote.auctionUnmatched),
                caption: L10n.current.marketSpecialUnmatchedCaption,
              ),
            ),
            Expanded(
              flex: 2,
              child: _Cell(
                value: quote.auctionVolumeRatio == null
                    ? '--'
                    : quote.auctionVolumeRatio!.toStringAsFixed(2),
                caption: L10n.current.marketSpecialVolumeRatio,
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
              _AuctionDetailRow(
                L10n.current.marketSpecialAuctionChangePct,
                Fmt.percent(quote.auctionPct),
              ),
              _AuctionDetailRow(
                L10n.current.marketSpecialOpenPrice,
                Fmt.price(quote.openPrice),
              ),
              _AuctionDetailRow(
                L10n.current.marketSpecialPrevClose,
                Fmt.price(quote.preClosePrice),
              ),
              _AuctionDetailRow(
                L10n.current.marketSpecialLastPrice,
                Fmt.price(quote.lastPrice),
              ),
              _AuctionDetailRow(
                L10n.current.marketSpecialAuctionVolumeLabel,
                quote.auctionVolume == null
                    ? '--'
                    : Fmt.compact(quote.auctionVolume),
              ),
              _AuctionDetailRow(
                L10n.current.marketSpecialAuctionAmountLabel,
                quote.auctionAmount == null
                    ? '--'
                    : Fmt.compact(quote.auctionAmount),
              ),
              _AuctionDetailRow(
                L10n.current.marketSpecialUnmatchedVolume,
                quote.auctionUnmatched == null
                    ? '--'
                    : Fmt.compact(quote.auctionUnmatched),
              ),
              _AuctionDetailRow(
                L10n.current.marketSpecialAuctionTurnover,
                Fmt.percent(quote.auctionTurnoverPct),
              ),
              _AuctionDetailRow(
                L10n.current.marketSpecialAuctionYesterdayRatio,
                Fmt.percent(quote.auctionYesterdayRatioPct),
              ),
              _AuctionDetailRow(
                L10n.current.marketSpecialVolumeRatio,
                quote.auctionVolumeRatio?.toStringAsFixed(2) ?? '--',
              ),
              _AuctionDetailRow(
                L10n.current.marketSpecialFloatMarketCap,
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
                  child: Text(L10n.current.marketSpecialOpenStockDetail),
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
