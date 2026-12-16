import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/app_tab_bar.dart';
import '../../../shared/widgets/auto_refresh.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/top_toast.dart';
import '../application/index_overview_provider.dart';
import '../../../shared/widgets/max_content_width.dart';

/// 指数总览的排序方式。
enum IndexSort {
  changeRatio('涨跌幅'),
  turnover('成交额'),
  name('名称');

  const IndexSort(this.label);

  final String label;
}

/// 指数总览：同花顺指数目录（行业/概念/地域三个板块）+ 批量快照。
///
/// 目录接口用 `tag` 分板块、没有分页，所以每个板块本地搜索/排序。
/// 每个板块最多 390 个代码，拼起来约 4.7KB，小于快照 URL 上限，
/// 一次请求即可拿到全部行情（`docs/api-contract.md` §1.4）。
class IndexOverviewPage extends StatelessWidget {
  const IndexOverviewPage({super.key, this.clock});

  /// 时间源，测试注入用；默认系统时钟。
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: IndexBoard.values.length,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: const Text('指数总览'),
          bottom: AppTabBar(
            labels: [for (final board in IndexBoard.values) board.label],
          ),
        ),
        body: MaxContentWidth(
          child: TabBarView(
            children: [
              for (final board in IndexBoard.values)
                _BoardView(board: board, clock: clock),
            ],
          ),
        ),
      ),
    );
  }
}

class _BoardView extends ConsumerStatefulWidget {
  const _BoardView({required this.board, this.clock});

  final IndexBoard board;
  final DateTime Function()? clock;

  @override
  ConsumerState<_BoardView> createState() => _BoardViewState();
}

class _BoardViewState extends ConsumerState<_BoardView>
    with AutomaticKeepAliveClientMixin, AutoRefreshMixin<_BoardView> {
  final _controller = TextEditingController();
  String _keyword = '';
  IndexSort _sort = IndexSort.changeRatio;

  /// 排序方向：涨跌幅/成交额默认从大到小，名称默认 A→Z。
  bool _descending = true;

  @override
  bool get wantKeepAlive => true;

  @override
  DateTime get autoRefreshNow => widget.clock?.call() ?? DateTime.now();

  /// TabBarView 里被保活的非当前板块不会收到 TickerMode 关闭，这里显式只让
  /// 当前选中的板块刷新，避免 4 个板块同时每 10 秒各打一轮批量快照。
  bool get _isActiveBoard {
    final controller = DefaultTabController.maybeOf(context);
    return controller == null || controller.index == widget.board.index;
  }

  @override
  Future<void> onAutoRefresh() async {
    if (!mounted || !_isActiveBoard) {
      return;
    }
    await ref
        .read(indexOverviewProvider(widget.board).notifier)
        .refreshQuotes();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final palette = AppPalette.of(context);
    final async = ref.watch(indexOverviewProvider(widget.board));
    return async.when(
      skipLoadingOnReload: true,
      loading: () => const LoadingView(message: '正在加载板块行情…'),
      error: (error, _) => ErrorView(
        error: error is AppException ? error.error : const NetworkError(),
        onRetry: () {
          ref.invalidate(indexCatalogProvider(widget.board));
          ref.invalidate(indexOverviewProvider(widget.board));
        },
      ),
      data: (rows) {
        final keyword = _keyword.trim();
        final filtered = keyword.isEmpty
            ? rows
            : rows
                  .where(
                    (row) =>
                        row.name.contains(keyword) ||
                        row.thscode.toUpperCase().contains(
                          keyword.toUpperCase(),
                        ),
                  )
                  .toList();
        final sorted = _sorted(filtered);
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.md,
                AppSpacing.page,
                0,
              ),
              child: AppSearchField(
                controller: _controller,
                hintText: '搜索${widget.board.label}名称或代码',
                onChanged: (value) => setState(() => _keyword = value),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.md,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  for (final sort in IndexSort.values)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: AppFilterChip(
                        // 选中的排序带方向箭头：再点一次切换正序/逆序。
                        label:
                            '${sort.label}${_sort == sort ? (_descending ? ' ↓' : ' ↑') : ''}',
                        selected: _sort == sort,
                        onTap: () => setState(() => _selectSort(sort)),
                      ),
                    ),
                  const Spacer(),
                  Text(
                    '${sorted.length} 只',
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  try {
                    await ref
                        .read(indexOverviewProvider(widget.board).notifier)
                        .refresh();
                  } catch (error) {
                    if (!context.mounted) {
                      return;
                    }
                    final message = error is AppException
                        ? error.error.userMessage
                        : '刷新失败，请稍后重试';
                    showAppNotice(context, message, success: false);
                  }
                },
                child: sorted.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          const SizedBox(height: 80),
                          EmptyView(
                            title: '没有匹配的指数',
                            message: keyword.isEmpty
                                ? '这个板块暂无指数，下拉可重试。'
                                : '换个关键词试试，或清空搜索查看全部。',
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: AppSpacing.page,
                            ),
                            child: _GuideCard(),
                          ),
                        ],
                      )
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          0,
                          AppSpacing.page,
                          AppSpacing.xxl,
                        ),
                        itemCount: sorted.length + 2,
                        separatorBuilder: (_, index) =>
                            index < sorted.length - 1
                            ? Divider(height: 1, color: palette.line)
                            : const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, index) {
                          if (index == sorted.length) {
                            return const _GuideCard();
                          }
                          if (index == sorted.length + 1) {
                            return const _AboutDataCard();
                          }
                          final row = sorted[index];
                          return _IndexRow(
                            row: row,
                            onTap: () => context.push('/stock/${row.thscode}'),
                          );
                        },
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _selectSort(IndexSort sort) {
    if (_sort == sort) {
      _descending = !_descending;
      return;
    }
    _sort = sort;
    // 名称从小到大更符合查找习惯；数值类默认从大到小（涨幅榜/成交额榜）。
    _descending = sort != IndexSort.name;
  }

  List<IndexOverviewRow> _sorted(List<IndexOverviewRow> rows) {
    final sorted = [...rows];
    switch (_sort) {
      // 统一按「小→大」排，方向只由 _descending 决定；空值始终沉底。
      case IndexSort.changeRatio:
        sorted.sort((a, b) {
          final left = a.changeRatioPct;
          final right = b.changeRatioPct;
          if (left == null) {
            return right == null ? 0 : 1;
          }
          if (right == null) {
            return -1;
          }
          return left.compareTo(right);
        });
      case IndexSort.turnover:
        sorted.sort((a, b) {
          final left = a.turnover;
          final right = b.turnover;
          if (left == null) {
            return right == null ? 0 : 1;
          }
          if (right == null) {
            return -1;
          }
          return left.compareTo(right);
        });
      case IndexSort.name:
        sorted.sort((a, b) => a.name.compareTo(b.name));
    }
    final withValue = <IndexOverviewRow>[];
    final withoutValue = <IndexOverviewRow>[];
    for (final row in sorted) {
      final missing = switch (_sort) {
        IndexSort.changeRatio => row.changeRatioPct == null,
        IndexSort.turnover => row.turnover == null,
        IndexSort.name => false,
      };
      (missing ? withoutValue : withValue).add(row);
    }
    return [...(_descending ? withValue.reversed : withValue), ...withoutValue];
  }
}

