import 'package:fenmark/app/app_shell.dart';
import 'package:fenmark/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

GoRouter _router() => GoRouter(
  initialLocation: '/market',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          AppShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/market',
              builder: (context, state) => const Text('市场页内容'),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/watchlist',
              builder: (context, state) => const Text('自选页内容'),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/news',
              builder: (context, state) => const Text('资讯页内容'),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/settings',
              builder: (context, state) => const Text('设置页内容'),
            ),
          ],
        ),
      ],
    ),
  ],
);

Future<void> _pumpShell(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp.router(theme: AppTheme.dark(), routerConfig: _router()),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('宽屏使用左侧 NavigationRail 切换四个分支', (tester) async {
    await _pumpShell(tester, const Size(1200, 800));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('市场页内容'), findsOneWidget);

    await tester.tap(find.text('自选'));
    await tester.pumpAndSettle();
    expect(find.text('自选页内容'), findsOneWidget);

    await tester.tap(find.text('资讯'));
    await tester.pumpAndSettle();
    expect(find.text('资讯页内容'), findsOneWidget);

    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();
    expect(find.text('设置页内容'), findsOneWidget);
  });

  testWidgets('窄屏保持底部 NavigationBar 且不显示 Rail', (tester) async {
    await _pumpShell(tester, const Size(390, 844));

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('市场页内容'), findsOneWidget);

    await tester.tap(find.text('自选'));
    await tester.pumpAndSettle();
    expect(find.text('自选页内容'), findsOneWidget);
  });

  testWidgets('断点 840 两侧：839 用底部栏、840 用 Rail', (tester) async {
    await _pumpShell(tester, const Size(839, 800));
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    tester.view.physicalSize = const Size(840, 800);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });
}
