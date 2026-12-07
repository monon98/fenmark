import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/market_clock.dart';
import '../../../core/di/providers.dart';
import '../../../core/error/app_error.dart';
import '../../../core/models/special_market.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/special_data_providers.dart';

/// 集合竞价机会视图（集合竞价页「竞价机会」Tab）。
///
/// 数据按「日期 + 市场 + ST」筛选，服务端 `size` 上限 20，触底自动加载下一页；
/// 同一股票可返回多条机会记录（不同异动类型/时间），这里按行平铺展示。
class AuctionOpportunitiesView extends ConsumerStatefulWidget {
  const AuctionOpportunitiesView({super.key});

  @override
  ConsumerState<AuctionOpportunitiesView> createState() =>
      _AuctionOpportunitiesViewState();
}

class _AuctionOpportunitiesViewState
    extends ConsumerState<AuctionOpportunitiesView>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  static const _markets = <String, String>{
    'a_share': '全 A',
    'sh_sz_main': '沪深主板',
    'sh_a': '沪 A',
    'sz_a': '深 A',
    'gem': '创业板',
    'star': '科创板',
  };

  final _scroll = ScrollController();
  final _items = <AuctionOpportunity>[];
  List<String> _dates = const [];
  String? _date;
  String _autoDate = '';
  bool _ready = false;
  String _market = 'a_share';
  bool _excludeSt = false;

  int _page = 1;
  bool _hasNext = true;
  bool _loading = true;
  bool _loadingMore = false;
  AppError? _error;
  int? _total;
  String _mode = '';

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _loadInitial();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  AppError _asAppError(Object error) =>
      error is AppException ? error.error : const UnknownError();

  Future<void> _loadInitial() async {
    try {
      final dates = await ref.read(auctionOpportunityDatesProvider.future);
      if (!mounted) {
        return;
      }
      _dates = dates.dates;
      _autoDate = dates.latestDate.isNotEmpty
          ? dates.latestDate
          : _ymd(MarketClock.tradeDate());
      final shared = ref.read(auctionTradeDateProvider);
      setState(() {
        _date = shared == null ? _autoDate : _ymd(shared);
        _ready = true;
      });
      await _load(reset: true);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = _asAppError(error);
      });
    }
  }

  Future<void> _load({required bool reset}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
        _page = 1;
        _hasNext = true;
        _items.clear();
      });
    } else {
      if (_loadingMore || !_hasNext || _loading) {
        return;
      }
      setState(() => _loadingMore = true);
    }
    try {
      final list = await ref
          .read(hithinkClientProvider)
          .fetchAuctionOpportunities(
            date: _date == null ? null : DateTime.tryParse(_date!),
            market: _market,
            excludeSt: _excludeSt,
            page: _page,
            size: 20,
          );
      if (!mounted) {
        return;
      }
      setState(() {
        _items.addAll(list.items);
        _total = list.total;
        _mode = list.mode;
        _hasNext = list.hasNext;
        _page += 1;
        _loading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = _asAppError(error);
      });
    }
  }

  void _onScroll() {
    if (_scroll.position.extentAfter < 240 &&
        _hasNext &&
        !_loading &&
        !_loadingMore) {
      _load(reset: false);
    }
  }

  void _switchMarket(String market) {
    if (market == _market) {
      return;
    }
    setState(() => _market = market);
    _load(reset: true);
  }

  void _switchExcludeSt(bool exclude) {
    setState(() => _excludeSt = exclude);
    _load(reset: true);
  }

  Future<void> _pickDate() async {
    if (_dates.isEmpty) {
      return;
    }
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppPalette.of(context).panel,
      builder: (sheetContext) {
        final palette = AppPalette.of(sheetContext);
        final textTheme = Theme.of(sheetContext).textTheme;
        final shared = ref.read(auctionTradeDateProvider);
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * 0.6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.xs,
                    AppSpacing.page,
                    AppSpacing.sm,
                  ),
                  child: Text(
                    '选择交易日',
                    style: textTheme.titleSmall?.copyWith(
                      color: palette.text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      ListTile(
                        dense: true,
                        title: const Text('自动（最新交易日）'),
                        trailing: shared == null
                            ? Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: palette.brand,
                              )
                            : null,
                        onTap: () => Navigator.pop(sheetContext, ''),
                      ),
                      for (final date in _dates.reversed)
                        ListTile(
                          dense: true,
                          title: Text(date),
                          trailing: date == _date
                              ? Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: palette.brand,
                                )
                              : null,
                          onTap: () => Navigator.pop(sheetContext, date),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || picked == null) {
      return;
    }
    final notifier = ref.read(auctionTradeDateProvider.notifier);
    if (picked.isEmpty) {
      notifier.state = null;
      return;
    }
    final parsed = DateTime.tryParse(picked);
    if (parsed != null) {
      notifier.state = parsed;
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final shared = ref.watch(auctionTradeDateProvider);
    final effective = shared == null ? _autoDate : _ymd(shared);
    if (_ready && effective.isNotEmpty && effective != _date) {
      _date = effective;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _load(reset: true);
        }
      });
    }
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final count = _total ?? _items.length;
    final modeLabel = switch (_mode) {
      'real_time' => '实时',
      'history' => '历史',
      _ => '--',
    };

    return Column(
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
              AppFilterChip(
                label: _date ?? '选择日期',
                selected: _date != null,
                onTap: _pickDate,
              ),
              const Spacer(),
              Text(
                '$count 条 · $modeLabel',
                style: textTheme.labelSmall?.copyWith(color: palette.muted),
              ),
              IconButton(
                tooltip: '刷新',
                visualDensity: VisualDensity.compact,
                onPressed: () => _load(reset: true),
                icon: const Icon(Icons.refresh_rounded, size: 18),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Align(
            alignment: Alignment.centerLeft,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final entry in _markets.entries) ...[
                    AppFilterChip(
                      label: entry.value,
                      selected: _market == entry.key,
                      onTap: () => _switchMarket(entry.key),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Row(
            children: [
              Text(
                '排除 ST',
                style: textTheme.labelMedium?.copyWith(color: palette.muted),
              ),
              Switch.adaptive(
                value: _excludeSt,
                activeTrackColor: palette.brand,
                onChanged: _switchExcludeSt,
              ),
            ],
          ),
        ),
        Expanded(child: _body(palette)),
      ],
    );
  }

  Widget _body(AppPalette palette) {
    if (_error != null) {
      return ErrorView(error: _error!, onRetry: () => _load(reset: true));
    }
    if (_loading && _items.isEmpty) {
      return const LoadingView();
    }
    if (_items.isEmpty) {
      return const EmptyView(
        title: '没有集合竞价机会',
        message: '当前日期/市场下无匹配记录，试试切换日期或市场',
        icon: Icons.track_changes_rounded,
      );
    }
    return RefreshIndicator(
      color: palette.brand,
      onRefresh: () => _load(reset: true),
      child: ListView.separated(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.xs,
          AppSpacing.page,
          AppSpacing.xxl,
        ),
        itemCount: _items.length + 1,
        separatorBuilder: (_, _) => const SizedBox.shrink(),
        itemBuilder: (context, index) {
          if (index == _items.length) {
            return Padding(
              padding: const EdgeInsets.only(top: AppSpacing.lg),
              child: Center(
                child: _loadingMore
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        _hasNext ? '继续上滑加载更多' : '已加载全部 ${_items.length} 条',
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: palette.muted),
                      ),
              ),
            );
          }
          return _OpportunityRow(
            item: _items[index],
            onTap: () => _showOpportunityDetail(context, _items[index]),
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

String _hhmmss(int? timestamp) {
  if (timestamp == null) {
    return '--';
  }
  final time = DateTime.fromMillisecondsSinceEpoch(timestamp);
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
}

Color _pctColor(AppPalette palette, double? value) =>
    value == null ? palette.muted : (value >= 0 ? palette.up : palette.down);

class _OpportunityRow extends StatelessWidget {
  const _OpportunityRow({required this.item, required this.onTap});

  final AuctionOpportunity item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final warn = item.warnName.isNotEmpty ? item.warnName : item.warnType;
    final muted = textTheme.labelSmall?.copyWith(color: palette.muted);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.name,
                    style: textTheme.bodyMedium?.copyWith(
                      color: palette.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  item.bidChangeRatio == null
                      ? '--'
                      : Fmt.percent(item.bidChangeRatio! * 100),
                  style: textTheme.bodySmall?.copyWith(
                    color: _pctColor(palette, item.bidChangeRatio),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${item.code} · $warn',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: muted,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  '匹配价 ${item.bidPrice == null ? '--' : Fmt.price(item.bidPrice)}',
                  style: muted,
                ),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Text(
                  '竞价额 ${item.bidAmount == null ? '--' : Fmt.compact(item.bidAmount)}',
                  style: muted,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    '昨日成交额 ${item.previousAmount == null ? '--' : Fmt.compact(item.previousAmount)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: muted,
                  ),
                ),
                Text(_hhmmss(item.warnTimestamp), style: muted),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

void _showOpportunityDetail(BuildContext context, AuctionOpportunity item) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: AppPalette.of(context).panel,
    builder: (sheetContext) {
      final palette = AppPalette.of(sheetContext);
      final textTheme = Theme.of(sheetContext).textTheme;
      final warn = item.warnName.isNotEmpty ? item.warnName : item.warnType;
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
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: textTheme.titleMedium?.copyWith(
                            color: palette.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${item.code} · ${_hhmmss(item.warnTimestamp)}',
                          style: textTheme.bodySmall?.copyWith(
                            color: palette.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    item.bidChangeRatio == null
                        ? '--'
                        : Fmt.percent(item.bidChangeRatio! * 100),
                    style: textTheme.headlineSmall?.copyWith(
                      color: _pctColor(palette, item.bidChangeRatio),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              _DetailRow('机会类型', warn),
              _DetailRow('匹配价', Fmt.price(item.bidPrice)),
              _DetailRow(
                '竞价金额',
                item.bidAmount == null ? '--' : Fmt.compact(item.bidAmount),
              ),
              _DetailRow(
                '昨日成交额',
                item.previousAmount == null
                    ? '--'
                    : Fmt.compact(item.previousAmount),
              ),
              _DetailRow(
                '竞价量 / 昨日量',
                '${item.bidVolume == null ? '--' : Fmt.compact(item.bidVolume)}'
                    ' / ${item.previousVolume == null ? '--' : Fmt.compact(item.previousVolume)}',
              ),
              if (item.explain != null && item.explain!.isNotEmpty)
                _DetailRow('说明', item.explain!),
              if (item.grade != null && item.grade!.isNotEmpty)
                _DetailRow('评级', item.grade!),
              _DetailRow(
                '关联板块',
                item.relatedBlock == null ? '--' : '${item.relatedBlock}',
              ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    context.push('/stock/${item.thscode}');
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

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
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
                color: palette.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
