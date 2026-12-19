import 'package:dio/dio.dart';
import 'package:fenmark/core/di/providers.dart';
import 'package:fenmark/core/error/app_error.dart';
import 'package:fenmark/core/models/news_article.dart';
import 'package:fenmark/core/network/hithink_client.dart';
import 'package:fenmark/features/news/application/news_providers.dart';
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
  int calls = 0;

  @override
  Future<NewsFeedPage> fetchHotTopics({
    String? cursor,
    int limit = 10,
    bool importantOnly = false,
  }) async {
    calls++;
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

    expect(
      (await container.read(flashFeedProvider.future)).items.single.id,
      'a',
    );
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

  test('翻页失败保留现有列表并暴露错误，重试后恢复', () async {
    final client = _FlakyHotClient();
    final container = ProviderContainer(
      overrides: [hithinkClientProvider.overrideWithValue(client)],
    );
    addTearDown(container.dispose);

    final notifier = container.read(newsFeedProvider.notifier);
    await container.read(newsFeedProvider.future);

    await notifier.loadMore();
    var state = container.read(newsFeedProvider).valueOrNull!;
    expect(state.articles.map((a) => a.id), ['a']);
    expect(state.loadingMore, isFalse);
    expect(state.loadMoreError, isA<StateError>());

    await notifier.retryLoadMore();
    state = container.read(newsFeedProvider).valueOrNull!;
    expect(state.articles.map((a) => a.id), ['b', 'a']);
    expect(state.loadMoreError, isNull);
    expect(state.hasMore, isFalse);
  });

  test('快讯翻页失败保留列表并可重试', () async {
    final client = _FlakyFlashClient();
    final container = ProviderContainer(
      overrides: [hithinkClientProvider.overrideWithValue(client)],
    );
    addTearDown(container.dispose);

    final notifier = container.read(flashFeedProvider.notifier);
    await container.read(flashFeedProvider.future);

    await notifier.loadMore();
    var state = container.read(flashFeedProvider).valueOrNull!;
    expect(state.items, hasLength(20));
    expect(state.loadingMore, isFalse);
    expect(state.loadMoreError, isA<StateError>());

    await notifier.retryLoadMore();
    state = container.read(flashFeedProvider).valueOrNull!;
    expect(state.items, hasLength(21));
    expect(state.items.last.id, 'f20');
    expect(state.loadMoreError, isNull);
    expect(state.hasMore, isFalse);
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

  test('更换 API Key 后热门话题重置并清除 429 日限额错误', () async {
    final oldClient = _DailyLimitedClient();
    final newClient = _FakeNewsClient();
    final container = ProviderContainer(
      overrides: [
        apiTokenControllerProvider.overrideWith(_SwitchingToken.new),
        hithinkClientProvider.overrideWith((ref) {
          final token = ref.watch(apiTokenControllerProvider).valueOrNull;
          return token == 'old-key' ? oldClient : newClient;
        }),
      ],
    );
    addTearDown(container.dispose);
    await container.read(apiTokenControllerProvider.future);
    final subscription = container.listen(
      newsFeedProvider,
      (_, _) {},
      onError: (_, _) {},
    );
    addTearDown(subscription.close);

    await expectLater(
      container.read(newsFeedProvider.future),
      throwsA(isA<AppException>()),
    );
    final failed = container.read(newsFeedProvider).error! as AppException;
    final error = failed.error;
    expect(error, isA<RateLimitError>());
    expect((error as RateLimitError).dailyLimited, isTrue);
    expect(error.retryable, isFalse);

    await container.read(apiTokenControllerProvider.notifier).save('new-key');
    final state = await container.read(newsFeedProvider.future);

    expect(state.articles.single.id, 'a');
    expect(oldClient.calls, 1);
    expect(newClient.calls, 1);
  });
}

class _SwitchingToken extends ApiTokenController {
  @override
  Future<String?> build() async => 'old-key';

  @override
  Future<void> save(String token) async {
    state = AsyncData(token.trim());
  }

  @override
  Future<void> clear() async {
    state = const AsyncData(null);
  }
}

class _DailyLimitedClient extends HithinkFinanceClient {
  _DailyLimitedClient() : super(dio: Dio());

  int calls = 0;

  @override
  Future<NewsFeedPage> fetchHotTopics({
    String? cursor,
    int limit = 10,
    bool importantOnly = false,
  }) async {
    calls++;
    throw const AppException(RateLimitError(dailyLimited: true));
  }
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

class _FlakyHotClient extends HithinkFinanceClient {
  _FlakyHotClient() : super(dio: Dio());

  int _cursorCalls = 0;

  @override
  Future<NewsFeedPage> fetchHotTopics({
    String? cursor,
    int limit = 10,
    bool importantOnly = false,
  }) async {
    if (cursor == null) {
      return NewsFeedPage(
        articles: [_article('a', '2026-12-05 10:00:00')],
        nextCursor: 'cursor-1',
        hasMore: true,
      );
    }
    _cursorCalls++;
    if (_cursorCalls == 1) throw StateError('page failed');
    return NewsFeedPage(
      articles: [_article('b', '2026-12-06 09:00:00')],
      hasMore: false,
    );
  }
}

class _FlakyFlashClient extends HithinkFinanceClient {
  _FlakyFlashClient() : super(dio: Dio());

  int _seqCalls = 0;

  @override
  Future<List<FlashItem>> fetchFlashList({
    int tagId = 21103,
    String seq = '0',
  }) async {
    if (seq == '0') {
      return [
        for (var i = 0; i < 20; i++)
          FlashItem(
            id: 'f$i',
            seq: '${i + 1}',
            title: '快讯 $i',
            url: 'https://x/$i',
            createdAtMs: 1000 + i,
            source: '同花顺',
            summary: '',
          ),
      ];
    }
    _seqCalls++;
    if (_seqCalls == 1) throw StateError('page failed');
    return [
      FlashItem(
        id: 'f20',
        seq: '21',
        title: '快讯 20',
        url: 'https://x/20',
        createdAtMs: 2020,
        source: '同花顺',
        summary: '',
      ),
    ];
  }
}
