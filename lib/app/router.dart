import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/di/providers.dart';
import '../features/market/presentation/market_page.dart';
import '../features/onboarding/presentation/onboarding_page.dart';
import '../features/search/presentation/search_page.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/settings/presentation/token_edit_page.dart';
import '../features/stock_detail/presentation/stock_detail_page.dart';
import '../features/watchlist/presentation/watchlist_page.dart';
import 'app_shell.dart';

/// 路由表（`docs/routing-and-state-management.md` §2）：
///
/// ```
/// /onboarding                      首次引导（未配置 Key）
/// /market · /watchlist · /settings 底部三 Tab（ShellRoute + IndexedStack）
/// /search                          全局搜索
/// /settings/token                  更换 API Key
/// /stock/:thscode                  个股详情
/// ```
final routerProvider = Provider<GoRouter>((ref) {
  final tokenState = ref.watch(apiTokenControllerProvider);
  final loading = tokenState.isLoading;
  final hasToken = (tokenState.valueOrNull ?? '').isNotEmpty;

  return GoRouter(
    initialLocation: '/market',
    redirect: (context, state) {
      if (loading) {
        // 等待安全存储读取完成，避免闪一下 onboarding。
        return null;
      }
      final location = state.matchedLocation;
      final atOnboarding = location == '/onboarding';
      if (!hasToken && !atOnboarding) {
        return '/onboarding';
      }
      if (hasToken && atOnboarding) {
        return '/market';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/market',
                builder: (context, state) => const MarketPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/watchlist',
                builder: (context, state) => const WatchlistPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsPage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(path: '/search', builder: (context, state) => const SearchPage()),
      GoRoute(
        path: '/settings/token',
        builder: (context, state) => const TokenEditPage(),
      ),
      GoRoute(
        path: '/stock/:thscode',
        builder: (context, state) =>
            StockDetailPage(thscode: state.pathParameters['thscode']!),
      ),
    ],
  );
});
