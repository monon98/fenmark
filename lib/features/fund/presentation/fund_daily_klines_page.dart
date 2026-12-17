import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/error/app_error.dart';
import '../../../core/models/kline.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/numeric.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/max_content_width.dart';

/// 场内基金历史日线（仅 ETF 有数据）：最新一根在最上，向下滚动不断向更早翻页。
class FundDailyKlinesPage extends ConsumerStatefulWidget {
  const FundDailyKlinesPage({super.key, required this.thscode});

  final String thscode;

  @override
  ConsumerState<FundDailyKlinesPage> createState() =>
      _FundDailyKlinesPageState();
}

class _FundDailyKlinesPageState extends ConsumerState<FundDailyKlinesPage> {
  static const Duration _pageSpan = Duration(days: 180);
  static const int _maxYears = 5;

  final ScrollController _scroll = ScrollController();
  final List<Kline> _bars = <Kline>[];

  DateTime? _cursor;
  late final DateTime _floor;
  bool _loading = false;
  bool _reachedFloor = false;
  Object? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _floor = DateTime.now().subtract(const Duration(days: 365 * _maxYears));
    _cursor = DateTime.now();
    _scroll.addListener(_onScroll);
    _loadMore();
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) {
      return;
    }
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 240) {
      _loadMore();
    }
  }

  Future<void> _reload() async {
    setState(() {
      _generation++;
      _bars.clear();
      _cursor = DateTime.now();
      _reachedFloor = false;
      _error = null;
    });
    await _loadMore();
  }

  Future<void> _loadMore() async {
    final cursor = _cursor;
    if (_loading || _reachedFloor || cursor == null) {
      return;
    }
    final generation = _generation;
    final start = cursor.subtract(_pageSpan);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final window = await ref
          .read(hithinkClientProvider)
          .fetchFundPriceHistory(widget.thscode, start: start, end: cursor);
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        _bars
          ..addAll(window)
          ..sort((a, b) => a.dateMs.compareTo(b.dateMs));
        _cursor = start;
        _reachedFloor = !start.isAfter(_floor) || window.isEmpty;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final error = _error;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.fundDailyKlinesTitle)),
      body: MaxContentWidth(
        child: RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.all(AppSpacing.lg),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: EmptyView(
                    title: l10n.commonLoadFailed,
                    message: error is AppException
                        ? error.error.userMessage
                        : l10n.fundDailyKlinesErrorOnlyEtf,
                  ),
                ),
              if (_bars.isEmpty && !_loading)
                EmptyView(
                  title: l10n.fundDailyKlinesEmptyTitle,
                  message: l10n.fundDailyKlinesEmptyMessage,
                )
              else ...[
                const _FundKlineHeaderRow(),
                for (var i = _bars.length - 1; i >= 0; i--)
                  _FundKlineRow(
                    bar: _bars[i],
                    prevClose: i > 0 ? _bars[i - 1].closePrice : null,
                  ),
              ],
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                  child: LoadingView(),
                )
              else if (_reachedFloor && _bars.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  child: Text(
                    l10n.fundDailyKlinesReachedFloor(_maxYears),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: palette.muted),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FundKlineHeaderRow extends StatelessWidget {
  const _FundKlineHeaderRow();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: palette.muted);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(l10n.fundKlineDate, style: style)),
          Expanded(
            flex: 3,
            child: Text(
              l10n.fundKlineClose,
              style: style,
              textAlign: TextAlign.right,
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              l10n.fundKlineChange,
              style: style,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

class _FundKlineRow extends StatelessWidget {
  const _FundKlineRow({required this.bar, required this.prevClose});

  final Kline bar;
  final double? prevClose;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final close = bar.closePrice;
    final change = (close == null || prevClose == null)
        ? null
        : close - prevClose!;
    final pct = (change == null || prevClose == null || prevClose == 0)
        ? null
        : change / prevClose! * 100;
    final color = palette.riseFall(change);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              Fmt.date(bar.date),
              style: textTheme.bodyMedium?.copyWith(
                color: palette.textSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              Fmt.price(close),
              textAlign: TextAlign.right,
              style: tabular(
                textTheme.bodyMedium?.copyWith(
                  color: palette.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              '${Fmt.change(change)}  ${Fmt.percent(pct)}',
              textAlign: TextAlign.right,
              style: tabular(textTheme.bodyMedium?.copyWith(color: color)),
            ),
          ),
        ],
      ),
    );
  }
}
