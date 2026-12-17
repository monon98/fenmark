import 'package:dio/dio.dart';
import 'package:fenmark/core/di/providers.dart';
import 'package:fenmark/core/models/fund_extra.dart';
import 'package:fenmark/core/network/hithink_client.dart';
import 'package:fenmark/features/fund/presentation/fund_news_page.dart';
import 'package:fenmark/features/news/application/news_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/fake_news_marks.dart';

FundNewsItem _item(String id, String title, {String? url}) => FundNewsItem(
  id: id,
  title: title,
  source: '测试来源',
  createdAtMs: 1764900000000,
  url: url,
);

class _FakeFundNewsClient extends HithinkFinanceClient {
  _FakeFundNewsClient({this.url}) : super(dio: Dio());

  final String? url;

  final List<String?> requestedOffsets = <String?>[];

  @override
  Future<FundNewsPage> fetchFundNewsPage(
    String thscode, {
    int limit = 20,
    String? offset,
  }) async {
    requestedOffsets.add(offset);
    if (offset == null) {
      return FundNewsPage(
        items: [
          for (var i = 0; i < 12; i++) _item('$i', '第一页基金新闻 $i', url: url),
        ],
        nextOffset: 'cursor-1',
        hasMore: true,
      );
    }
    return FundNewsPage(items: [_item('2', '第二页基金新闻')]);
  }
}

void main() {
  testWidgets('基金资讯全量页：首屏加载，滚动到底追加下一页', (tester) async {
    final client = _FakeFundNewsClient();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hithinkClientProvider.overrideWithValue(client),
          newsMarksProvider.overrideWith(FakeNewsMarksController.new),
        ],
        child: const MaterialApp(home: FundNewsListPage(thscode: '510300.SH')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('第一页基金新闻 0'), findsOneWidget);
    expect(find.text('第二页基金新闻'), findsNothing);

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('第二页基金新闻'), findsOneWidget);
    expect(client.requestedOffsets, [null, 'cursor-1']);

    // 释放 controller 的 5 分钟保活 Timer，避免测试结束仍有 pending timer。
    await tester.pump(const Duration(minutes: 6));
  });

  testWidgets('基金资讯：点击打开外链后记录已读并显示标签', (tester) async {
    final client = _FakeFundNewsClient(url: 'https://example.com/fund-news');
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) =>
              const FundNewsListPage(thscode: '510300.SH'),
        ),
        GoRoute(
          path: '/news/web',
          builder: (context, state) => const Scaffold(body: Text('基金外链正文页')),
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

    await tester.tap(find.text('第一页基金新闻 0'));
    await tester.pumpAndSettle();
    expect(find.text('基金外链正文页'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('已读'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(FundNewsListPage)),
      listen: false,
    );
    final marks = container.read(newsMarksProvider).valueOrNull!;
    expect(marks.isRead('fund_news:0'), isTrue);
    expect(marks.isRead('0'), isFalse);
    await tester.pump(const Duration(minutes: 6));
  });
}
