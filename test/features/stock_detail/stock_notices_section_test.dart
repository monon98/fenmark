import 'package:dio/dio.dart';
import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/di/providers.dart';
import 'package:fenmark/core/models/stock_notice.dart';
import 'package:fenmark/core/network/hithink_client.dart';
import 'package:fenmark/features/news/application/news_providers.dart';
import 'package:fenmark/features/stock_detail/presentation/widgets/stock_notices_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/fake_news_marks.dart';

class _NoticeClient extends HithinkFinanceClient {
  _NoticeClient() : super(dio: Dio());

  final calls = <String>[];

  @override
  Future<StockNoticePage> fetchStockNotices(
    String thscode, {
    String ctime = '0',
    String classify = 'all',
    int limit = 20,
  }) async {
    calls.add(classify);
    if (classify != 'all') {
      return const StockNoticePage(
        items: [
          StockNotice(
            seq: '2',
            title: '同花顺：2026年半年度分红派息实施公告',
            date: '2026-09-15',
          ),
        ],
        types: [
          StockNoticeType(name: '全部', value: 'all', stat: 2),
          StockNoticeType(name: '业绩', value: 'eq-f1001', stat: 1),
        ],
        total: 2,
        nextCtime: '',
      );
    }
    return const StockNoticePage(
      items: [
        StockNotice(seq: '1', title: '同花顺：2026年三季度报告', date: '2026-10-23'),
        StockNotice(
          seq: '2',
          title: '同花顺：2026年半年度分红派息实施公告',
          date: '2026-09-15',
        ),
      ],
      types: [
        StockNoticeType(name: '全部', value: 'all', stat: 2),
        StockNoticeType(name: '业绩', value: 'eq-f1001', stat: 1),
      ],
      total: 2,
      nextCtime: 'D2',
    );
  }
}

class _EmptyNoticeClient extends HithinkFinanceClient {
  _EmptyNoticeClient() : super(dio: Dio());

  @override
  Future<StockNoticePage> fetchStockNotices(
    String thscode, {
    String ctime = '0',
    String classify = 'all',
    int limit = 20,
  }) async {
    return const StockNoticePage(items: [], types: [], total: 0, nextCtime: '');
  }
}

Widget _wrap(Widget child, HithinkFinanceClient client) {
  return ProviderScope(
    overrides: [
      hithinkClientProvider.overrideWithValue(client),
      newsMarksProvider.overrideWith(FakeNewsMarksController.new),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('个股公告：展示最近条目与「查看全部」', (tester) async {
    final client = _NoticeClient();
    await tester.pumpWidget(
      _wrap(const StockNoticesSection(thscode: '300033.SZ'), client),
    );
    await tester.pumpAndSettle();

    expect(find.text('公告'), findsOneWidget);
    expect(find.text('查看全部'), findsOneWidget);
    expect(find.textContaining('三季度报告'), findsOneWidget);
    expect(find.text('2026-10-23'), findsOneWidget);
    // 分类 chips 已迁至「查看全部」后的公告页，卡片内不再渲染。
    expect(find.text('业绩'), findsNothing);
    expect(tester.takeException(), isNull);
    // 释放公告列表的 5 分钟 keepAlive Timer。
    await tester.pump(const Duration(minutes: 6));
  });

  testWidgets('个股公告：无数据时展示空态', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const StockNoticesSection(thscode: '300033.SZ'),
        _EmptyNoticeClient(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('公告'), findsOneWidget);
    expect(find.text('暂无公告'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(minutes: 6));
  });

  testWidgets('公告页：默认列表与分类切换重新拉取', (tester) async {
    final client = _NoticeClient();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [hithinkClientProvider.overrideWithValue(client)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const StockNoticesPage(thscode: '300033.SZ'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('全部'), findsOneWidget);
    expect(find.text('业绩'), findsOneWidget);
    expect(find.textContaining('三季度报告'), findsOneWidget);

    await tester.tap(find.text('业绩'));
    await tester.pumpAndSettle();

    expect(client.calls, ['all', 'eq-f1001']);
    expect(find.textContaining('半年度分红派息'), findsOneWidget);
    expect(find.textContaining('三季度报告'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(minutes: 6));
  });

  testWidgets('个股公告：点击进入详情后记录已读并显示标签', (tester) async {
    final client = _NoticeClient();
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: const StockNoticesSection(thscode: '300033.SZ'),
            ),
          ),
        ),
        GoRoute(
          path: '/news/notice',
          builder: (context, state) => const Scaffold(body: Text('公告详情页')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hithinkClientProvider.overrideWithValue(client),
          newsMarksProvider.overrideWith(FakeNewsMarksController.new),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('已读'), findsNothing);

    await tester.tap(find.textContaining('三季度报告'));
    await tester.pumpAndSettle();
    expect(find.text('公告详情页'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('已读'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(StockNoticesSection)),
      listen: false,
    );
    final marks = container.read(newsMarksProvider).valueOrNull!;
    expect(marks.isRead('notice:1'), isTrue);
    expect(marks.isRead('1'), isFalse);
    await tester.pump(const Duration(minutes: 6));
  });
}
