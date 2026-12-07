import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/market_clock.dart';
import '../../../core/models/special_market.dart' hide AbnormalMonitorPage;
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/special_data_providers.dart';
import 'special_data_pages.dart';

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
          title: const Text('异动'),
          bottom: const TabBar(
            tabs: [
              Tab(text: '监控'),
              Tab(text: '当日解读'),
              Tab(text: '历史回顾'),
            ],
          ),
        ),
        body: TabBarView(
          children: const [
            AbnormalMonitorPage(embedded: true),
            DailyAnomalyTab(),
            HistoryAnomalyTab(),
          ],
        ),
      ),
    );
  }
}

const _dailyTags = <(String, String)>[
  ('', '全部'),
  ('LIMIT_UP', '涨停'),
  ('LIMIT_DOWN', '跌停'),
  ('SHARP_RISE', '大涨'),
  ('SHARP_FALL', '大跌'),
  ('RAPID_RALLY', '快速拉升'),
  ('RAPID_DECLINE', '快速下挫'),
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
                  for (final (code, label) in _dailyTags) ...[
                    if (label != _dailyTags.first.$2)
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
                      children: const [
                        SizedBox(height: 120),
                        EmptyView(title: '暂无当日异动解读', message: '盘中与盘后持续更新'),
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
      _showHint('结束日期不能早于开始日期');
      return;
    }
    if (end.difference(begin).inDays > 29) {
      _showHint('单次最多查询 30 天');
      return;
    }
    setState(() {
      _begin = begin;
      _end = end;
    });
  }

  void _showHint(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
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
                  '至',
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
                      children: const [
                        SizedBox(height: 120),
                        EmptyView(title: '该区间暂无异动解读', message: '试试相邻交易日'),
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
                          return _TruncatedHint(text: '区间超过 30 天，仅返回前 30 天数据');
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
                label: item.tagName.isEmpty ? '异动' : item.tagName,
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
                    _expanded ? '收起' : '展开',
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
                    _expanded ? '收起' : '展开',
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
    return palette.down;
  }
  if (tagName.contains('涨') ||
      tagName.contains('拉升') ||
      tagName.contains('涨停')) {
    return palette.up;
  }
  return palette.brand;
}

class _TruncatedHint extends StatelessWidget {
  const _TruncatedHint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: palette.warning.withValues(alpha: 0.12),
        borderRadius: AppRadius.smAll,
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 14, color: palette.warning),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              text,
              style: textTheme.labelSmall?.copyWith(color: palette.warning),
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightLoading extends StatelessWidget {
  const _InsightLoading();

  @override
  Widget build(BuildContext context) => const Center(
    child: SizedBox(
      width: 22,
      height: 22,
      child: CircularProgressIndicator(strokeWidth: 2),
    ),
  );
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
              unavailable ? '数据源暂不可用' : '加载失败',
              style: textTheme.bodyMedium?.copyWith(color: palette.text),
            ),
            const SizedBox(height: 4),
            Text(
              unavailable ? '该区间暂无数据或服务降级，请换个日期或稍后重试' : text,
              textAlign: TextAlign.center,
              style: textTheme.labelSmall?.copyWith(color: palette.muted),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.tonal(onPressed: onRetry, child: const Text('重试')),
          ],
        ),
      ),
    );
  }
}
