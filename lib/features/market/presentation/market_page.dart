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
import '../../../shared/widgets/section_label.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/state_views.dart';
import '../../settings/application/refresh_prefs.dart';
import '../application/market_controller.dart';
import '../data/market_index_prefs.dart';
import '../../../shared/widgets/numeric.dart';
import '../../../shared/widgets/top_toast.dart';
import '../../../shared/widgets/app_dialog.dart';

/// 市场页：大盘指数概览（MVP 首屏）。
class MarketPage extends ConsumerStatefulWidget {
  const MarketPage({super.key});

  @override
  ConsumerState<MarketPage> createState() => _MarketPageState();
}

class _MarketPageState extends ConsumerState<MarketPage>
    with WidgetsBindingObserver {
  /// 盘中自动刷新间隔：10s 一次，只刷新行情（指数快照），不受「仅 Wi-Fi」限制。
  static const Duration _autoRefreshInterval = Duration(seconds: 10);

  Timer? _autoTimer;
  bool _refreshing = false;
  bool? _visible;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// 页面可见性（底部 Tab 切换时 TickerMode 会关闭）：隐藏即停表，切回再启动并补一次刷新。
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible == _visible) {
      return;
    }
    final wasVisible = _visible;
    _visible = visible;
    if (visible) {
      _startAutoTimer();
      if (wasVisible == false) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _autoRefresh());
      }
    } else {
      _autoTimer?.cancel();
      _autoTimer = null;
    }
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
      if (_visible ?? false) {
        _startAutoTimer();
        _autoRefresh();
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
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
    await _refresh(showMeteredHint: false, respectWifiOnly: false);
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
  Future<void> _refresh({
    bool showMeteredHint = true,
    bool respectWifiOnly = true,
  }) async {
    if (_refreshing) {
      return;
    }
    if (respectWifiOnly && !await _allowedToRefresh()) {
      if (showMeteredHint && mounted) {
        showAppNotice(
          context,
          '已开启「仅 Wi-Fi 刷新」，当前为移动网络，已跳过本次刷新',
          success: false,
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
      showAppNotice(context, error.userMessage, success: false);
    } finally {
      _refreshing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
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
                  AppSpacing.sm,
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
                    AppSpacing.sm,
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
                    const SizedBox(height: AppSpacing.xs),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _TextLink(
                            label: '全部大盘指数',
                            onTap: () => context.push('/indices/broad'),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                            ),
                            child: Text(
                              '·',
                              style: TextStyle(color: palette.muted),
                            ),
                          ),
                          _TextLink(
                            label: '指数总览',
                            onTap: () => context.push('/indices'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const _SpecialDataEntry(),
                    const SizedBox(height: AppSpacing.lg),
                    const _AboutDataCard(),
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
          return AppDialog(
            title: '展示设置',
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
    final titleText = Text(
      title,
      style: textTheme.titleMedium?.copyWith(
        fontSize: 18,
        color: palette.text,
        fontWeight: FontWeight.w700,
      ),
    );
    final statusText = subtitle == null
        ? null
        : Text(
            subtitle!,
            style: textTheme.bodySmall?.copyWith(color: palette.muted),
          );
    final editButton = onEdit == null
        ? null
        : IconButton(
            onPressed: onEdit,
            tooltip: '编辑展示的指数',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 28, height: 28),
            icon: Icon(Icons.tune, size: 18, color: palette.muted),
          );

    // 标题 → 弹性空白 → 数据时间（紧挨配置图标）。窄屏时间放不下时
    // 用 FittedBox 轻微缩放，而不是换行或省略号，保证日期完整。
    return Row(
      // 标题、日期与编辑图标按垂直居中对齐，避免 18px 图标把整行拉偏。
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        titleText,
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(fit: BoxFit.scaleDown, child: statusText),
          ),
        ),
        if (editButton != null) ...[
          const SizedBox(width: AppSpacing.xs),
          editButton,
        ],
      ],
    );
  }
}

/// 区块尾部的纯文字链接：不加按钮内边距，只占一行文字高度。
class _TextLink extends StatelessWidget {
  const _TextLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.smAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: palette.brand, fontWeight: FontWeight.w600),
        ),
      ),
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

/// 市场页「市场数据」：热门入口 2×2 宫格 + 其余入口折叠。
///
/// 10 个入口若全按行铺开约 700pt，热门功能会被推到第三屏；这里把
/// 涨跌停/热榜/龙虎榜/竞价做成宫格，其余按组折叠（默认收起）。
class _SpecialDataEntry extends StatefulWidget {
  const _SpecialDataEntry();

  @override
  State<_SpecialDataEntry> createState() => _SpecialDataEntryState();
}

/// 入口：图标、标题、短副标题、路由。
typedef _MarketEntry = (
  IconData icon,
  String title,
  String subtitle,
  String route,
);

