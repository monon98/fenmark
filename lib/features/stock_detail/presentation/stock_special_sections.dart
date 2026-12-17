import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/special_market.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/state_views.dart';
import '../../market/application/dragon_tiger_detail_providers.dart';
import '../../market/application/special_data_providers.dart';

/// 详情页次要区块（热榜 / 机构 / 异动）的折叠状态，按 `thscode:key` 记忆；
/// 默认收起，离开页面（autoDispose）后恢复默认。
final stockSectionExpandedProvider = StateProvider.autoDispose
    .family<bool, String>((ref, key) => false);

/// 详情页龙虎榜机构摘要：只留最近一次上榜的一日/三日净买与家数，
/// 营业部明细、区间细节进 `/dragon-tiger/:thscode` 二级页。
class StockInstitutionSection extends ConsumerWidget {
  const StockInstitutionSection({
    super.key,
    required this.thscode,
    this.name = '',
    this.collapsible = false,
  });

  final String thscode;
  final String name;
  final bool collapsible;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(
      dragonTigerInstitutionProvider((thscode: thscode, date: '')),
    );
    final stateKey = '$thscode:institution';
    final expanded =
        !collapsible || ref.watch(stockSectionExpandedProvider(stateKey));
    final onToggle = collapsible
        ? () =>
              ref.read(stockSectionExpandedProvider(stateKey).notifier).state =
                  !expanded
        : null;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: async.when(
        loading: () => _SectionLoading(
          title: L10n.current.stockInstitutionTitle,
          expanded: expanded,
          onToggle: onToggle,
        ),
        // 机构榜是增强信息：接口失败时整块隐藏，不影响主盘面。
        error: (error, _) => const SizedBox.shrink(),
        data: (detail) => detail.ranges.isEmpty
            ? _SectionEmpty(
                title: L10n.current.stockInstitutionTitle,
                message: L10n.current.stockInstitutionEmpty,
                expanded: expanded,
                onToggle: onToggle,
              )
            : _InstitutionCard(
                detail: detail,
                name: name,
                expanded: expanded,
                onToggle: onToggle,
              ),
      ),
    );
  }
}

class _InstitutionCard extends StatelessWidget {
  const _InstitutionCard({
    required this.detail,
    required this.name,
    this.expanded = true,
    this.onToggle,
  });

  final DragonTigerInstitution detail;
  final String name;
  final bool expanded;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    // 一日/三日区间都展示：机构席位通常看三日口径，一日用于对照。
    final ranges = [...detail.ranges]
      ..sort((a, b) => a.rangeDays.compareTo(b.rangeDays));
    return CollapsibleCard(
      title: L10n.current.stockInstitutionTitle,
      expanded: expanded,
      onToggle: onToggle,
      trailing: detail.tradeDate.isEmpty
          ? null
          : Text(
              detail.tradeDate,
              style: textTheme.labelSmall?.copyWith(color: palette.muted),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (name.isNotEmpty) ...[
            Text(
              name,
              style: textTheme.titleSmall?.copyWith(color: palette.text),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          for (var i = 0; i < ranges.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            _RangeSummary(range: ranges[i]),
          ],
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => context.push(
                '/dragon-tiger/${detail.thscode}'
                '?name=${Uri.encodeComponent(name)}',
              ),
              child: Text(L10n.current.stockInstitutionFullDetail),
            ),
          ),
        ],
      ),
    );
  }
}

class _RangeSummary extends StatelessWidget {
  const _RangeSummary({required this.range});

