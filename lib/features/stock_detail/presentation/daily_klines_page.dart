import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/market_indices.dart';
import '../../../core/di/providers.dart';
import '../../../core/models/kline.dart';
import '../../../core/models/quote.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/numeric.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/max_content_width.dart';

/// 最近日 K 的独立页面：最新一根在最上，向下滚动不断向更早翻页。
///
/// 与详情页卡片共用 [QuoteRepository.loadHistory]，但这里不做本地图表裁剪，
/// 每次回补 120 个自然日的日线，滚动到底自动追加。
class DailyKlinesPage extends ConsumerStatefulWidget {
  const DailyKlinesPage({super.key, required this.thscode, this.title});

  final String thscode;
  final String? title;

  @override
  ConsumerState<DailyKlinesPage> createState() => _DailyKlinesPageState();
}

class _DailyKlinesPageState extends ConsumerState<DailyKlinesPage> {
  static const Duration _pageSpan = Duration(days: 120);

  final ScrollController _scroll = ScrollController();
  final List<Quote> _bars = <Quote>[];

  bool _loading = false;
  bool _reachedFloor = false;
  Object? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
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
      _reachedFloor = false;
      _error = null;
    });
    await _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || _reachedFloor) {
      return;
    }
    final generation = _generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    final newest = _bars.isEmpty ? null : _bars.first.timestamp;
    final oldest = _bars.isEmpty ? null : _bars.last.timestamp;
    // 第一页从「现在」往前；后续页从当前最老一根的前一天继续往前。
    final end = oldest != null
        ? DateTime.fromMillisecondsSinceEpoch(oldest)
              .subtract(const Duration(days: 1))
        : DateTime.now().add(const Duration(days: 1));
    final start = end.subtract(_pageSpan);
    try {
      final result = await ref
          .read(quoteRepositoryProvider)
          .loadHistory(
            widget.thscode,
            start: start,
            end: end,
            ttl: AppConfig.klineTtl,
            interval: KlineInterval.day,
            isIndex: isMarketIndexCode(widget.thscode),
          );
      if (!mounted || generation != _generation) {
        return;
      }
      final known = <int>{
        for (final bar in _bars)
          if (bar.timestamp != null) bar.timestamp!,
      };
      final fresh =
          result.quotes
              .where(
                (bar) =>
                    bar.timestamp != null &&
                    !known.contains(bar.timestamp) &&
                    (newest == null || bar.timestamp! < newest),
              )
              .toList()
            ..sort((a, b) => b.timestamp!.compareTo(a.timestamp!));
      setState(() {
        if (fresh.isEmpty) {
          _reachedFloor = true;
        } else {
          _bars.addAll(fresh);
          if (fresh.length < 3) {
            _reachedFloor = true;
          }
        }
      });
    } catch (error) {
      if (mounted && generation == _generation) {
        setState(() => _error = error);
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(widget.title ?? L10n.current.stockRecentDataTitle),
      ),
      body: MaxContentWidth(
        child: RefreshIndicator(
          color: palette.brand,
          onRefresh: _reload,
          child: ListView.separated(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            itemCount: _bars.length + 2,
            separatorBuilder: (_, _) => Divider(height: 1, color: palette.line),
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: _HeaderRow(code: widget.thscode),
                );
              }
              if (index == _bars.length + 1) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  child: Center(
                    child: _loading
                        ? const AppSpinner()
                        : _error != null
                        ? TextButton(
                            onPressed: _loadMore,
                            child: Text(L10n.current.stockDailyLoadFailedRetry),
                          )
                        : Text(
                            _reachedFloor
                                ? L10n.current.stockDailyReachedEarliest
                                : L10n.current.stockDailyPullForEarlier,
                            style: textTheme.bodySmall?.copyWith(
                              color: palette.muted,
                            ),
                          ),
                  ),
                );
              }
              // 历史接口不带昨收：用列表里更早一根的收盘补算涨跌。
              return _DayRow(
                bar: _bars[index - 1],
                prevClose: index < _bars.length ? _bars[index].lastPrice : null,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: palette.muted);
    return Row(
      children: [
        Expanded(flex: 3, child: Text(L10n.current.stockColDate, style: style)),
        Expanded(
          flex: 3,
          child: Text(
            L10n.current.stockColClose,
            style: style,
            textAlign: TextAlign.right,
          ),
        ),
        Expanded(
          flex: 4,
          child: Text(
            L10n.current.stockColChange,
            style: style,
            textAlign: TextAlign.right,
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(
            L10n.current.stockVolume,
            style: style,
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}

/// 日 K 行的涨跌幅：历史接口不带昨收，优先用列表里更早一根的收盘，
/// 其次用快照自带的 `prevPrice`，最后回退到接口返回的涨跌幅。
double? dailyChangePct(Quote bar, {double? prevClose}) {
  final base = prevClose ?? bar.prevPrice;
  if (base != null && base != 0 && bar.lastPrice != null) {
    return (bar.lastPrice! / base - 1) * 100;
  }
  return bar.priceChangeRatioPct;
}

class _DayRow extends StatelessWidget {
  const _DayRow({required this.bar, this.prevClose});

  final Quote bar;
  final double? prevClose;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final ms = bar.timestamp;
    final date = ms == null
        ? '--'
        : Fmt.date(DateTime.fromMillisecondsSinceEpoch(ms));
    final changePct = dailyChangePct(bar, prevClose: prevClose);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(date, style: textTheme.bodySmall)),
          Expanded(
            flex: 3,
            child: Text(
              Fmt.price(bar.lastPrice),
              textAlign: TextAlign.right,
              style: tabular(textTheme.bodyMedium),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              changePct == null
                  ? '--'
                  : '${changePct >= 0 ? '+' : ''}${changePct.toStringAsFixed(2)}%',
              textAlign: TextAlign.right,
              style: tabular(
                textTheme.bodyMedium?.copyWith(
                  color: palette.riseFall(changePct),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              Fmt.compact(bar.volume),
              textAlign: TextAlign.right,
              style: tabular(
                textTheme.bodySmall?.copyWith(color: palette.muted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
