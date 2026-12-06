import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/fund_extra.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/fund_extra_providers.dart';

/// 基金经理详情（资料 + 代表持仓 + 投资风格 + 年度业绩）。
class FundManagerPage extends ConsumerWidget {
  const FundManagerPage({super.key, required this.managerId});

  final String managerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final profile = ref.watch(fundManagerProfileProvider(managerId));
    return Scaffold(
      appBar: AppBar(title: Text(profile.valueOrNull?.name ?? '基金经理')),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          error: error is AppException ? error.error : const NetworkError(),
          onRetry: () => ref.invalidate(fundManagerProfileProvider(managerId)),
        ),
        data: (data) => data == null
            ? const EmptyView(title: '暂无经理资料')
            : RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(fundManagerProfileProvider(managerId));
                  ref.invalidate(fundManagerExperienceProvider(managerId));
                  ref.invalidate(fundManagerStyleProvider(managerId));
                  await ref.read(fundManagerProfileProvider(managerId).future);
                },
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    _ProfileCard(profile: data),
                    const SizedBox(height: AppSpacing.md),
                    _ExperienceCard(
                      experience: ref.watch(
                        fundManagerExperienceProvider(managerId),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _StyleCard(
                      style: ref.watch(fundManagerStyleProvider(managerId)),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _PerformanceCard(
                      performance: ref.watch(
                        fundManagerPerformanceProvider(managerId),
                      ),
                      palette: palette,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.profile});

  final FundManagerProfile profile;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return SectionCard(
      title: '基金经理',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InfoRow(label: '姓名', value: profile.name ?? '--'),
          InfoRow(label: '所属公司', value: profile.companyName ?? '--'),
          InfoRow(label: '年化回报', value: Fmt.percent(profile.annualReturnPct)),
          InfoRow(label: '最大回报', value: Fmt.percent(profile.maxReturnPct)),
          if ((profile.resume ?? '').isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              profile.resume!,
              style: TextStyle(
                fontSize: 12,
                height: 1.6,
                color: palette.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ExperienceCard extends StatelessWidget {
  const _ExperienceCard({required this.experience});

  final AsyncValue<FundManagerExperience> experience;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final data = experience.valueOrNull;
    final holdings = data?.holdings ?? const <FundManagerHolding>[];
    return SectionCard(
      title: '代表持仓',
      child: holdings.isEmpty
          ? Text('暂无代表持仓', style: TextStyle(color: palette.muted))
          : Column(
              children: [
                for (final holding in holdings)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            holding.name ?? holding.code ?? '--',
                            style: TextStyle(fontSize: 13, color: palette.text),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Text(
                          holding.scalePct == null
                              ? '--'
                              : Fmt.percent(holding.scalePct),
                          style: TextStyle(
                            fontSize: 12,
                            color: palette.textSecondary,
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

class _StyleCard extends StatelessWidget {
  const _StyleCard({required this.style});

  final AsyncValue<FundManagerStyle> style;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final data = style.valueOrNull;
    return SectionCard(
      title: '投资风格',
      child: data == null
          ? Text('暂无数据', style: TextStyle(color: palette.muted))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InfoRow(
                  label: '代表基金',
                  value: data.representativeFundName ?? '--',
                ),
                InfoRow(
                  label: '管理规模',
                  value: data.totalFundScale == null
                      ? '--'
                      : Fmt.amount(data.totalFundScale),
                ),
                if ((data.investmentIdea ?? '').isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    data.investmentIdea!,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.6,
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _PerformanceCard extends StatelessWidget {
  const _PerformanceCard({required this.performance, required this.palette});

  final AsyncValue<FundManagerPerformance> performance;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final points = performance.valueOrNull?.points ?? const [];
    final latest = points.isEmpty ? null : points.last;
    return SectionCard(
      title: '年度业绩',
      child: latest == null
          ? Text('暂无业绩数据', style: TextStyle(color: palette.muted))
          : Column(
              children: [
                InfoRow(label: '经理回报', value: Fmt.percent(latest.managerPct)),
                InfoRow(label: '同类平均', value: Fmt.percent(latest.peerPct)),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '共 ${points.length} 个统计点',
                  style: TextStyle(fontSize: 11, color: palette.muted),
                ),
              ],
            ),
    );
  }
}