  final DragonTigerInstitutionRange range;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final net = range.orgNetValue;
    final color = net == null
        ? palette.text
        : (net >= 0 ? palette.upText : palette.downText);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 44,
          child: Text(
            L10n.current.stockInstitutionRangeDays(range.rangeDays),
            style: textTheme.labelSmall?.copyWith(color: palette.muted),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    L10n.current.stockInstitutionNetBuy,
                    style: textTheme.labelSmall?.copyWith(color: palette.muted),
                  ),
                  Flexible(
                    child: Text(
                      Fmt.amount(net),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                L10n.current.stockInstitutionRangeStats(
                  Fmt.amount(range.orgBuyValue),
                  Fmt.amount(range.orgSellValue),
                  '${range.orgBuyNum ?? '--'}',
                  '${range.orgSellNum ?? '--'}',
                ),
                style: textTheme.labelSmall?.copyWith(color: palette.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 详情页个股热度排名走势：30 天 / 1 年可切换，排名越小越靠前。
class StockHotRankTrendSection extends ConsumerStatefulWidget {
  const StockHotRankTrendSection({
    super.key,
    required this.thscode,
    this.collapsible = false,
  });

  final String thscode;
  final bool collapsible;

  @override
  ConsumerState<StockHotRankTrendSection> createState() =>
      _StockHotRankTrendSectionState();
}

class _StockHotRankTrendSectionState
    extends ConsumerState<StockHotRankTrendSection> {
  HotRankWindow _window = HotRankWindow.month;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(
      hotStockRankTrendProvider((thscode: widget.thscode, window: _window)),
    );
    final stateKey = '${widget.thscode}:hotRank';
    final expanded =
        !widget.collapsible ||
        ref.watch(stockSectionExpandedProvider(stateKey));
    final onToggle = widget.collapsible
        ? () =>
              ref.read(stockSectionExpandedProvider(stateKey).notifier).state =
                  !expanded
        : null;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: async.when(
        loading: () => _SectionLoading(
          title: L10n.current.stockHotRankTitle,
          expanded: expanded,
          onToggle: onToggle,
        ),
        error: (error, _) => const SizedBox.shrink(),
        data: (trend) => _RankTrendCard(
          trend: trend,
          window: _window,
          onWindowChanged: (window) => setState(() => _window = window),
          expanded: expanded,
          onToggle: onToggle,
        ),
      ),
    );
  }
}

class _RankTrendCard extends StatelessWidget {
  const _RankTrendCard({
    required this.trend,
    required this.window,
    required this.onWindowChanged,
    this.expanded = true,
    this.onToggle,
  });

  final HotStockRankTrend trend;
  final HotRankWindow window;
  final ValueChanged<HotRankWindow> onWindowChanged;
  final bool expanded;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final ranks = [for (final point in trend.points) point.rank!];
    final best = ranks.isEmpty ? 0 : ranks.reduce(math.min);
    final worst = ranks.isEmpty ? 0 : ranks.reduce(math.max);
    final latest = trend.latestRank ?? (ranks.isEmpty ? 0 : ranks.last);
    return CollapsibleCard(
      title: L10n.current.stockHotRankTitle,
      expanded: expanded,
      onToggle: onToggle,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final item in HotRankWindow.values) ...[
            if (item != HotRankWindow.values.first)
              const SizedBox(width: AppSpacing.xs),
            AppFilterChip(
              label: item.label,
              selected: item == window,
              onTap: () => onWindowChanged(item),
            ),
          ],
        ],
      ),
      child: ranks.isEmpty
          ? Text(
              L10n.current.stockHotRankEmpty(window.label),
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      L10n.current.stockHotRankLatest,
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      L10n.current.stockHotRankRank(latest),
                      style: textTheme.titleMedium?.copyWith(
                        color: palette.text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    // 排名区间随窗口长度变化，窄屏时收缩省略，避免顶破行宽。
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          L10n.current.stockHotRankRange(best, worst),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            color: palette.muted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                _RankSparklineChart(points: trend.points, color: palette.brand),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      trend.points.first.date,
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                    Text(
                      trend.points.last.date,
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  L10n.current.stockHotRankTrendNote(window.label),
                  style: textTheme.bodySmall?.copyWith(color: palette.muted),
                ),
              ],
            ),
    );
  }
}

