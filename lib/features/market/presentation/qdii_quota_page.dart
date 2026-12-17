import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/fund_quota.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_tab_bar.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/qdii_quota_providers.dart';
import '../../../shared/widgets/max_content_width.dart';
import '../../../l10n/l10n.dart';

/// QDII 额度：汇总 5 类额度，列表按「热门/美国/亚太/欧洲」分组展示。
class QdiiQuotaPage extends StatelessWidget {
  const QdiiQuotaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: QdiiQuotaListTab.values.length,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Text(L10n.current.marketSpecialQdiiQuotaTitle),
          bottom: AppTabBar(
            labels: [for (final tab in QdiiQuotaListTab.values) tab.label],
          ),
        ),
        body: MaxContentWidth(
          child: TabBarView(
            children: [
              for (final tab in QdiiQuotaListTab.values) _QuotaTab(tab: tab),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuotaTab extends ConsumerStatefulWidget {
  const _QuotaTab({required this.tab});

  final QdiiQuotaListTab tab;

  @override
  ConsumerState<_QuotaTab> createState() => _QuotaTabState();
}

class _QuotaTabState extends ConsumerState<_QuotaTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  Future<void> _refresh() async {
    ref.invalidate(qdiiQuotaProvider(widget.tab));
    try {
      await ref.read(qdiiQuotaProvider(widget.tab).future);
    } catch (_) {
      // 错误由 ErrorView 呈现。
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final palette = AppPalette.of(context);
    final async = ref.watch(qdiiQuotaProvider(widget.tab));
    return RefreshIndicator(
      color: palette.brand,
      onRefresh: _refresh,
      child: async.when(
        loading: () =>
            LoadingView(message: L10n.current.marketSpecialLoadingQuota),
        error: (error, _) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.page),
          children: [ErrorView(error: _asAppError(error), onRetry: _refresh)],
        ),
        data: (view) {
          if (view.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.page),
              children: [
                EmptyView(
                  title: L10n.current.marketSpecialNoQuotaData,
                  message: L10n.current.marketSpecialQuotaRetryHint,
                ),
              ],
            );
          }
          final groups = [
            for (final group in view.groups)
              if (group.funds.isNotEmpty) group,
          ];
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            children: [
              if (view.summaries.isNotEmpty)
                _SummaryCard(summaries: view.summaries),
              if (groups.isEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                SectionCard(
                  title: L10n.current.marketSpecialFundList,
                  child: EmptyView(
                    title: L10n.current.marketSpecialNoQuotaFunds,
                    message: L10n.current.marketSpecialSwitchCategoryHint,
                  ),
                ),
              ],
              for (final group in groups) ...[
                const SizedBox(height: AppSpacing.lg),
                _GroupCard(group: group),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summaries});

  final List<QdiiQuotaSummary> summaries;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SectionCard(
      title: L10n.current.marketSpecialQuotaSummary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final summary in summaries) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  SizedBox(
                    width: 72,
                    child: Text(summary.label, style: textTheme.bodySmall),
                  ),
                  Expanded(
                    child: Text(
                      L10n.current.marketSpecialQuotaSummaryLine(
                        _orDash(summary.total),
                        _orDash(summary.buy),
                        _orDash(summary.totalLimit),
                      ),
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                  ),
                  if (summary.unlimited != '0' && summary.unlimited.isNotEmpty)
                    Text(
                      L10n.current.marketSpecialUnlimitedCount(
                        summary.unlimited,
                      ),
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.upText,
                      ),
                    ),
                ],
              ),
            ),
            if (summary != summaries.last)
              Divider(height: 1, color: palette.line),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            L10n.current.marketSpecialQuotaRawNote,
            style: textTheme.labelSmall?.copyWith(color: palette.muted),
          ),
        ],
      ),
    );
  }

  static String _orDash(String value) => value.isEmpty ? '—' : value;
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group});

  final QdiiQuotaGroup group;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return SectionCard(
      title: group.name.isEmpty
          ? L10n.current.marketSpecialFundList
          : group.name,
      child: Column(
        children: [
          for (var i = 0; i < group.funds.length; i++) ...[
            if (i > 0) Divider(height: 1, color: palette.line),
            _FundRow(fund: group.funds[i]),
          ],
        ],
      ),
    );
  }
}

class _FundRow extends StatelessWidget {
  const _FundRow({required this.fund});

  final QdiiQuotaFund fund;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: fund.thscode.isEmpty
          ? null
          : () => context.push('/fund/${fund.thscode}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fund.name.isEmpty ? fund.thscode : fund.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium,
                  ),
                  Text(
                    fund.thscode,
                    style: textTheme.labelSmall?.copyWith(color: palette.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  fund.unlimited
                      ? L10n.current.marketSpecialUnlimited
                      : L10n.current.marketSpecialQuotaLimit(fund.quota ?? '—'),
                  style: textTheme.bodySmall?.copyWith(
                    color: fund.unlimited ? palette.upText : palette.text,
                  ),
                ),
                Text(
                  fund.yearReturnPct == null
                      ? L10n.current.marketSpecialPastYearDash
                      : L10n.current.marketSpecialPastYearReturn(
                          Fmt.percent(fund.yearReturnPct),
                        ),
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

AppError _asAppError(Object error) =>
    error is AppException ? error.error : const UnknownError();
