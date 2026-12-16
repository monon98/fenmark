import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_error.dart';
import '../../../core/models/fund_extra.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/state_views.dart';
import '../application/fund_extra_providers.dart';
import '../../../shared/widgets/max_content_width.dart';

/// 基金经理详情（资料 + 代表持仓 + 投资风格 + 年度业绩）。
class FundManagerPage extends ConsumerWidget {
  const FundManagerPage({super.key, required this.managerId});

  final String managerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(fundManagerProfileProvider(managerId));
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(profile.valueOrNull?.name ?? '基金经理'),
      ),
      body: MaxContentWidth(
        child: profile.when(
          loading: () => const LoadingView(message: '正在加载经理数据…'),
          error: (error, _) => ErrorView(
            error: error is AppException ? error.error : const NetworkError(),
            onRetry: () =>
                ref.invalidate(fundManagerProfileProvider(managerId)),
          ),
          data: (data) => data == null
              ? const EmptyView(title: '暂无经理资料')
              : RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(fundManagerProfileProvider(managerId));
                    ref.invalidate(fundManagerExperienceProvider(managerId));
                    ref.invalidate(fundManagerStyleProvider(managerId));
                    await ref.read(
                      fundManagerProfileProvider(managerId).future,
                    );
                  },
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      _ProfileCard(profile: data),
                      const SizedBox(height: AppSpacing.md),
                      _StyleCard(
                        style: ref.watch(fundManagerStyleProvider(managerId)),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _ExperienceCard(
                        experience: ref.watch(
                          fundManagerExperienceProvider(managerId),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _PerformanceCard(managerId: managerId),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

/// 按数值符号取涨/跌/中性色。
Color _signColor(AppPalette palette, double? value) {
  if (value == null) return palette.muted;
  if (value > 0) return palette.upText;
  if (value < 0) return palette.downText;
  return palette.textSecondary;
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.profile});

  final FundManagerProfile profile;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final radarRows = [
      for (final entry in profile.radarComparison)
        if (entry.values.any((value) => value != null))
          entry.entries
              .where((item) => item.value != null)
              .map((item) => '${item.key}：${item.value}')
              .join(' / '),
    ];
    return SectionCard(
      title: '基金经理',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if ((profile.photoUrl ?? '').isNotEmpty) ...[
            ClipOval(
              child: Image.network(
                profile.photoUrl!,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 56,
                  height: 56,
                  color: palette.panel2,
                  alignment: Alignment.center,
                  child: Icon(Icons.person, color: palette.muted),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          InfoRow(label: '姓名', value: profile.name ?? '--'),
          InfoRow(label: '性别', value: _sexLabel(profile.sex)),
          InfoRow(label: '学历', value: profile.degree ?? '--'),
          InfoRow(label: '所属公司', value: profile.companyName ?? '--'),
          InfoRow(
            label: '年化收益率',
            value: Fmt.percent(profile.annualReturnPct),
            valueColor: _signColor(palette, profile.annualReturnPct),
          ),
          InfoRow(
            label: '最大收益率',
            value: Fmt.percent(profile.maxReturnPct),
            valueColor: _signColor(palette, profile.maxReturnPct),
          ),
          if ((profile.resume ?? '').isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              profile.resume!,
              style: TextStyle(
                fontSize: AppTextStyles.captionSize,
                height: 1.6,
                color: palette.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            '雷达图对比',
            style: TextStyle(
              fontSize: AppTextStyles.captionSize,
              fontWeight: FontWeight.w600,
              color: palette.textSecondary,
            ),
          ),
          for (final row in radarRows)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                row,
                style: TextStyle(
                  fontSize: AppTextStyles.microSize,
                  color: palette.muted,
                ),
              ),
            ),
          if (radarRows.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '暂无雷达对比数据',
                style: TextStyle(
                  fontSize: AppTextStyles.microSize,
                  color: palette.muted,
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _sexLabel(String? value) => switch (value) {
    'm' => '男',
    'f' => '女',
    null || '' => '--',
    _ => value,
  };
}

class _ExperienceCard extends StatelessWidget {
  const _ExperienceCard({required this.experience});

  final AsyncValue<FundManagerExperience> experience;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final data = experience.valueOrNull;
    final holdings = data?.holdings ?? const <FundManagerHolding>[];
    final careers = data?.careers ?? const <FundManagerCareer>[];
    final awards = data?.awards ?? const <FundManagerAward>[];
    final hasAny =
        holdings.isNotEmpty || careers.isNotEmpty || awards.isNotEmpty;
    return SectionCard(
      title: '代表持仓',
      child: !hasAny
          ? Text('暂无从业经历', style: TextStyle(color: palette.muted))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (holdings.isNotEmpty) ...[
                  const _ManagerSubtitle('重仓资产'),
                  for (final holding in holdings)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              holding.name ?? holding.code ?? '--',
                              style: TextStyle(
                                fontSize: AppTextStyles.labelSize,
                                color: palette.text,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Text(
                            holding.scalePct == null
                                ? '--'
                                : Fmt.percent(holding.scalePct),
                            style: TextStyle(
                              fontSize: AppTextStyles.captionSize,
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                if (careers.isNotEmpty) ...[
                  const _ManagerSubtitle('从业经历'),
                  for (final career in careers)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              [
                                career.name ?? career.code ?? '--',
                                if ((career.type ?? '').isNotEmpty)
                                  '（${career.type}）',
                              ].join(),
                              style: TextStyle(
                                fontSize: AppTextStyles.labelSize,
                                color: palette.text,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            '${career.start ?? '--'} ~ ${career.end ?? '--'}',
                            style: TextStyle(
                              fontSize: AppTextStyles.microSize,
                              color: palette.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                if (awards.isNotEmpty) ...[
                  const _ManagerSubtitle('获奖经历'),
                  for (final award in awards)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            [
                              if ((award.year ?? '').isNotEmpty) award.year!,
                              award.name ?? '--',
                            ].join(' · '),
                            style: TextStyle(
                              fontSize: AppTextStyles.labelSize,
                              color: palette.text,
                            ),
                          ),
                          if ((award.companyName ?? '').isNotEmpty)
                            Text(
                              award.companyName!,
                              style: TextStyle(
                                fontSize: AppTextStyles.microSize,
                                color: palette.muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
    );
  }
}

/// 卡片子标题（品牌竖条 + titleSmall），与基金详情卡片保持一致。
class _ManagerSubtitle extends StatelessWidget {
  const _ManagerSubtitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.xs),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 12,
            decoration: BoxDecoration(
              color: palette.brand,
              borderRadius: BorderRadius.circular(1.5),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            text,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: palette.text, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// 左右布局的一行：左侧固定标题，右侧内容自适应宽度。
class _StyleRow extends StatelessWidget {
  const _StyleRow({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 88,
          child: Text(
            label,
            style: TextStyle(
              fontSize: AppTextStyles.captionSize,
              fontWeight: FontWeight.w600,
              color: palette.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: child),
      ],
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
                _StyleRow(
                  label: '代表基金',
                  child: Text(
                    data.representativeFundName ?? '--',
                    style: TextStyle(
                      fontSize: AppTextStyles.captionSize,
                      color: palette.text,
                    ),
                  ),
                ),
                _StyleRow(
                  label: '管理基金总规模',
                  child: Text(
                    data.totalFundScale == null
                        ? '--'
                        : Fmt.amount(data.totalFundScale),
                    style: TextStyle(
                      fontSize: AppTextStyles.captionSize,
                      color: palette.text,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _StyleRow(
                  label: '投资理念',
                  child: Text(
                    (data.investmentIdea ?? '').isEmpty
                        ? '暂无投资理念'
                        : data.investmentIdea!,
                    style: TextStyle(
                      fontSize: AppTextStyles.captionSize,
                      height: 1.6,
                      color: (data.investmentIdea ?? '').isEmpty
                          ? palette.muted
                          : palette.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _StyleRow(
                  label: '行业偏好',
                  child: data.industryPreferences.isEmpty
                      ? Text(
                          '暂无行业偏好',
                          style: TextStyle(
                            fontSize: AppTextStyles.microSize,
                            color: palette.muted,
                          ),
                        )
                      : Column(
                          children: [
                            for (final preference
                                in data.industryPreferences.take(6))
                              _IndustryPreferenceRow(
                                preference: preference,
                                palette: palette,
                              ),
                          ],
                        ),
                ),
              ],
            ),
    );
  }
}

/// 行业偏好：报告期 + 规模 + 占比分段条 + 文本占比。
class _IndustryPreferenceRow extends StatelessWidget {
  const _IndustryPreferenceRow({
    required this.preference,
    required this.palette,
  });

  final FundIndustryPreference preference;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final percents = preference.percents;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  preference.reportTag ?? '--',
                  style: TextStyle(
                    fontSize: AppTextStyles.captionSize,
                    color: palette.text,
                  ),
                ),
              ),
              Text(
                preference.totalFundScale == null
                    ? '--'
                    : Fmt.amount(preference.totalFundScale),
                style: TextStyle(
                  fontSize: AppTextStyles.microSize,
                  color: palette.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (percents.isNotEmpty)
            Row(
              children: [
                for (var i = 0; i < percents.length; i++) ...[
                  if (i > 0) const SizedBox(width: 2),
                  Expanded(
                    flex: (percents[i] * 100).round().clamp(1, 100),
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color:
                            palette.chartSeries[i % palette.chartSeries.length],
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          if (percents.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              percents.map((value) => Fmt.ratio(value * 100)).join(' · '),
              style: TextStyle(
                fontSize: AppTextStyles.microSize,
                color: palette.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 业绩卡片：时间范围切换 + 经理/同类/基准收益率（百分比原值）。
class _PerformanceCard extends ConsumerStatefulWidget {
  const _PerformanceCard({required this.managerId});

  final String managerId;

  @override
  ConsumerState<_PerformanceCard> createState() => _PerformanceCardState();
}

class _PerformanceCardState extends ConsumerState<_PerformanceCard> {
  static const _ranges = <(String, String)>[
    ('month', '近1月'),
    ('tmonth', '近3月'),
    ('year', '近1年'),
    ('nowyear', '今年以来'),
    ('now', '成立以来'),
  ];

  String _range = 'year';

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final performance = ref.watch(
      fundManagerPerformanceProvider((
        managerId: widget.managerId,
        range: _range,
      )),
    );
    final points = performance.valueOrNull?.points ?? const [];
    FundManagerPerformancePoint? latest;
    for (final point in points.reversed) {
      if (point.managerPct != null) {
        latest = point;
        break;
      }
    }
    return SectionCard(
      title: '业绩走势',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final (value, label) in _ranges)
                AppFilterChip(
                  label: label,
                  selected: _range == value,
                  onTap: () => setState(() => _range = value),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (latest == null)
            Text('暂无业绩数据', style: TextStyle(color: palette.muted))
          else ...[
            InfoRow(label: '基金经理收益率', value: Fmt.percent(latest.managerPct)),
            InfoRow(label: '同类收益率', value: Fmt.percent(latest.peerPct)),
            InfoRow(label: '基准收益率', value: Fmt.percent(latest.benchmarkPct)),
          ],
        ],
      ),
    );
  }
}
