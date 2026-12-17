import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/auto_refresh.dart';
import '../../../shared/widgets/numeric.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/index_constituents_provider.dart';
import '../../../shared/widgets/max_content_width.dart';
import '../../../l10n/l10n.dart';

/// 指数成分股：可搜索过滤，点一行进入个股详情。
class IndexConstituentsPage extends ConsumerStatefulWidget {
  const IndexConstituentsPage({super.key, required this.thscode, this.clock});

  final String thscode;

  /// 时间源，测试注入用；默认系统时钟。
  final DateTime Function()? clock;

  @override
  ConsumerState<IndexConstituentsPage> createState() =>
      _IndexConstituentsPageState();
}

class _IndexConstituentsPageState extends ConsumerState<IndexConstituentsPage>
    with AutoRefreshMixin<IndexConstituentsPage> {
  final _controller = TextEditingController();
  String _keyword = '';

  @override
  DateTime get autoRefreshNow => widget.clock?.call() ?? DateTime.now();

  @override
  Future<void> onAutoRefresh() async {
    if (!mounted) {
      return;
    }
    await ref
        .read(indexConstituentQuotesProvider(widget.thscode).notifier)
        .refreshQuotes();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final async = ref.watch(indexConstituentsProvider(widget.thscode));
    // 行情是增强信息：加载中/失败都只显示「--」，不影响成分股列表。
    final quotesAsync = ref.watch(
      indexConstituentQuotesProvider(widget.thscode),
    );
    final quotes = quotesAsync.valueOrNull;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(
          L10n.current.marketSpecialIndexConstituentsTitle(widget.thscode),
        ),
      ),
      body: MaxContentWidth(
        child: async.when(
          loading: () => const LoadingView(),
          error: (error, _) => ErrorView(
            error: error is AppError ? error : const NetworkError(),
            onRetry: () =>
                ref.invalidate(indexConstituentsProvider(widget.thscode)),
          ),
          data: (items) {
            final keyword = _keyword.trim();
            final filtered = keyword.isEmpty
                ? items
                : items
                      .where(
                        (item) =>
                            item.name.contains(keyword) ||
                            item.thscode.contains(keyword.toUpperCase()) ||
                            (item.ticker ?? '').contains(keyword),
                      )
                      .toList();
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.md,
                    AppSpacing.page,
                    AppSpacing.sm,
                  ),
                  child: AppSearchField(
                    controller: _controller,
                    hintText: L10n.current
                        .marketSpecialIndexConstituentsSearchHint(items.length),
                    onChanged: (value) => setState(() => _keyword = value),
                  ),
                ),
                if (quotesAsync.isLoading && !quotesAsync.hasValue)
                  const LinearProgressIndicator(minHeight: 2),
                Expanded(
                  child: filtered.isEmpty
                      ? EmptyView(
                          title:
                              L10n.current.marketSpecialNoMatchingConstituents,
                          icon: Icons.search_off_rounded,
                        )
                      : ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              Divider(color: palette.line, height: 1),
                          itemBuilder: (context, index) {
                            final item = filtered[index];
                            final quote = quotes?[item.thscode];
                            return ListTile(
                              dense: true,
                              title: Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                item.thscode,
                                style: TextStyle(color: palette.muted),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (quote != null) ...[
                                    Text(
                                      Fmt.price(quote.lastPrice),
                                      style: tabular(
                                        TextStyle(
                                          fontSize: 13,
                                          color: palette.text,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    ChangeBadge(
                                      change: quote.priceChange,
                                      pct: quote.priceChangeRatioPct,
                                      compact: true,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                  ],
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: palette.muted,
                                  ),
                                ],
                              ),
                              onTap: () =>
                                  context.push('/stock/${item.thscode}'),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
