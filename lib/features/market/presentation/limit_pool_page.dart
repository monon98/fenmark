import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/special_market.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/limit_pool_providers.dart';

/// 涨跌停池：涨停 / 跌停 / 炸板三个 Tab，按交易日分页展示。
class LimitPoolPage extends StatelessWidget {
  const LimitPoolPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('涨跌停池'),
          bottom: const TabBar(
            tabs: [
              Tab(text: '涨停池'),
              Tab(text: '跌停池'),
              Tab(text: '炸板池'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [_PoolTab.up(), _PoolTab.down(), _PoolTab.breakBoard()],
        ),
      ),
    );
  }
}

enum _PoolKind { up, down, breakBoard }

class _PoolTab extends ConsumerStatefulWidget {
  const _PoolTab._(this.kind);

  const _PoolTab.up() : this._(_PoolKind.up);
  const _PoolTab.down() : this._(_PoolKind.down);
  const _PoolTab.breakBoard() : this._(_PoolKind.breakBoard);

  final _PoolKind kind;

  @override
  ConsumerState<_PoolTab> createState() => _PoolTabState();
}

class _PoolTabState extends ConsumerState<_PoolTab>
    with AutomaticKeepAliveClientMixin {
  int _page = 1;

  @override
  bool get wantKeepAlive => true;

  Future<void> _refresh() async {
    try {
      switch (widget.kind) {
        case _PoolKind.up:
          ref.invalidate(limitUpPoolProvider(_page));
          await ref.read(limitUpPoolProvider(_page).future);
        case _PoolKind.down:
          ref.invalidate(limitDownPoolProvider(_page));
          await ref.read(limitDownPoolProvider(_page).future);
        case _PoolKind.breakBoard:
          ref.invalidate(limitBreakPoolProvider(_page));
          await ref.read(limitBreakPoolProvider(_page).future);
      }
    } catch (_) {
      // 错误由 ErrorView 渲染，下拉刷新只需要结束。
    }
  }

  void _go(int page) => setState(() => _page = page);

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return switch (widget.kind) {
      _PoolKind.up => _buildList<LimitUpPoolItem>(
        provider: limitUpPoolProvider(_page),
        buildRow: (item) => _UpRow(item: item),
      ),
      _PoolKind.down => _buildList<LimitDownPoolItem>(
        provider: limitDownPoolProvider(_page),
        buildRow: (item) => _DownRow(item: item),
      ),
      _PoolKind.breakBoard => _buildList<LimitBreakPoolItem>(
        provider: limitBreakPoolProvider(_page),
        buildRow: (item) => _BreakRow(item: item),
      ),
    };
  }

  Widget _buildList<T>({
    required ProviderListenable<AsyncValue<MarketPoolPage<T>>> provider,
    required Widget Function(T item) buildRow,
  }) {
    final palette = AppPalette.of(context);
    return RefreshIndicator(
      color: palette.brand,
      onRefresh: _refresh,
      child: switch (ref.watch(provider)) {
        AsyncLoading() => const Center(child: CircularProgressIndicator()),
        AsyncError(:final error) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.page),
          children: [ErrorView(error: _asAppError(error), onRetry: _refresh)],
        ),
        AsyncValue(:final value?) when value.items.isEmpty => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.page),
          children: const [
            EmptyView(title: '最近交易日暂无数据', message: '非交易日或数据未就绪，可点按重试。'),
          ],
        ),
        AsyncValue(:final value?) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          children: [
            Text(
              '共 ${value.total} 只 · 最近交易日数据',
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: palette.muted),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final item in value.items) ...[
              buildRow(item),
              Divider(height: 1, color: palette.line),
            ],
            const SizedBox(height: AppSpacing.md),
            _Pagination(
              page: value.page,
              pages: value.pages,
              onPrev: value.page > 1 ? () => _go(value.page - 1) : null,
              onNext: value.page < value.pages
                  ? () => _go(value.page + 1)
                  : null,
            ),
          ],
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Pagination extends StatelessWidget {
  const _Pagination({
    required this.page,
    required this.pages,
    this.onPrev,
    this.onNext,
  });

  final int page;
  final int pages;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        OutlinedButton(onPressed: onPrev, child: const Text('上一页')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            pages <= 0 ? '—' : '$page / $pages',
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: palette.muted),
          ),
        ),
        OutlinedButton(onPressed: onNext, child: const Text('下一页')),
      ],
    );
  }
}

