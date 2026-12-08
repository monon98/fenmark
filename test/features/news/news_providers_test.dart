import 'package:dio/dio.dart';
import 'package:fin_pulse/core/di/providers.dart';
import 'package:fin_pulse/core/models/fund_extra.dart';
import 'package:fin_pulse/core/models/news_article.dart';
import 'package:fin_pulse/core/network/hithink_client.dart';
import 'package:fin_pulse/features/news/application/news_providers.dart';
import 'package:fin_pulse/features/watchlist/application/watchlist_providers.dart';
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

  @override
  Future<NewsFeedPage> fetchHotTopics({String? cursor, int limit = 10}) async {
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

FundNewsItem _fundNews(String id, String time) => FundNewsItem(
  id: id,
  title: '基金资讯 $id',
  url: 'https://example.com/fund/$id',
  createdAtMs: DateTime.parse(time).millisecondsSinceEpoch,
);

class _FakeFundNewsClient extends HithinkFinanceClient {
  _FakeFundNewsClient({required this.byCode}) : super(dio: Dio());

  final Map<String, List<FundNewsItem>> byCode;
  final List<String> requestedCodes = <String>[];

  @override
  Future<List<FundNewsItem>> fetchFundNews(
    String thscode, {
    int limit = 20,
  }) async {
    requestedCodes.add(thscode);
    return byCode[thscode] ?? const <FundNewsItem>[];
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

  group('基金频道', () {
    test('汇总自选基金资讯：按时间倒序、按 id 去重、最多 10 只基金', () async {
      final client = _FakeFundNewsClient(
        byCode: {
          '510300.SH': [
            _fundNews('a', '2026-12-05 10:00:00'),
            _fundNews('b', '2026-12-06 10:00:00'),
          ],
          '000001.OF': [
            _fundNews('b', '2026-12-06 10:00:00'),
            _fundNews('c', '2026-12-07 09:00:00'),
          ],
        },
      );
      final container = ProviderContainer(
        overrides: [
          hithinkClientProvider.overrideWithValue(client),
          watchlistFundCodesProvider.overrideWith(
            (ref) async => ['510300.SH', '000001.OF'],
          ),
        ],
      );
      addTearDown(container.dispose);

      final items = await container.read(fundNewsChannelProvider.future);
      expect(items.map((item) => item.id), ['c', 'b', 'a']);
      expect(client.requestedCodes, ['510300.SH', '000001.OF']);
    });

    test('自选没有基金时返回空列表且不请求', () async {
      final client = _FakeFundNewsClient(byCode: const {});
      final container = ProviderContainer(
        overrides: [
          hithinkClientProvider.overrideWithValue(client),
          watchlistFundCodesProvider.overrideWith((ref) async => const []),
        ],
      );
      addTearDown(container.dispose);

      final items = await container.read(fundNewsChannelProvider.future);
      expect(items, isEmpty);
      expect(client.requestedCodes, isEmpty);
    });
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

class _FailingClient extends HithinkFinanceClient {
  _FailingClient() : super(dio: Dio());

  @override
  Future<NewsFeedPage> fetchHotTopics({String? cursor, int limit = 10}) async {
    throw StateError('network down');
  }
}
