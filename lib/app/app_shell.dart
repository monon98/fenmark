import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../shared/tokens/tokens.dart';

/// 主壳（底部 3 Tab：市场 / 自选 / 设置）。
///
/// 使用 `StatefulShellRoute.indexedStack` 保留各 Tab 的滚动位置与页面状态。
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.candlestick_chart_outlined),
            selectedIcon: Icon(Icons.candlestick_chart_rounded),
            label: '市场',
          ),
          NavigationDestination(
            icon: Icon(Icons.star_border_rounded),
            selectedIcon: Icon(Icons.star_rounded),
            label: '自选',
          ),
          NavigationDestination(
            icon: Icon(Icons.newspaper_outlined),
            selectedIcon: Icon(Icons.newspaper_rounded),
            label: '资讯',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: '设置',
          ),
        ],
      ),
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
            tooltip: '搜索标的',
            onPressed: () => context.push('/search'),
            icon: Icon(Icons.search_rounded, color: palette.textSecondary),
          ),
        const SizedBox(width: AppSpacing.sm),
      ],
    );
  }
}