/// 排名折线：纵轴按当窗最小/最大排名归一化，排名越好越靠上。
class _RankSparkline extends CustomPainter {
  _RankSparkline({
    required this.points,
    required this.color,
    this.selectedIndex,
  });

  final List<int> points;
  final Color color;

  /// 点按选中的下标；非 null 时画竖线与高亮点。
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || size.isEmpty) {
      return;
    }
    final minRank = points.reduce(math.min).toDouble();
    final maxRank = points.reduce(math.max).toDouble();
    final span = maxRank - minRank;
    final step = points.length <= 1 ? 0.0 : size.width / (points.length - 1);

    Offset at(int index) {
      final x = points.length <= 1 ? size.width / 2 : step * index;
      final ratio = span == 0 ? 0.5 : (points[index] - minRank) / span;
      // 上下留 5% 边距，避免首尾点被裁掉。
      return Offset(x, size.height * (0.05 + 0.9 * ratio));
    }

    final line = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < points.length; i++) {
      line.lineTo(at(i).dx, at(i).dy);
    }
    final fill = Path.from(line)
      ..lineTo(at(points.length - 1).dx, size.height)
      ..lineTo(at(0).dx, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );

    final selected = selectedIndex;
    if (selected != null && selected >= 0 && selected < points.length) {
      final spot = at(selected);
      final dashPaint = Paint()
        ..color = color.withValues(alpha: 0.45)
        ..strokeWidth = 1;
      for (var y = 0.0; y < size.height; y += 8) {
        canvas.drawLine(
          Offset(spot.dx, y),
          Offset(spot.dx, math.min(y + 4, size.height)),
          dashPaint,
        );
      }
      canvas.drawCircle(spot, 3.5, Paint()..color = color);
    }

    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(at(points.length - 1), 3, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_RankSparkline oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.points.length != points.length ||
      oldDelegate.selectedIndex != selectedIndex ||
      !_sameRanks(oldDelegate.points, points);

  bool _sameRanks(List<int> a, List<int> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }
}

const double _sparklineHeight = 48;

/// tooltip 预估宽度，用于左右夹紧避免溢出卡片。
const double _tooltipWidth = 120;

/// 排名折线图：点按 / 横向拖动查看单日排名。
class _RankSparklineChart extends StatefulWidget {
  const _RankSparklineChart({required this.points, required this.color});

  final List<HotStockRankPoint> points;
  final Color color;

  @override
  State<_RankSparklineChart> createState() => _RankSparklineChartState();
}

class _RankSparklineChartState extends State<_RankSparklineChart> {
  int? _selected;

