import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/special_market.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/limit_pool_providers.dart';
import '../application/special_trade_date_provider.dart';
import 'trade_date_picker.dart';

/// 涨跌停池的单个 Tab：涨停 / 跌停 / 炸板，按交易日分页展示。
enum LimitPoolKind { up, down, breakBoard }

class LimitPoolTab extends ConsumerStatefulWidget {
  const LimitPoolTab._(this.kind);

  const LimitPoolTab.up() : this._(LimitPoolKind.up);
  const LimitPoolTab.down() : this._(LimitPoolKind.down);
  const LimitPoolTab.breakBoard() : this._(LimitPoolKind.breakBoard);

  final LimitPoolKind kind;

  @override
  ConsumerState<LimitPoolTab> createState() => LimitPoolTabState();
}

class LimitPoolTabState extends ConsumerState<LimitPoolTab>
    with AutomaticKeepAliveClientMixin {
  int _page = 1;

  @override
  bool get wantKeepAlive => true;

  Future<void> _refresh() async {
    try {
      switch (widget.kind) {
        case LimitPoolKind.up:
          ref.invalidate(limitUpPoolProvider(_page));
          await ref.read(limitUpPoolProvider(_page).future);
        case LimitPoolKind.down:
          ref.invalidate(limitDownPoolProvider(_page));
          await ref.read(limitDownPoolProvider(_page).future);
        case LimitPoolKind.breakBoard:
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
    // 切换交易日后回到第 1 页，避免旧页码超出新交易日的总页数。
    ref.listen<DateTime?>(specialTradeDateProvider, (_, _) {
      if (_page != 1) setState(() => _page = 1);
    });
    return switch (widget.kind) {
      LimitPoolKind.up => _buildList<LimitUpPoolItem>(
        provider: limitUpPoolProvider(_page),
        buildRow: (item) => _UpRow(item: item),
      ),
      LimitPoolKind.down => _buildList<LimitDownPoolItem>(
        provider: limitDownPoolProvider(_page),
        buildRow: (item) => _DownRow(item: item),
      ),
      LimitPoolKind.breakBoard => _buildList<LimitBreakPoolItem>(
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
        AsyncLoading() => const LoadingView(message: '正在加载涨跌停数据…'),
        AsyncError(:final error) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.page),
          children: [
            const TradeDatePicker(),
            const SizedBox(height: AppSpacing.lg),
            ErrorView(error: _asAppError(error), onRetry: _refresh),
          ],
        ),
        AsyncValue(:final value?) when value.items.isEmpty => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.page),
          children: const [
            TradeDatePicker(),
            SizedBox(height: AppSpacing.lg),
            EmptyView(title: '所选交易日暂无数据', message: '换一个交易日或稍后重试。'),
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
            const TradeDatePicker(),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '共 ${value.total} 只',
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
        _ => const LoadingView(message: '正在加载涨跌停数据…'),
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
      onTap: () => _showUpDetail(context, item),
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
                        child: GestureDetector(
                          onTap: () => context.push('/stock/${item.thscode}'),
                          child: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      GestureDetector(
                        onTap: () => context.push('/stock/${item.thscode}'),
                        child: Text(
                          item.ticker,
                          style: textTheme.bodySmall?.copyWith(
                            color: palette.muted,
                          ),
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

/// 涨停池行点击后弹出的完整字段（不跳转详情）。
Future<void> _showUpDetail(BuildContext context, LimitUpPoolItem item) {
  final palette = AppPalette.of(context);
  final textTheme = Theme.of(context).textTheme;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  item.ticker,
                  style: textTheme.bodyMedium?.copyWith(color: palette.muted),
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
            const SizedBox(height: AppSpacing.md),
            _DetailRow(label: '现价', value: Fmt.price(item.lastPrice)),
            _DetailRow(
              label: '涨跌幅',
              value: Fmt.percent(item.changePct),
              color: _pctColor(palette, item.changePct),
            ),
            _DetailRow(
              label: '涨停时间',
              value: item.limitUpTime.isEmpty ? '--' : item.limitUpTime,
            ),
            _DetailRow(
              label: '开板次数',
              value: item.openTimes == null ? '--' : '${item.openTimes} 次',
            ),
            _DetailRow(
              label: '连板',
              value: item.continueDayText.isEmpty ? '--' : item.continueDayText,
            ),
            _DetailRow(
              label: '连板计数',
              value: item.continueDayCnt == null
                  ? '--'
                  : '${item.continueDayCnt} 板',
            ),
            _DetailRow(label: '封单额', value: Fmt.amount(item.sealMoney)),
            _DetailRow(label: '峰值封单', value: Fmt.amount(item.maxSealMoney)),
            _DetailRow(label: '涨停原因', value: item.limitUpReason ?? '--'),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonal(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  context.push('/stock/${item.thscode}');
                },
                child: const Text('进入个股详情'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(
              label,
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: textTheme.bodyMedium?.copyWith(
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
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
                        '换手 ${Fmt.ratio(item.turnoverRatioPct)}',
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
                      if (item.turnoverRatioPct != null)
                        '换手 ${Fmt.ratio(item.turnoverRatioPct)}',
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
