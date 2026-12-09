import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_shell.dart';
import '../../../core/calendar/trading_calendar_provider.dart';
import '../../../core/config/market_clock.dart';
import '../../../core/config/market_indices.dart';
import '../../../core/error/app_error.dart';
import '../../../core/network/network_probe.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/tokens/tokens.dart';
import '../../../shared/widgets/app_filter_chip.dart';
import '../../../shared/widgets/quote_widgets.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/state_views.dart';
import '../../settings/application/refresh_prefs.dart';
import '../application/market_controller.dart';
import '../data/market_index_prefs.dart';
import '../../../shared/widgets/numeric.dart';

/// 市场页：大盘指数概览（MVP 首屏）。
class MarketPage extends ConsumerStatefulWidget {
  const MarketPage({super.key});

  @override
  ConsumerState<MarketPage> createState() => _MarketPageState();
}

class _MarketPageState extends ConsumerState<MarketPage>
    with WidgetsBindingObserver {
  /// 盘中自动刷新间隔。开盘时段 30s 与行情缓存 TTL（盘中 30s）对齐，
  /// 一次自动刷新最多产生一次真实请求。
  static const Duration _autoRefreshInterval = Duration(seconds: 30);

  Timer? _autoTimer;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startAutoTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoTimer?.cancel();
    super.dispose();
  }

  /// 后台 / 息屏期间停掉轮询，回到前台再恢复并补一次刷新。
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startAutoTimer();
      _autoRefresh();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _autoTimer?.cancel();
      _autoTimer = null;
    }
  }

  void _startAutoTimer() {
    _autoTimer?.cancel();
    _autoTimer = Timer.periodic(_autoRefreshInterval, (_) => _autoRefresh());
  }

  /// 计时器到点：只在交易时段、且没有刷新在途时触发，盘后空转一次请求都不发。
  Future<void> _autoRefresh() async {
    if (!mounted || !MarketClock.isTrading() || _refreshing) {
      return;
    }
    await _refresh(showMeteredHint: false);
  }

  /// 「仅 Wi-Fi 刷新」闸门：返回 `false` 表示本次刷新应被跳过。
  Future<bool> _allowedToRefresh() async {
    final wifiOnly = ref.read(wifiOnlyRefreshProvider).valueOrNull ?? false;
    if (!wifiOnly) {
      return true;
    }
    final metered = await ref.read(networkProbeProvider).isMetered();
    return !metered;
  }

  /// 下拉/自动刷新：失败时保留旧数据，只用 SnackBar 提示，避免整页变成错误页。
  ///
  /// 自动刷新被 Wi-Fi 开关拦下时不提示（用户没在等这次刷新），
  /// 下拉刷新被拦下时必须提示，否则用户会以为「拉了没反应」。
  Future<void> _refresh({bool showMeteredHint = true}) async {
    if (_refreshing) {
      return;
    }
    if (!await _allowedToRefresh()) {
      if (showMeteredHint && mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('已开启「仅 Wi-Fi 刷新」，当前为移动网络，已跳过本次刷新')),
          );
      }
      return;
    }
    _refreshing = true;
    try {
      final error = await ref
          .read(marketViewControllerProvider.notifier)
          .refresh();
      if (error == null || !mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.userMessage)));
    } finally {
      _refreshing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final state = ref.watch(marketViewControllerProvider);
    final columns = ref.watch(marketIndexColumnsProvider).valueOrNull ?? 2;
    // 交易日历异步到达后重绘「盘中/收盘」与自动刷新判定；值本身不需要展示。
    ref.watch(tradingCalendarProvider);

    return Scaffold(
      appBar: const TabAppBar(title: '市场'),
      body: Stack(
        children: [
          RefreshIndicator(
            color: palette.brand,
            onRefresh: _refresh,
            child: state.when(
              loading: () => ListView(
                // 骨架也要可下拉：首屏加载时用户照样能触发刷新。
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.md,
                  AppSpacing.page,
                  AppSpacing.xxl,
                ),
                children: [
                  const _SkeletonHeader(),
                  const SizedBox(height: AppSpacing.md),
                  SkeletonIndexGrid(count: columns * 2),
                  const SizedBox(height: AppSpacing.sm),
                  const SkeletonBox(width: 140, height: 20),
                  const SizedBox(height: AppSpacing.md),
                  const SkeletonBox(width: double.infinity, height: 64),
                  const SizedBox(height: AppSpacing.md),
                  const SkeletonBox(width: double.infinity, height: 96),
                ],
              ),
              error: (error, _) => ErrorView(
                error: error is AppException
                    ? error.error
                    : const UnknownError(),
                onRetry: _refresh,
                onOpenSettings: () => context.push('/settings/token'),
              ),
              data: (view) {
                final selected =
                    ref.watch(marketIndexSelectionProvider).valueOrNull ??
                    kDefaultMarketIndexCodes;
                final byCode = <String, MarketIndex>{
                  for (final item in view.indices) item.thscode: item,
                };
                final shown = <MarketIndex>[
                  for (final code in selected)
                    if (byCode[code] != null) byCode[code]!,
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
                    _SectionHeader(
                      title: '大盘指数',
                      subtitle: _statusLine(view.asOf),
                      onEdit: () => _editIndices(context, ref),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (view.stale && view.error != null)
                      StaleNotice(error: view.error!, onRetry: _refresh),
                    // 用 Wrap + 等宽卡片代替固定宽高比的 GridView：
                    // GridView 的高度由宽高比算死，字号/系统字体缩放一变就
                    // 「BOTTOM OVERFLOWED」。Wrap 让卡片按内容自然撑高，永不溢出。
                    LayoutBuilder(
                      builder: (context, constraints) {
                        const gap = AppSpacing.md;
                        final cardWidth =
                            (constraints.maxWidth - gap * (columns - 1)) /
                            columns;
                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (final item in shown)
                              SizedBox(
                                width: cardWidth,
                                child: _IndexCard(
                                  index: item,
                                  compact: columns >= 3,
                                  // 指数代码同样走个股详情路由：详情页会按 asset_type 解析名称。
                                  onTap: () =>
                                      context.push('/stock/${item.thscode}'),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => context.push('/indices/broad'),
                        icon: const Icon(Icons.unfold_more, size: 18),
                        label: const Text('展开全部大盘指数'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _IndexOverviewEntry(onTap: () => context.push('/indices')),
                    const SizedBox(height: AppSpacing.md),
                    const _SpecialDataEntry(),
                    const SizedBox(height: AppSpacing.lg),
                    SectionCard(
                      title: '关于数据',
                      child: Text(
                        '点击指数卡片查看详情。行情快照来自同花顺金融数据接口，'
                        '盘中缓存 30 秒、盘后 5 分钟；无网络时展示本地缓存并提示时效。',
                        style: textTheme.bodySmall?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          if (_refreshing)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(minHeight: 2),
            ),
        ],
      ),
    );
  }

  /// 编辑首页展示的指数：全量勾选、至少保留 1 个，确定后写入 app_settings。
  Future<void> _editIndices(BuildContext context, WidgetRef ref) async {
    final current =
        ref.read(marketIndexSelectionProvider).valueOrNull ??
        kDefaultMarketIndexCodes;
    final picked = <String>{...current};
    var chosenColumns = ref.read(marketIndexColumnsProvider).valueOrNull ?? 2;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('展示设置'),
            contentPadding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
            content: SizedBox(
              width: 340,
              height: 460,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        Text(
                          '每行展示',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppPalette.of(context).muted),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        for (final value in const <int>[2, 3])
                          Padding(
                            padding: const EdgeInsets.only(
                              right: AppSpacing.xs,
                            ),
                            child: AppFilterChip(
                              label: '$value 个',
                              selected: chosenColumns == value,
                              onTap: () =>
                                  setState(() => chosenColumns = value),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Expanded(
                    child: ListView(
                      children: [
                        for (final index in kMarketIndices)
                          CheckboxListTile(
                            dense: true,
                            value: picked.contains(index.code),
                            title: Text(index.name),
                            subtitle: Text(
                              index.code,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            onChanged: (value) {
                              setState(() {
                                if (value == true) {
                                  picked.add(index.code);
                                } else if (picked.length > 1) {
                                  picked.remove(index.code);
                                }
                              });
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => setState(() {
                  picked
                    ..clear()
                    ..addAll(kDefaultMarketIndexCodes);
                }),
                child: const Text('恢复默认'),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('取消'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('确定'),
              ),
            ],
          );
        },
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    final ordered = [
      for (final index in kMarketIndices)
        if (picked.contains(index.code)) index.code,
    ];
    await ref.read(marketIndexSelectionProvider.notifier).setCodes(ordered);
    await ref.read(marketIndexColumnsProvider.notifier).set(chosenColumns);
  }

  /// 顶部数据时间：`MM-dd HH:mm · 交易中/已收盘/休市`（本地交易时钟 + 接口交易日历）。
  String _statusLine(DateTime? asOf) {
    final time = Fmt.msDateTime(asOf?.millisecondsSinceEpoch);
    final phase = MarketClock.status().label;
    return '$time · $phase';
  }
}

/// 首屏骨架标题行：左侧「大盘指数」，右侧数据时间。
class _SkeletonHeader extends StatelessWidget {
  const _SkeletonHeader();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        SkeletonBox(width: 88, height: 16),
        Spacer(),
        SkeletonBox(width: 132, height: 12),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.subtitle, this.onEdit});

  final String title;
  final String? subtitle;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Row(
      // 标题、日期与编辑图标按垂直居中对齐，避免 18px 图标把整行拉偏。
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          title,
          style: textTheme.titleMedium?.copyWith(
            color: palette.text,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        if (subtitle != null)
          Text(
            subtitle!,
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          ),
        if (onEdit != null) ...[
          const SizedBox(width: AppSpacing.xs),
          IconButton(
            onPressed: onEdit,
            tooltip: '编辑展示的指数',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 28, height: 28),
            icon: Icon(Icons.tune, size: 18, color: palette.muted),
          ),
        ],
      ],
    );
  }
}

class _IndexCard extends StatelessWidget {
  const _IndexCard({
    required this.index,
    required this.onTap,
    this.compact = false,
  });

  final MarketIndex index;
  final VoidCallback onTap;

  /// 一行三张时卡片宽约 100pt，价格数字要小一档才不会挤压/溢出。
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final quote = index.quote;
    final color = palette.riseFall(quote.priceChange);
    // 外层只负责阴影，内层 Material 承担裁剪与点击水波纹；
    // 阴影用 token（shadowSm 对应的 AppShadow.card），避免与 SectionCard 视觉割裂。
    return Container(
      decoration: BoxDecoration(
        borderRadius: AppRadius.lgAll,
        boxShadow: AppShadow.card(palette),
      ),
      child: Material(
        color: palette.panel,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: BorderSide(color: palette.line),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(compact ? AppSpacing.md : AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  index.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  Fmt.price(quote.lastPrice),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tabular(
                    (compact ? textTheme.titleMedium : textTheme.titleLarge)
                        ?.copyWith(color: color, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ChangeBadge(
                  change: quote.priceChange,
                  pct: quote.priceChangeRatioPct,
                  compact: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 市场页入口：进入指数总览（390 只同花顺指数/板块）。
class _SpecialDataEntry extends StatelessWidget {
  const _SpecialDataEntry();

  static const _groups = <(String, List<(IconData, String, String, String)>)>[
    (
      '行情与资金',
      [
        (
          Icons.local_fire_department_rounded,
          '涨跌停专题',
          '涨停统计 / 连板天梯 / 涨停跌停炸板池',
          '/limit-up',
        ),
        (
          Icons.local_fire_department_rounded,
          '同花顺热榜',
          '飙升榜 / 热股榜 / 历史排行',
          '/hot-stocks',
        ),
        (Icons.leaderboard_rounded, '龙虎榜', '全部 / 机构榜 / 游资榜', '/dragon-tiger'),
        (Icons.insights_rounded, '异动', '监控 / 当日解读 / 历史回顾', '/anomaly'),
        (Icons.gavel_rounded, '集合竞价', '基准 / 竞价机会 / 自选快照', '/auction'),
      ],
    ),
    (
      '发行与募集',
      [
        (
          Icons.event_available_rounded,
          '新股与募资',
          'A 股申购 / 港股新股 / 基金募集',
          '/new-shares',
        ),
        (
          Icons.public_rounded,
          'QDII 额度',
          '纳指/标普等分类额度与限额基金',
          '/fund/qdii-quota',
        ),
      ],
    ),
    (
      '期货与衍生',
      [(Icons.warehouse_rounded, '期货仓单', '按合约查历史仓单变化', '/futures/receipts')],
    ),
    (
      '工具',
      [
        (
          Icons.compare_arrows_rounded,
          '批量对比',
          'A 股 / 指数 / 场内基金区间走势对比',
          '/compare',
        ),
        (Icons.insights_rounded, '基金回测', '选择基金后运行在线回测', '/fund-backtest'),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SectionCard(
      title: '市场数据',
      child: Column(
        children: [
          for (final (group, entries) in _groups) ...[
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                group,
                style: textTheme.labelSmall?.copyWith(
                  color: palette.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            for (final (icon, title, subtitle, route) in entries)
              InkWell(
                onTap: () => context.push(route),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Row(
                    children: [
                      Icon(icon, size: 20, color: palette.brand),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: textTheme.bodyMedium?.copyWith(
                                color: palette.text,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: textTheme.bodySmall?.copyWith(
                                color: palette.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: palette.muted,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _IndexOverviewEntry extends StatelessWidget {
  const _IndexOverviewEntry({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.lgAll,
      child: SectionCard(
        title: '指数总览',
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: palette.textSecondary,
        ),
        child: Text(
          '同花顺 390 只概念/行业指数，含实时行情、搜索与排序。',
          style: textTheme.bodySmall?.copyWith(color: palette.textSecondary),
        ),
      ),
    );
  }
}