  /// 按横向位置映射到最近的数据点。
  void _select(double dx, double width) {
    final count = widget.points.length;
    if (count == 0 || width <= 0) {
      return;
    }
    final ratio = (dx / width).clamp(0.0, 1.0);
    final index = count == 1 ? 0 : (ratio * (count - 1)).round();
    if (index != _selected) {
      setState(() => _selected = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    final selected = _selected;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final fraction = points.length <= 1
            ? 0.5
            : (selected ?? 0) / (points.length - 1);
        final left = (width * fraction - _tooltipWidth / 2)
            .clamp(0.0, math.max(0.0, width - _tooltipWidth))
            .toDouble();
        return Semantics(
          container: true,
          label: L10n.current.stockHotRankSemantics(
            points.length,
            points.last.rank ?? 0,
          ),
          child: GestureDetector(
            key: const Key('stock-hot-rank-sparkline'),
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) => _select(details.localPosition.dx, width),
            onHorizontalDragUpdate: (details) =>
                _select(details.localPosition.dx, width),
            child: SizedBox(
              height: _sparklineHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _RankSparkline(
                        points: [for (final point in points) point.rank!],
                        color: widget.color,
                        selectedIndex: selected,
                      ),
                    ),
                  ),
                  if (selected != null)
                    Positioned(
                      left: left,
                      top: 0,
                      child: _RankTooltip(point: points[selected]),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RankTooltip extends StatelessWidget {
  const _RankTooltip({required this.point});

  final HotStockRankPoint point;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: palette.panel2,
        borderRadius: AppRadius.smAll,
        border: Border.all(color: palette.line),
      ),
      child: Text(
        L10n.current.stockHotRankTooltip(point.date, point.rank ?? 0),
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: palette.text, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _SectionLoading extends StatelessWidget {
  const _SectionLoading({
    required this.title,
    this.expanded = true,
    this.onToggle,
  });

  final String title;
  final bool expanded;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    return CollapsibleCard(
      title: title,
      expanded: expanded,
      onToggle: onToggle,
      child: const SizedBox(
        height: 44,
        child: Center(child: AppSpinner(size: 18)),
      ),
    );
  }
}

class _SectionEmpty extends StatelessWidget {
  const _SectionEmpty({
    required this.title,
    required this.message,
    this.expanded = true,
    this.onToggle,
  });

  final String title;
  final String message;
  final bool expanded;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    return CollapsibleCard(
      title: title,
      expanded: expanded,
      onToggle: onToggle,
      child: InfoBanner(message: message),
    );
  }
}

/// 集合竞价卡片：用终态快照（`stage=final`）展示当次竞价的价、额与量比。
/// 停牌或数据未就绪时全部为 null，此时整块隐藏。
class StockAuctionSection extends ConsumerWidget {
  const StockAuctionSection({super.key, required this.thscode});

  final String thscode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(
      auctionSnapshotProvider((codes: thscode, stage: 'final')),
    );
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: async.when(
        loading: () => _SectionLoading(title: L10n.current.stockAuctionTitle),
        error: (error, _) => const SizedBox.shrink(),
        data: (snapshot) {
          final quotes = snapshot.items;
          AuctionQuote? quote;
          for (final item in quotes) {
            if (item.thscode.toUpperCase() == thscode.toUpperCase()) {
              quote = item;
              break;
            }
          }
          quote ??= quotes.isEmpty ? null : quotes.first;
          if (quote == null || quote.auctionPrice == null) {
            return const SizedBox.shrink();
          }
          return _AuctionCard(quote: quote);
        },
      ),
    );
  }
}

class _AuctionCard extends StatelessWidget {
  const _AuctionCard({required this.quote});

  final AuctionQuote quote;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final pct = quote.auctionPct;
    final pctColor = pct == null
        ? palette.muted
        : (pct >= 0 ? palette.upText : palette.downText);
    return SectionCard(
      title: L10n.current.stockAuctionTitle,
      trailing: Text(
        '09:15–09:25',
        style: textTheme.labelSmall?.copyWith(color: palette.muted),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Fmt.price(quote.auctionPrice),
                style: textTheme.titleLarge?.copyWith(
                  color: palette.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                pct == null ? '--' : Fmt.percent(pct),
                style: textTheme.titleSmall?.copyWith(color: pctColor),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xxl,
            runSpacing: AppSpacing.md,
            children: [
              _AuctionMetric(
                label: L10n.current.stockAuctionTurnoverAmount,
                value: Fmt.amount(quote.auctionAmount),
              ),
              _AuctionMetric(
                label: L10n.current.stockAuctionVolumeRatio,
                value: quote.auctionVolumeRatio == null
                    ? '--'
                    : quote.auctionVolumeRatio!.toStringAsFixed(2),
              ),
              _AuctionMetric(
                label: L10n.current.stockAuctionUnmatched,
                value: _signedCompact(quote.auctionUnmatched),
              ),
              _AuctionMetric(
                label: L10n.current.stockAuctionTurnoverRate,
                value: Fmt.ratio(quote.auctionTurnoverPct),
              ),
              _AuctionMetric(
                label: L10n.current.stockAuctionYesterdayRatio,
                value: Fmt.ratio(quote.auctionYesterdayRatioPct),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 未匹配量：正数买方占优、负数卖方占优，需要显式带符号。
String _signedCompact(double? value) {
  if (value == null) {
    return '--';
  }
  final sign = value > 0 ? '+' : '';
  return '$sign${Fmt.compact(value)}';
}

class _AuctionMetric extends StatelessWidget {
  const _AuctionMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: textTheme.bodyMedium?.copyWith(
            color: palette.text,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(color: palette.muted),
        ),
      ],
    );
  }
}

/// 个股异动解读：当日该股的异动标签、原因与关键词；当日无异动时整块隐藏。
class StockAnomalySection extends ConsumerWidget {
  const StockAnomalySection({
    super.key,
    required this.thscode,
    this.collapsible = false,
  });

  final String thscode;
  final bool collapsible;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(anomalyAnalysisStockProvider(thscode));
    // 无当日异动时整块消失；连上层间距也不留，避免与下一张卡片之间出现双倍空隙。
    if (async.hasError || (async.hasValue && async.value!.isEmpty)) {
      return const SizedBox.shrink();
    }
    final stateKey = '$thscode:anomaly';
    final expanded =
        !collapsible || ref.watch(stockSectionExpandedProvider(stateKey));
    final onToggle = collapsible
        ? () =>
              ref.read(stockSectionExpandedProvider(stateKey).notifier).state =
                  !expanded
        : null;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: async.when(
        loading: () => _SectionLoading(
          title: L10n.current.stockAnomalyTitle,
          expanded: expanded,
          onToggle: onToggle,
        ),
        error: (error, _) => const SizedBox.shrink(),
        data: (items) => _AnomalyReasonCard(
          items: items,
          expanded: expanded,
          onToggle: onToggle,
        ),
      ),
    );
  }
}

class _AnomalyReasonCard extends StatefulWidget {
  const _AnomalyReasonCard({
    required this.items,
    this.expanded = true,
    this.onToggle,
  });

  final List<AnomalyItem> items;
  final bool expanded;
  final VoidCallback? onToggle;

  @override
  State<_AnomalyReasonCard> createState() => _AnomalyReasonCardState();
}

class _AnomalyReasonCardState extends State<_AnomalyReasonCard> {
  String? _tag;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final tags = <String>{
      for (final item in widget.items)
        if (item.tagName.isNotEmpty) item.tagName,
    }.toList(growable: false);
    final visible = _tag == null
        ? widget.items
        : [
            for (final item in widget.items)
              if (item.tagName == _tag) item,
          ];
    return CollapsibleCard(
      title: L10n.current.stockAnomalyTitle,
      expanded: widget.expanded,
      onToggle: widget.onToggle,
      trailing: Text(
        L10n.current.stockAnomalyCount(visible.length),
        style: textTheme.labelSmall?.copyWith(color: palette.muted),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (tags.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  AppFilterChip(
                    label: L10n.current.commonAll,
                    selected: _tag == null,
                    onTap: () => setState(() => _tag = null),
                    fontSize: 11,
                  ),
                  for (final tag in tags)
                    AppFilterChip(
                      label: tag,
                      selected: _tag == tag,
                      onTap: () => setState(() => _tag = tag),
                      fontSize: 11,
                    ),
                ],
              ),
            ),
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0) Divider(color: palette.line, height: AppSpacing.lg),
            _AnomalyReasonRow(item: visible[i]),
          ],
        ],
      ),
    );
  }
}

class _AnomalyReasonRow extends StatelessWidget {
  const _AnomalyReasonRow({required this.item});

  final AnomalyItem item;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final keywords = item.keywordList.join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _AnomalyTag(label: item.tagName),
            if (keywords.isNotEmpty) ...[
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  keywords,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(color: palette.muted),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          item.analysisContent,
          style: textTheme.bodySmall?.copyWith(
            color: palette.textSecondary,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _AnomalyTag extends StatelessWidget {
  const _AnomalyTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final color = label.contains('跌')
        ? palette.downText
        : (label.contains('涨') || label.contains('拉升')
              ? palette.upText
              : palette.brand);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.smAll,
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
