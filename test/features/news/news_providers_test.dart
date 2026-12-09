import 'package:dio/dio.dart';
import 'package:fin_pulse/core/di/providers.dart';
import 'package:fin_pulse/core/models/news_article.dart';
import 'package:fin_pulse/core/network/hithink_client.dart';
import 'package:fin_pulse/features/news/application/news_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

NewsArticle _article(String id, String time) => NewsArticle(
  id: id,
  title: '标题 $id',
  url: 'https://example.com/$id',
  sourceCreatedAt: time,
);

class _FakeNewsClient extends HithinkFinanceClient {
  _FakeNewsClient({this.nextPage}) : super(dio: Dio());

  final NewsFeedPage? nextPage;
  final List<bool> importantFlags = <bool>[];

  @override
  Future<NewsFeedPage> fetchHotTopics({
    String? cursor,
    int limit = 10,
    bool importantOnly = false,
  }) async {
    importantFlags.add(importantOnly);
    if (cursor != null) {
      return nextPage ?? const NewsFeedPage(articles: [], hasMore: false);
    }
    return NewsFeedPage(
      articles: [_article('a', '2026-12-05 10:00:00')],
      nextCursor: 'cursor-1',
      hasMore: true,
    );
  }
}

void main() {
  test('首屏：单流加载并按时间倒序，记录下一页游标', () async {
    final client = _FakeNewsClient();
    final container = ProviderContainer(
      overrides: [hithinkClientProvider.overrideWithValue(client)],
    );
    addTearDown(container.dispose);

    final state = await container.read(newsFeedProvider.future);
    expect(state.articles, hasLength(1));
    expect(state.articles.single.id, 'a');
    expect(state.nextCursor, 'cursor-1');
    expect(state.canLoadMore, isTrue);
  });

  test('翻页：追加下一页、按 id 去重并更新游标', () async {
    final client = _FakeNewsClient(
      nextPage: NewsFeedPage(
        articles: [
          _article('a', '2026-12-05 10:00:00'),
          _article('b', '2026-12-06 09:00:00'),
        ],
        hasMore: false,
      ),
    );
    final container = ProviderContainer(
      overrides: [hithinkClientProvider.overrideWithValue(client)],
    );
    addTearDown(container.dispose);

    final notifier = container.read(newsFeedProvider.notifier);
    await container.read(newsFeedProvider.future);
    await notifier.loadMore();
    final next = container.read(newsFeedProvider).valueOrNull!;

    expect(next.articles.map((a) => a.id), ['b', 'a']);
    expect(next.hasMore, isFalse);
    expect(next.nextCursor, isNull);
  });

  test('快讯：使用上游默认栏目加载', () async {
    final client = _FlashClient();
    final container = ProviderContainer(
      overrides: [hithinkClientProvider.overrideWithValue(client)],
    );
    addTearDown(container.dispose);

    expect((await container.read(flashFeedProvider.future)).single.id, 'a');
    expect(client.tagIds, [21103]);
  });

  test('热门话题：切换仅重要后按 importantOnly 重新请求', () async {
    final client = _FakeNewsClient();
    final container = ProviderContainer(
      overrides: [hithinkClientProvider.overrideWithValue(client)],
    );
    addTearDown(container.dispose);

    await container.read(newsFeedProvider.future);
    container.read(hotImportantOnlyProvider.notifier).state = true;
    await container.read(newsFeedProvider.future);

    expect(client.importantFlags, [false, true]);
  });

  test('快讯：切换栏目胶囊后按 tagId 重新请求', () async {
    final client = _FlashClient();
    final container = ProviderContainer(
      overrides: [hithinkClientProvider.overrideWithValue(client)],
    );
    addTearDown(container.dispose);

    await container.read(flashFeedProvider.future);
    container.read(flashTagProvider.notifier).state = 21105;
    await container.read(flashFeedProvider.future);

    expect(client.tagIds, [21103, 21105]);
  });

  test('首屏失败时抛出错误', () async {
    final container = ProviderContainer(
      overrides: [hithinkClientProvider.overrideWithValue(_FailingClient())],
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(newsFeedProvider.future),
      throwsA(isA<StateError>()),
    );
  });
}

class _FlashClient extends HithinkFinanceClient {
  _FlashClient() : super(dio: Dio());

  final List<int> tagIds = <int>[];

  @override
  Future<List<FlashItem>> fetchFlashList({
    int tagId = 21103,
    String seq = '0',
  }) async {
    tagIds.add(tagId);
    return [
      FlashItem(
        id: 'a',
        seq: '1',
        title: '快讯',
        url: 'https://x/1',
        createdAtMs: 1,
        source: '同花顺',
        summary: '',
      ),
    ];
  }
}

class _FailingClient extends HithinkFinanceClient {
  _FailingClient() : super(dio: Dio());

  @override
  Future<NewsFeedPage> fetchHotTopics({
    String? cursor,
    int limit = 10,
    bool importantOnly = false,
  }) async {
    throw StateError('network down');
  }
}
