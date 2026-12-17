import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../shared/tokens/tokens.dart';

/// 主壳（市场 / 自选 / 资讯 / 设置）。
///
/// 使用 `StatefulShellRoute.indexedStack` 保留各 Tab 的滚动位置与页面状态。
/// 窄屏为底部 `NavigationBar`，宽屏（≥ [AppLayout.railBreakpoint]）切换为左侧
/// `NavigationRail`，把纵向空间留给内容。
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const List<({IconData icon, IconData selectedIcon, String label})>
  _destinations = [
    (
      icon: Icons.candlestick_chart_outlined,
      selectedIcon: Icons.candlestick_chart_rounded,
      label: '市场',
    ),
    (
      icon: Icons.star_border_rounded,
      selectedIcon: Icons.star_rounded,
      label: '自选',
    ),
    (
      icon: Icons.newspaper_outlined,
      selectedIcon: Icons.newspaper_rounded,
      label: '资讯',
    ),
    (
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
      label: '设置',
    ),
  ];

  void _goBranch(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < AppLayout.railBreakpoint) {
          return Scaffold(
            body: navigationShell,
            bottomNavigationBar: NavigationBar(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _goBranch,
              destinations: [
                for (final item in _destinations)
                  NavigationDestination(
                    icon: Icon(item.icon),
                    selectedIcon: Icon(item.selectedIcon),
                    label: item.label,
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
                indicatorColor: palette.brand.withValues(alpha: 0.14),
                destinations: [
                  for (final item in _destinations)
                    NavigationRailDestination(
                      icon: Icon(item.icon),
                      selectedIcon: Icon(
                        item.selectedIcon,
                        color: palette.brand,
                      ),
                      label: Text(item.label),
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
            tooltip: '搜索 thscode',
            onPressed: () => context.push('/search'),
            icon: Icon(Icons.search_rounded, color: palette.textSecondary),
          ),
        const SizedBox(width: AppSpacing.sm),
      ],
    );
  }
}