class _SpecialDataEntryState extends State<_SpecialDataEntry> {
  static const _hot = <_MarketEntry>[
    (Icons.local_fire_department_rounded, '涨跌停专题', '涨停统计 · 连板天梯', '/limit-up'),
    (Icons.trending_up_rounded, '同花顺热榜', '飙升榜 · 热股榜', '/hot-stocks'),
    (Icons.leaderboard_rounded, '龙虎榜', '机构榜 · 游资榜', '/dragon-tiger'),
    (Icons.gavel_rounded, '集合竞价', '基准 · 机会 · 快照', '/auction'),
  ];

  static const _more = <(String, List<_MarketEntry>)>[
    (
      '资金与席位',
      [
        (Icons.bolt_rounded, '异动', '监控 · 当日解读', '/anomaly'),
        (Icons.inventory_2_rounded, '期货仓单', '按合约查仓单', '/futures/receipts'),
      ],
    ),
    (
      '发行与基金',
      [
        (
          Icons.event_available_rounded,
          '新股与募资',
          'A 股 · 港股 · 基金',
          '/new-shares',
        ),
        (Icons.public_rounded, 'QDII 额度', '分类额度与限额', '/fund/qdii-quota'),
      ],
    ),
    (
      '工具',
      [
        (Icons.compare_arrows_rounded, '批量对比', '区间走势对比', '/compare'),
        (Icons.query_stats_rounded, '基金回测', '在线运行回测', '/fund-backtest'),
      ],
    ),
  ];

  bool _expanded = false;

  int get _moreCount => _more.fold(0, (sum, group) => sum + group.$2.length);

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '市场数据',
          style: textTheme.titleMedium?.copyWith(
            fontSize: 18,
            color: palette.text,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _MarketEntryGrid(entries: _hot),
        const SizedBox(height: AppSpacing.md),
        _MoreToggle(
          expanded: _expanded,
          count: _moreCount,
          onTap: () => setState(() => _expanded = !_expanded),
        ),
        if (_expanded) ...[
          for (final (group, entries) in _more) ...[
            SectionLabel(group),
            for (final (icon, title, subtitle, route) in entries)
              _MarketEntryRow(
                icon: icon,
                title: title,
                subtitle: subtitle,
                route: route,
              ),
          ],
        ],
      ],
    );
  }
}

/// 热门入口 2 列宫格：每格一图标 + 标题 + 单行副标题。
class _MarketEntryGrid extends StatelessWidget {
  const _MarketEntryGrid({required this.entries});

  final List<_MarketEntry> entries;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    const gap = AppSpacing.md;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (icon, title, subtitle, route) in entries)
              SizedBox(
                width: width,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: AppRadius.mdAll,
                    boxShadow: AppShadow.card(palette),
                  ),
                  child: Material(
                    color: palette.panel,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.mdAll,
                      side: BorderSide(color: palette.line),
                    ),
                    child: InkWell(
                      onTap: () => context.push(route),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(icon, size: 20, color: palette.brand),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: palette.text,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: palette.muted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// 「更多市场数据」折叠开关行。
class _MoreToggle extends StatelessWidget {
  const _MoreToggle({
    required this.expanded,
    required this.count,
    required this.onTap,
  });

  final bool expanded;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.mdAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Icon(Icons.grid_view_rounded, size: 16, color: palette.muted),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '更多市场数据',
              style: textTheme.bodyMedium?.copyWith(
                color: palette.text,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              '· $count',
              style: textTheme.bodySmall?.copyWith(color: palette.muted),
            ),
            const Spacer(),
            AnimatedRotation(
              turns: expanded ? 0.5 : 0,
              duration: AppMotion.short,
              child: Icon(
                Icons.expand_more_rounded,
                size: 20,
                color: palette.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 折叠区内的一行入口（沿用原行样式）。
class _MarketEntryRow extends StatelessWidget {
  const _MarketEntryRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.route,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String route;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => context.push(route),
      borderRadius: AppRadius.mdAll,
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
                    style: textTheme.bodySmall?.copyWith(color: palette.muted),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 18, color: palette.muted),
          ],
        ),
      ),
    );
  }
}

/// 「关于数据」：默认收起，点开看完整说明，避免尾部常驻大段文字。
class _AboutDataCard extends StatefulWidget {
  const _AboutDataCard();

  @override
  State<_AboutDataCard> createState() => _AboutDataCardState();
}

class _AboutDataCardState extends State<_AboutDataCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => setState(() => _expanded = !_expanded),
      borderRadius: AppRadius.lgAll,
      child: SectionCard(
        title: '关于数据',
        trailing: AnimatedRotation(
          turns: _expanded ? 0.5 : 0,
          duration: AppMotion.short,
          child: Icon(
            Icons.expand_more_rounded,
            size: 20,
            color: palette.muted,
          ),
        ),
        child: _expanded
            ? Text(
                '点击指数卡片查看详情。行情快照来自同花顺金融数据接口，'
                '盘中缓存 30 秒、盘后 5 分钟；无网络时展示本地缓存并提示时效。',
                style: textTheme.bodySmall?.copyWith(
                  color: palette.textSecondary,
                ),
              )
            : Text(
                '数据来源与缓存说明',
                style: textTheme.bodySmall?.copyWith(color: palette.muted),
              ),
      ),
    );
  }
}
