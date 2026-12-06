import 'package:dio/dio.dart';
import 'package:fin_pulse/core/di/providers.dart';
import 'package:fin_pulse/core/models/news_article.dart';
import 'package:fin_pulse/core/network/hithink_client.dart';
import 'package:fin_pulse/features/news/application/news_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeNewsClient extends HithinkFinanceClient {
  _FakeNewsClient({this.morePages = const {}}) : super(dio: Dio());

  final Map<int, NewsFeedPage> morePages;
  final Map<int, int> calls = <int, int>{};

  @override
  Future<NewsFeedPage> fetchHotTopics({
    int tabId = 1,
    String? cursor,
    int limit = 10,
  }) async {
    calls[tabId] = (calls[tabId] ?? 0) + 1;
    if (cursor != null) {
      return morePages[tabId] ??
          const NewsFeedPage(articles: [], hasMore: false);
    }
    return NewsFeedPage(
      articles: [
        NewsArticle(
          id: 'id-$tabId',
          title: '标题 $tabId',
          url: 'https://example.com/$tabId',
          tabId: tabId,
          sourceCreatedAt: '2026-12-0${tabId % 9 + 1} 10:00:00',
        ),
      ],
      nextCursor: 'cursor-$tabId',
      hasMore: true,
    );
  }
}

void main() {
  test('首屏并发合并：按 id 去重、按时间倒序、记录游标', () async {
    final client = _FakeNewsClient();
    final container = ProviderContainer(
      overrides: [hithinkClientProvider.overrideWithValue(client)],
    );
    addTearDown(container.dispose);

    final state = await container.read(newsFeedProvider.future);
    expect(state.articles, hasLength(kNewsHotTabs.length));
    expect(state.articles.first.id, 'id-8');
    expect(state.articles.last.id, 'id-9');
    expect(state.canLoadMore, isTrue);
    expect(client.calls.length, kNewsHotTabs.length);
  });

  test('翻页合并下一页并按 id 去重', () async {
    final client = _FakeNewsClient(
      morePages: const {
        1: NewsFeedPage(
          articles: [
            NewsArticle(
              id: 'id-1',
              title: '重复',
              url: 'u',
              sourceCreatedAt: '2026-12-05 10:00:00',
            ),
            NewsArticle(
              id: 'new-1',
              title: '新文章',
              url: 'u2',
              sourceCreatedAt: '2026-12-06 09:00:00',
            ),
          ],
          hasMore: false,
        ),
      },
    );
    final container = ProviderContainer(
      overrides: [hithinkClientProvider.overrideWithValue(client)],
    );
    addTearDown(container.dispose);

    final notifier = container.read(newsFeedProvider.notifier);
    final first = await container.read(newsFeedProvider.future);
    await notifier.loadMore();
    final next = container.read(newsFeedProvider).valueOrNull!;

    expect(next.articles.length, first.articles.length + 1);
    expect(next.articles.map((a) => a.id), contains('new-1'));
    expect(next.hasMore[1], isFalse);
  });

  test('全部栏目失败时抛出首个错误', () async {
    final client = _FailingClient();
    final container = ProviderContainer(
      overrides: [hithinkClientProvider.overrideWithValue(client)],
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(newsFeedProvider.future),
      throwsA(isA<StateError>()),
    );
  });
}

class _FailingClient extends HithinkFinanceClient {
  _FailingClient() : super(dio: Dio());

  @override
  Future<NewsFeedPage> fetchHotTopics({
    int tabId = 1,
    String? cursor,
    int limit = 10,
  }) async {
    throw StateError('network down');
  }
}