/// 一行指数：左名称/代码，右点位/涨跌幅/成交额。
class _IndexRow extends StatelessWidget {
  const _IndexRow({required this.row, required this.onTap});

  final IndexOverviewRow row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final quote = row.quote;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    row.thscode,
                    style: textTheme.labelSmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Fmt.price(quote?.lastPrice),
                  style: textTheme.bodyMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                ChangeBadge(
                  change: quote?.priceChange,
                  pct: quote?.priceChangeRatioPct,
                  compact: true,
                ),
              ],
            ),
            const SizedBox(width: AppSpacing.md),
            SizedBox(
              width: 64,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '成交额',
                    style: textTheme.labelSmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    Fmt.amount(quote?.turnover),
                    textAlign: TextAlign.end,
                    style: textTheme.labelSmall,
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

/// 「指数使用说明」：指数与个股的数据口径差异集中在这里。
class _GuideCard extends StatelessWidget {
  const _GuideCard();

  @override
  Widget build(BuildContext context) {
    return const SectionCard(
      title: '指数使用说明',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _GuideLine('交易时段行情每 10 秒自动刷新；盘前与休市时不刷新，可能延迟 1 个交易日。'),
          _GuideLine('指数 K 线只支持日线（接口限制），周/月 K 由日线聚合。'),
          _GuideLine('成分股一次最多返回 300 条，列表行情按一次批量快照拉取。'),
          _GuideLine('点按任意一行进入指数详情，可看盘口、K 线与指数成分股。'),
        ],
      ),
    );
  }
}

class _GuideLine extends StatelessWidget {
  const _GuideLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: palette.textSecondary,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: palette.textSecondary, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

/// 「关于数据」：数据来源与免责声明。
class _AboutDataCard extends StatelessWidget {
  const _AboutDataCard();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: AppSpacing.md),
      child: SectionCard(
        title: '关于数据',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _GuideLine('行情由同花顺金融数据 API 提供，可能存在延迟，仅供参考，不构成投资建议。'),
            _GuideLine('指数目录由上游固定维护，新指数要等上游更新后才会出现。'),
          ],
        ),
      ),
    );
  }
}