class _UpRow extends StatelessWidget {
  const _UpRow({required this.item});

  final LimitUpPoolItem item;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => context.push('/stock/${item.thscode}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        item.ticker,
                        style: textTheme.bodySmall?.copyWith(
                          color: palette.muted,
                        ),
                      ),
                      if (item.isSt) ...[
                        const SizedBox(width: AppSpacing.xs),
                        _Tag(text: 'ST', color: palette.warning),
                      ],
                      if (item.isNew) ...[
                        const SizedBox(width: AppSpacing.xs),
                        _Tag(text: '新股', color: palette.brand),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (item.continueDayText.isNotEmpty) item.continueDayText,
                      if (item.limitUpTime.isNotEmpty) '${item.limitUpTime} 封板',
                      if (item.limitUpReason != null) item.limitUpReason!,
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(color: palette.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Fmt.price(item.lastPrice),
                  style: textTheme.titleSmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  Fmt.percent(item.changePct),
                  style: textTheme.bodySmall?.copyWith(
                    color: _pctColor(palette, item.changePct),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  '封单 ${Fmt.amount(item.sealMoney)}',
                  style: textTheme.labelSmall?.copyWith(color: palette.muted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DownRow extends StatelessWidget {
  const _DownRow({required this.item});

  final LimitDownPoolItem item;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => context.push('/stock/${item.thscode}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _NameLine(name: item.name, ticker: item.ticker),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (item.firstLimitTime.isNotEmpty)
                        '首次 ${item.firstLimitTime}',
                      if (item.lastLimitTime.isNotEmpty)
                        '最后 ${item.lastLimitTime}',
                      if (item.turnoverRatioPct != null)
                        '换手 ${Fmt.percent(item.turnoverRatioPct)}',
                    ].join(' · '),
                    style: textTheme.bodySmall?.copyWith(color: palette.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(Fmt.price(item.lastPrice), style: textTheme.titleSmall),
                Text(
                  Fmt.percent(item.changePct),
                  style: textTheme.bodySmall?.copyWith(
                    color: _pctColor(palette, item.changePct),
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

class _BreakRow extends StatelessWidget {
  const _BreakRow({required this.item});

  final LimitBreakPoolItem item;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => context.push('/stock/${item.thscode}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _NameLine(name: item.name, ticker: item.ticker),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (item.openTimes != null) '开板 ${item.openTimes} 次',
                      if (item.firstSealTime != null)
                        '首封 ${item.firstSealTime}',
                      if (item.lastSealTime != null) '最后 ${item.lastSealTime}',
                    ].join(' · '),
                    style: textTheme.bodySmall?.copyWith(color: palette.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(Fmt.price(item.lastPrice), style: textTheme.titleSmall),
                Text(
                  Fmt.percent(item.changePct),
                  style: textTheme.bodySmall?.copyWith(
                    color: _pctColor(palette, item.changePct),
                  ),
                ),
                Text(
                  '成交 ${Fmt.amount(item.turnover)}',
                  style: textTheme.labelSmall?.copyWith(color: palette.muted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NameLine extends StatelessWidget {
  const _NameLine({required this.name, required this.ticker});

  final String name;
  final String ticker;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Flexible(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          ticker,
          style: textTheme.bodySmall?.copyWith(color: palette.muted),
        ),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.smAll,
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: color, fontSize: 10),
      ),
    );
  }
}

Color _pctColor(AppPalette palette, double? pct) {
  if (pct == null) return palette.muted;
  if (pct > 0) return palette.up;
  if (pct < 0) return palette.down;
  return palette.muted;
}

AppError _asAppError(Object error) =>
    error is AppException ? error.error : const UnknownError();
