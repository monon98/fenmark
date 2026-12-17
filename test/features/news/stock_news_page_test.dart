import 'package:dio/dio.dart';
import 'package:fenmark/core/di/providers.dart';
import 'package:fenmark/core/models/news_article.dart';
import 'package:fenmark/core/network/hithink_client.dart';
import 'package:fenmark/features/news/application/news_providers.dart';
import 'package:fenmark/features/news/presentation/stock_news_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/fake_news_marks.dart';

class _FakeStockNewsClient extends HithinkFinanceClient {
  _FakeStockNewsClient(this.items) : super(dio: Dio());

  final List<StockNewsItem> items;

  @override
  Future<StockTimelinePage> fetchStockTimeline(
    String thscode, {
    String offset = 'first',
    int size = 20,
  }) async => StockTimelinePage(items: items, hasMore: false, nextOffset: null);
}

StockNewsItem _stockItem(
  String id,
  String title, {
  String url = '',
  String summary = '',
}) => StockNewsItem(
  id: id,
  title: title,
  url: url,
  summary: summary,
  source: '同花顺',
  publishTimeMs: 1764900000000,
);

void main() {
  testWidgets('个股新闻页：旧版外链打开后记录已读，展开摘要不记已读', (tester) async {
    final client = _FakeStockNewsClient([
      _stockItem(
        'n1',
        '旧版资讯',
        url: 'https://news.10jqka.com.cn/20261217/c682566591.shtml',
        summary: '一条旧版资讯的摘要',
      ),
      _stockItem('n2', '可展开资讯', summary: '只有摘要的资讯'),
    ]);
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) =>
              const StockNewsPage(thscode: '300033.SZ'),
        ),
        GoRoute(
          path: '/news/web',
          builder: (context, state) => const Scaffold(body: Text('新闻外链页')),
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
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('已读'), findsNothing);

    await tester.tap(find.text('可展开资讯'));
    await tester.pumpAndSettle();
    expect(find.text('收起'), findsOneWidget);
    expect(find.text('已读'), findsNothing);

    await tester.tap(find.text('旧版资讯'));
    await tester.pumpAndSettle();
    expect(find.text('新闻外链页'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('已读'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(StockNewsPage)),
      listen: false,
    );
    final marks = container.read(newsMarksProvider).valueOrNull!;
    expect(marks.isRead('stock_news:n1'), isTrue);
    expect(marks.isRead('stock_news:n2'), isFalse);
  });

  testWidgets('个股新闻卡片：点开外链后显示已读标签', (tester) async {
    final client = _FakeStockNewsClient([
      _stockItem(
        'n1',
        '卡片资讯',
        url: 'https://news.10jqka.com.cn/20261217/c682566591.shtml',
      ),
    ]);
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: const StockNewsSection(thscode: '300033.SZ'),
            ),
          ),
        ),
        GoRoute(
          path: '/news/web',
          builder: (context, state) => const Scaffold(body: Text('新闻外链页')),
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
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('已读'), findsNothing);

    await tester.tap(find.text('卡片资讯'));
    await tester.pumpAndSettle();
    expect(find.text('新闻外链页'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('已读'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(StockNewsSection)),
      listen: false,
    );
    final marks = container.read(newsMarksProvider).valueOrNull!;
    expect(marks.isRead('stock_news:n1'), isTrue);
    expect(marks.isRead('n1'), isFalse);
  });
}
