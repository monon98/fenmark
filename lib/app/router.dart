import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/di/providers.dart';
import '../core/models/news_article.dart';
import '../features/fund/presentation/fund_backtest_page.dart';
import '../features/fund/presentation/fund_backtest_picker_page.dart';
import '../features/fund/presentation/fund_daily_klines_page.dart';
import '../features/fund/presentation/fund_detail_page.dart';
import '../features/fund/presentation/fund_news_page.dart';
import '../features/fund/presentation/fund_manager_page.dart';
import '../features/fund/presentation/fund_offerings_page.dart';
import '../features/market/presentation/index_constituents_page.dart';
import '../features/market/presentation/index_overview_page.dart';
import '../features/market/presentation/qdii_quota_page.dart';
import '../features/market/presentation/anomaly_insight_page.dart';
import '../features/market/presentation/special_data_pages.dart';
import '../features/market/presentation/market_indices_page.dart';
import '../features/market/presentation/dragon_tiger_institution_page.dart';
import '../features/market/presentation/compare_page.dart';
import '../features/market/presentation/futures_receipts_page.dart';
import '../features/market/presentation/market_page.dart';
import 'splash_page.dart';
import '../features/market/presentation/new_share_page.dart';
import '../features/news/presentation/news_detail_page.dart';
import '../features/news/presentation/news_page.dart';
import '../features/news/presentation/notice_detail_page.dart';
import '../features/news/presentation/web_page.dart';
import '../features/news/presentation/stock_news_page.dart';
import '../features/onboarding/presentation/onboarding_page.dart';
import '../features/search/presentation/search_page.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/settings/presentation/token_edit_page.dart';
import '../features/stock_detail/presentation/financial_statements_page.dart';
import '../features/stock_detail/presentation/daily_klines_page.dart';
import '../features/stock_detail/presentation/stock_detail_page.dart';
import '../features/stock_detail/presentation/widgets/stock_notices_section.dart';
import '../features/watchlist/presentation/watchlist_page.dart';
import '../shared/tokens/tokens.dart';
import 'app_shell.dart';
import 'navigation_keys.dart';

