import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/market_clock.dart';
import '../../../core/models/special_market.dart' hide AbnormalMonitorPage;
import '../../../core/utils/formatters.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/app_tab_bar.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/special_data_providers.dart';
import 'special_data_pages.dart';
import '../../../shared/widgets/top_toast.dart';
import '../../../shared/widgets/max_content_width.dart';

/// 异动专题：监控 / 当日解读 / 历史回顾，合并「异动监控」与「异动解读」入口。
class AnomalyPage extends StatelessWidget {
  const AnomalyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Text(L10n.current.marketSpecialAnomalyTitle),
          bottom: AppTabBar(
            labels: [
              L10n.current.marketSpecialAnomalyTabMonitor,
              L10n.current.marketSpecialAnomalyTabDaily,
              L10n.current.marketSpecialAnomalyTabHistory,
            ],
          ),
        ),
        body: MaxContentWidth(
          child: TabBarView(
            children: const [
              AbnormalMonitorPage(embedded: true),
              DailyAnomalyTab(),
              HistoryAnomalyTab(),
            ],
          ),
        ),
      ),
    );
  }
}

/// 当日解读的筛选标签：(上游身份值, 展示名)。
List<(String, String)> _dailyTags() => [
  ('', L10n.current.commonAll),
  ('LIMIT_UP', L10n.current.marketSpecialTagLimitUp),
  ('LIMIT_DOWN', L10n.current.marketSpecialTagLimitDown),
  ('SHARP_RISE', L10n.current.marketSpecialTagSharpRise),
  ('SHARP_FALL', L10n.current.marketSpecialTagSharpFall),
  ('RAPID_RALLY', L10n.current.marketSpecialTagRapidRally),
  ('RAPID_DECLINE', L10n.current.marketSpecialTagRapidDecline),
];

class DailyAnomalyTab extends ConsumerStatefulWidget {
  const DailyAnomalyTab({super.key});

  @override
  ConsumerState<DailyAnomalyTab> createState() => DailyAnomalyTabState();
}

