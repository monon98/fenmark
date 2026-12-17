import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n/l10n.dart';
import '../shared/tokens/tokens.dart';

/// 主壳（市场 / 自选 / 资讯 / 设置）。
///
/// 使用 `StatefulShellRoute.indexedStack` 保留各 Tab 的滚动位置与页面状态。
/// 窄屏为底部 `NavigationBar`，宽屏（≥ [AppLayout.railBreakpoint]）切换为左侧
/// `NavigationRail`，把纵向空间留给内容。
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const List<({IconData icon, IconData selectedIcon})> _destinations = [
    (
      icon: Icons.candlestick_chart_outlined,
      selectedIcon: Icons.candlestick_chart_rounded,
    ),
    (icon: Icons.star_border_rounded, selectedIcon: Icons.star_rounded),
    (icon: Icons.newspaper_outlined, selectedIcon: Icons.newspaper_rounded),
    (icon: Icons.settings_outlined, selectedIcon: Icons.settings_rounded),
  ];

  String _labelOf(int index, AppLocalizations l10n) => switch (index) {
    0 => l10n.navMarket,
    1 => l10n.navWatchlist,
    2 => l10n.navNews,
    _ => l10n.navSettings,
  };

  void _goBranch(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = L10n.current;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < AppLayout.railBreakpoint) {
          return Scaffold(
            body: navigationShell,
            bottomNavigationBar: NavigationBar(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _goBranch,
              destinations: [
                for (var i = 0; i < _destinations.length; i++)
                  NavigationDestination(
                    icon: Icon(_destinations[i].icon),
                    selectedIcon: Icon(_destinations[i].selectedIcon),
                    label: _labelOf(i, l10n),
                  ),
              ],
            ),
          );
        }
        return Scaffold(
          body: Row(
            children: [
              NavigationRail(
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: _goBranch,
                labelType: NavigationRailLabelType.all,
                // 英文标签比两字中文宽：给 Rail 足够的标签宽度，避免裁切。
                minWidth: 88,
                indicatorColor: palette.brand.withValues(alpha: 0.14),
                destinations: [
                  for (var i = 0; i < _destinations.length; i++)
                    NavigationRailDestination(
                      icon: Icon(_destinations[i].icon),
                      selectedIcon: Icon(
                        _destinations[i].selectedIcon,
                        color: palette.brand,
                      ),
                      label: Text(_labelOf(i, l10n)),
                    ),
                ],
              ),
              VerticalDivider(width: 1, thickness: 1, color: palette.line),
              Expanded(child: navigationShell),
            ],
          ),
        );
      },
    );
  }
}

/// Tab 页统一 AppBar（搜索入口固定在右上角）。
class TabAppBar extends StatelessWidget implements PreferredSizeWidget {
  const TabAppBar({
    super.key,
    required this.title,
    this.showSearch = true,
    this.actions,
  });

  final String title;
  final bool showSearch;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(AppLayout.appBarHeight);

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return AppBar(
      title: Text(title),
      actions: [
        ...?actions,
        if (showSearch)
          IconButton(
            tooltip: L10n.current.commonSearchThscode,
            onPressed: () => context.push('/search'),
            icon: Icon(Icons.search_rounded, color: palette.textSecondary),
          ),
        const SizedBox(width: AppSpacing.sm),
      ],
    );
  }
}