/// 路由表（`docs/routing-and-state-management.md` §2）：
///
/// ```
/// /onboarding                      首次引导（未配置 Key）
/// /market · /watchlist · /news · /settings 底部四 Tab（ShellRoute + IndexedStack）
/// /search                          全局搜索
/// /settings/token                  更换 API Key
/// /stock/:thscode                  个股详情
/// ```
/// 详情类页面的统一转场：轻微右滑 + 淡入。
///
/// 默认的 Material 转场是「整屏缩放」，在行情列表连点几行时观感很重；
/// 这里只挪 6% 宽度并配合 `AppMotion.standard`，回退用 `AppMotion.short`，
/// 让「返回」比「进入」略快，符合层级感（`ui-design-spec` §2.4）。
CustomTransitionPage<void> _detailPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: AppMotion.standard,
    reverseTransitionDuration: AppMotion.short,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.curveEnter,
        reverseCurve: AppMotion.curveExit,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.06, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  // Key 状态变化时只让 GoRouter 重新执行 redirect，不重建整个路由器：
  // 重建会替换导航栈，后台恢复 / 引导页保存 Key 时容易抖动。
  final refresh = ValueNotifier<int>(0);
  ref.onDispose(refresh.dispose);
  // 首次读到 Key 之后不再用启动页拦住正常页面：设置页保存 Key 时
  // 也会短暂进入 loading，那时应留在原页面而不是被弹回启动页。
  var booted = false;
  ref.listen<AsyncValue<String?>>(apiTokenControllerProvider, (_, next) {
    if (!next.isLoading) {
      booted = true;
    }
    refresh.value++;
  });

  return GoRouter(
    navigatorKey: ref.watch(rootNavigatorKeyProvider),
    initialLocation: '/market',
    refreshListenable: refresh,
    redirect: (context, state) {
      final tokenState = ref.read(apiTokenControllerProvider);
      final location = state.matchedLocation;
      if (tokenState.isLoading && !booted) {
        // 安全存储读完前停在启动页：数据页一旦挂载就会缓存无 Key 的错误态。
        return location == '/splash' ? null : '/splash';
      }
      final hasToken = (tokenState.valueOrNull ?? '').isNotEmpty;
      if (!hasToken && location != '/onboarding') {
        return '/onboarding';
      }
      if (hasToken && location == '/splash') {
        return '/market';
      }
      if (hasToken && location == '/onboarding') {
        return '/market';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashPage()),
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
                path: '/news',
                builder: (context, state) => const NewsPage(),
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
        path: '/news/notice',
        builder: (context, state) {
          final extra = state.extra;
          final seq = extra is String
              ? extra
              : state.uri.queryParameters['seq'] ?? '';
          return NoticeDetailPage(seq: seq);
        },
      ),
      GoRoute(
        path: '/news/web',
        pageBuilder: (context, state) {
          final extra = state.extra;
          final url = extra is String
              ? extra
              : state.uri.queryParameters['url'] ?? '';
          final title = state.uri.queryParameters['title'];
          return _detailPage(state, WebPage(url: url, title: title));
        },
      ),
      GoRoute(
        path: '/news/view',
        pageBuilder: (context, state) {
          final article = state.extra;
          if (article is! NewsArticle) {
            return _detailPage(state, const NewsPage());
          }
          return _detailPage(state, NewsDetailPage(article: article));
        },
      ),
      GoRoute(path: '/limit-pool', redirect: (context, state) => '/limit-up'),
      GoRoute(
        path: '/limit-up',
        builder: (context, state) => const LimitUpTopicPage(),
      ),
      GoRoute(
        path: '/indices',
        pageBuilder: (context, state) =>
            _detailPage(state, const IndexOverviewPage()),
      ),
      GoRoute(path: '/sentiment', redirect: (context, state) => '/limit-up'),
      GoRoute(
        path: '/dragon-tiger',
        pageBuilder: (context, state) =>
            _detailPage(state, const DragonTigerPage()),
      ),
      GoRoute(
        path: '/hot-stocks',
        pageBuilder: (context, state) =>
            _detailPage(state, const HotStockPage()),
      ),
      GoRoute(path: '/abnormal', redirect: (context, state) => '/anomaly'),
      GoRoute(
        path: '/anomaly-insight',
        redirect: (context, state) => '/anomaly',
      ),
      GoRoute(
        path: '/anomaly',
        pageBuilder: (context, state) =>
            _detailPage(state, const AnomalyPage()),
      ),
      GoRoute(
        path: '/new-shares',
        pageBuilder: (context, state) =>
            _detailPage(state, const NewSharePage()),
      ),
      GoRoute(
        path: '/auction',
        pageBuilder: (context, state) =>
            _detailPage(state, const AuctionPage()),
      ),
      GoRoute(
        path: '/dragon-tiger/:thscode',
        pageBuilder: (context, state) => _detailPage(
          state,
          DragonTigerInstitutionPage(
            thscode: state.pathParameters['thscode'] ?? '',
            name: state.uri.queryParameters['name'] ?? '',
            date: state.uri.queryParameters['date'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/department/:departmentId',
        pageBuilder: (context, state) => _detailPage(
          state,
          DepartmentPage(
            departmentId: state.pathParameters['departmentId'] ?? '',
            departmentName: state.uri.queryParameters['name'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/futures/receipts',
        pageBuilder: (context, state) =>
            _detailPage(state, const FuturesReceiptsPage()),
      ),
      GoRoute(
        path: '/index/:thscode/constituents',
        pageBuilder: (context, state) => _detailPage(
          state,
          IndexConstituentsPage(thscode: state.pathParameters['thscode'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/settings/token',
        pageBuilder: (context, state) =>
            _detailPage(state, const TokenEditPage()),
      ),
      GoRoute(
        path: '/stock/:thscode/financials',
        pageBuilder: (context, state) => _detailPage(
          state,
          FinancialStatementsPage(thscode: state.pathParameters['thscode']!),
        ),
      ),
      GoRoute(
        path: '/stock/:thscode/notices',
        pageBuilder: (context, state) => _detailPage(
          state,
          StockNoticesPage(thscode: state.pathParameters['thscode']!),
        ),
      ),
      GoRoute(
        path: '/stock/:thscode/news',
        pageBuilder: (context, state) => _detailPage(
          state,
          StockNewsPage(thscode: state.pathParameters['thscode']!),
        ),
      ),
      GoRoute(
        path: '/stock/:thscode',
        pageBuilder: (context, state) => _detailPage(
          state,
          StockDetailPage(thscode: state.pathParameters['thscode']!),
        ),
      ),
      GoRoute(
        path: '/indices/broad',
        pageBuilder: (context, state) =>
            _detailPage(state, const MarketIndicesPage()),
      ),
      GoRoute(
        path: '/stock/:thscode/daily-k',
        pageBuilder: (context, state) => _detailPage(
          state,
          DailyKlinesPage(thscode: state.pathParameters['thscode']!),
        ),
      ),
      GoRoute(
        path: '/fund/:thscode/backtest',
        pageBuilder: (context, state) => _detailPage(
          state,
          FundBacktestPage(thscode: state.pathParameters['thscode'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/fund/qdii-quota',
        builder: (context, state) => const QdiiQuotaPage(),
      ),
      GoRoute(
        path: '/fund/offerings',
        pageBuilder: (context, state) =>
            _detailPage(state, const FundOfferingsPage()),
      ),
      GoRoute(
        path: '/fund/managers/:managerId',
        pageBuilder: (context, state) => _detailPage(
          state,
          FundManagerPage(managerId: state.pathParameters['managerId']!),
        ),
      ),
      GoRoute(
        path: '/fund-backtest',
        builder: (context, state) => const FundBacktestPickerPage(),
      ),
      GoRoute(
        path: '/compare',
        builder: (context, state) => const ComparePage(),
      ),
      GoRoute(
        path: '/fund/:thscode/daily-k',
        builder: (context, state) =>
            FundDailyKlinesPage(thscode: state.pathParameters['thscode'] ?? ''),
      ),
      GoRoute(
        path: '/fund/:thscode/news',
        pageBuilder: (context, state) => _detailPage(
          state,
          FundNewsListPage(thscode: state.pathParameters['thscode']!),
        ),
      ),
      GoRoute(
        path: '/fund/:thscode',
        pageBuilder: (context, state) {
          final extra = state.extra;
          return _detailPage(
            state,
            FundDetailPage(
              thscode: state.pathParameters['thscode']!,
              name: extra is String ? extra : null,
            ),
          );
        },
      ),
    ],
  );
});