class DailyAnomalyTabState extends ConsumerState<DailyAnomalyTab> {
  String _tag = '';

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final tags = _dailyTags();
    final async = ref.watch(anomalyAnalysisListProvider(_tag));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.page,
            vertical: AppSpacing.xs,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (code, label) in tags) ...[
                    if (label != tags.first.$2)
                      const SizedBox(width: AppSpacing.xs),
                    AppFilterChip(
                      label: label,
                      selected: _tag == code,
                      onTap: () => setState(() => _tag = code),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: palette.brand,
            onRefresh: () async {
              ref.invalidate(anomalyAnalysisListProvider(_tag));
              await ref.read(anomalyAnalysisListProvider(_tag).future);
            },
            child: async.when(
              loading: () => const _InsightLoading(),
              error: (error, _) => _InsightError(
                error: error,
                onRetry: () =>
                    ref.invalidate(anomalyAnalysisListProvider(_tag)),
              ),
              data: (data) => data.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 120),
                        EmptyView(
                          title: L10n.current.marketSpecialNoDailyAnomalies,
                          message: L10n.current.marketSpecialIntradayUpdates,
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
                      itemCount: data.items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) =>
                          _AnomalyReasonCard(item: data.items[index]),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class HistoryAnomalyTab extends ConsumerStatefulWidget {
  const HistoryAnomalyTab({super.key});

  @override
  ConsumerState<HistoryAnomalyTab> createState() => HistoryAnomalyTabState();
}

class HistoryAnomalyTabState extends ConsumerState<HistoryAnomalyTab> {
  late DateTime _begin;
  late DateTime _end;

  @override
  void initState() {
    super.initState();
    final day = MarketClock.tradeDate();
    _begin = DateTime(day.year, day.month, day.day);
    _end = _begin;
  }

  Future<void> _pick(bool isBegin) async {
    final today = MarketClock.tradeDate();
    final picked = await showDatePicker(
      context: context,
      initialDate: isBegin ? _begin : _end,
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today,
    );
    if (picked == null || !mounted) return;
    final begin = isBegin ? picked : _begin;
    final end = isBegin ? _end : picked;
    if (end.isBefore(begin)) {
      _showHint(L10n.current.marketSpecialEndBeforeStart);
      return;
    }
    if (end.difference(begin).inDays > 29) {
      _showHint(L10n.current.marketSpecialMaxRange30Days);
      return;
    }
    setState(() {
      _begin = begin;
      _end = end;
    });
  }

  void _showHint(String message) {
    showAppNotice(context, message, success: false);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final query = (begin: _begin, end: _end);
    final async = ref.watch(anomalyNewsProvider(query));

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
                label: _ymd(_begin),
                selected: false,
                onTap: () => _pick(true),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Text(
                  L10n.current.marketSpecialDateRangeTo,
                  style: textTheme.labelSmall?.copyWith(color: palette.muted),
                ),
              ),
              AppFilterChip(
                label: _ymd(_end),
                selected: false,
                onTap: () => _pick(false),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: palette.brand,
            onRefresh: () async {
              ref.invalidate(anomalyNewsProvider(query));
              await ref.read(anomalyNewsProvider(query).future);
            },
            child: async.when(
              loading: () => const _InsightLoading(),
              error: (error, _) => _InsightError(
                error: error,
                onRetry: () => ref.invalidate(anomalyNewsProvider(query)),
              ),
              data: (page) => page.items.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 120),
                        EmptyView(
                          title: L10n.current.marketSpecialNoRangeAnomalies,
                          message: L10n.current.marketSpecialTryAdjacentDates,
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
                      itemCount:
                          page.items.length + (page.wasTruncated ? 1 : 0),
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        if (page.wasTruncated && index == 0) {
                          return InfoBanner(
                            message:
                                L10n.current.marketSpecialRangeTruncatedWarning,
                            tone: InfoBannerTone.warning,
                          );
                        }
                        final item =
                            page.items[index - (page.wasTruncated ? 1 : 0)];
                        return _AnomalyNewsCard(item: item);
                      },
                    ),
            ),
          ),
        ),
      ],
    );
  }

  String _ymd(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

class _AnomalyReasonCard extends StatefulWidget {
  const _AnomalyReasonCard({required this.item});

  final AnomalyItem item;

  @override
  State<_AnomalyReasonCard> createState() => _AnomalyReasonCardState();
}

class _AnomalyReasonCardState extends State<_AnomalyReasonCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final item = widget.item;
    final long = item.analysisContent.length > 120;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: item.thscode.isEmpty
                      ? null
                      : () => context.push('/stock/${item.thscode}'),
                  child: Text(
                    item.stockName,
                    style: textTheme.bodyMedium?.copyWith(
                      color: palette.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              _TagPill(
                label: item.tagName.isEmpty
                    ? L10n.current.marketSpecialAnomalyFallbackTag
                    : item.tagName,
                color: _tagColor(item.tagName, palette),
              ),
            ],
          ),
          if (item.thscode.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                item.thscode,
                style: textTheme.bodySmall?.copyWith(color: palette.muted),
              ),
            ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            item.analysisContent,
            maxLines: _expanded ? null : 4,
            overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: palette.text,
              height: 1.6,
            ),
          ),
          if (long)
            Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    _expanded
                        ? L10n.current.marketSpecialCollapse
                        : L10n.current.marketSpecialExpand,
                    style: textTheme.labelSmall?.copyWith(color: palette.brand),
                  ),
                ),
              ),
            ),
          if (item.keywordList.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final keyword in item.keywordList)
                    Text(
                      '#$keyword',
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _AnomalyNewsCard extends StatefulWidget {
  const _AnomalyNewsCard({required this.item});

  final AnomalyNewsItem item;

  @override
  State<_AnomalyNewsCard> createState() => _AnomalyNewsCardState();
}

class _AnomalyNewsCardState extends State<_AnomalyNewsCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final item = widget.item;
    final long = item.content.length > 160;
    final tagName = item.tagName ?? '';
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.panel,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (tagName.isNotEmpty)
                _TagPill(label: tagName, color: _tagColor(tagName, palette)),
              const Spacer(),
              Text(
                Fmt.msDateTime(item.createTimeMs),
                style: textTheme.labelSmall?.copyWith(color: palette.muted),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            item.content,
            maxLines: _expanded ? null : 6,
            overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: palette.text,
              height: 1.6,
            ),
          ),
          if (long)
            Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    _expanded
                        ? L10n.current.marketSpecialCollapse
                        : L10n.current.marketSpecialExpand,
                    style: textTheme.labelSmall?.copyWith(color: palette.brand),
                  ),
                ),
              ),
            ),
          if (item.keyWords.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final keyword in item.keyWords)
                    Text(
                      '#$keyword',
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: AppRadius.smAll,
      ),
      child: Text(label, style: textTheme.labelSmall?.copyWith(color: color)),
    );
  }
}

Color _tagColor(String tagName, AppPalette palette) {
  if (tagName.contains('跌') || tagName.contains('下挫')) {
    return palette.downText;
  }
  if (tagName.contains('涨') ||
      tagName.contains('拉升') ||
      tagName.contains('涨停')) {
    return palette.upText;
  }
  return palette.brand;
}

class _InsightLoading extends StatelessWidget {
  const _InsightLoading();

  @override
  Widget build(BuildContext context) =>
      const Center(child: AppSpinner(size: 22));
}

class _InsightError extends StatelessWidget {
  const _InsightError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final text = error.toString();
    final unavailable =
        text.contains('5003') || text.contains('Data source unavailable');
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sync_problem_rounded, size: 28, color: palette.muted),
            const SizedBox(height: AppSpacing.sm),
            Text(
              unavailable
                  ? L10n.current.marketSpecialDataSourceUnavailable
                  : L10n.current.commonLoadFailed,
              style: textTheme.bodyMedium?.copyWith(color: palette.text),
            ),
            const SizedBox(height: 4),
            Text(
              unavailable
                  ? L10n.current.marketSpecialSourceUnavailableHint
                  : text,
              textAlign: TextAlign.center,
              style: textTheme.labelSmall?.copyWith(color: palette.muted),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.tonal(
              onPressed: onRetry,
              child: Text(L10n.current.commonRetry),
            ),
          ],
        ),
      ),
    );
  }
}
