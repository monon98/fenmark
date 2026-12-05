import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/market_indices.dart';
import '../../../core/di/providers.dart';
import '../../../core/models/kline.dart';
import '../../../core/models/quote.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/numeric.dart';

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
      appBar: AppBar(title: Text(widget.title ?? '最近日 K')),
      body: RefreshIndicator(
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
                child: _HeaderRow(code: widget.thscode, label: '日 K'),
              );
            }
            if (index == _bars.length + 1) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Center(
                  child: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : _error != null
                      ? TextButton(
                          onPressed: _loadMore,
                          child: const Text('加载失败，点此重试'),
                        )
                      : Text(
                          _reachedFloor ? '已经到最早一根日 K 了' : '继续下拉加载更早',
                          style: textTheme.bodySmall?.copyWith(
                            color: palette.muted,
                          ),
                        ),
                ),
              );
            }
            return _DayRow(bar: _bars[index - 1]);
          },
        ),
      ),
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({required this.code, required this.label});

  final String code;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: palette.muted);
    return Row(
      children: [
        Expanded(flex: 3, child: Text('日期 · $label', style: style)),
        Expanded(
          flex: 3,
          child: Text('收盘', style: style, textAlign: TextAlign.right),
        ),
        Expanded(
          flex: 4,
          child: Text('涨跌', style: style, textAlign: TextAlign.right),
        ),
        Expanded(
          flex: 3,
          child: Text('成交量', style: style, textAlign: TextAlign.right),
        ),
      ],
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({required this.bar});

  final Quote bar;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final ms = bar.timestamp;
    final date = ms == null
        ? '--'
        : Fmt.date(DateTime.fromMillisecondsSinceEpoch(ms));
    final changePct =
        bar.prevPrice != null && bar.lastPrice != null && bar.prevPrice! != 0
        ? (bar.lastPrice! / bar.prevPrice! - 1) * 100
        : bar.priceChangeRatioPct;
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
