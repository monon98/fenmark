import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/market_clock.dart';
import '../../../core/di/providers.dart';
import '../../../core/models/instrument.dart';
import '../../../core/models/quote.dart';
import '../../../l10n/l10n.dart';

/// 指数目录的板块分类（服务端 `tag` 参数）。
///
/// `ths-index-list` 用 `tag` 区分板块，不用 `type`：`industry` 320 条、
/// `cn_concept` 390 条、`region` 33 条（实测 2026-12，`docs/api-contract.md`）。
enum IndexBoard {
  industry('industry'),
  concept('cn_concept'),
  region('region'),

  /// 同花顺特色指数：昨日成交/资金前十、沪股通成交前十、次新股、增发预案等。
  tszs('tszs');

  const IndexBoard(this.tag);

  /// 目录接口的 `tag` 取值；每个板块的代码量都远小于快照 URL 上限。
  final String tag;

  /// 展示标签（随语言切换）。
  String get label => switch (this) {
    IndexBoard.industry => L10n.current.marketBoardIndustry,
    IndexBoard.concept => L10n.current.marketBoardConcept,
    IndexBoard.region => L10n.current.marketBoardRegion,
    IndexBoard.tszs => L10n.current.marketBoardTszs,
  };
}

/// 指数总览的一行：目录里的指数 + 对应快照（快照失败时为 null）。
class IndexOverviewRow {
  const IndexOverviewRow({required this.instrument, this.quote});

  final Instrument instrument;
  final Quote? quote;

  String get thscode => instrument.thscode;
  String get name => instrument.name;
  double? get lastPrice => quote?.lastPrice;
  double? get changeRatioPct => quote?.priceChangeRatioPct;
  double? get turnover => quote?.turnover;
}

/// 某个板块的指数目录（接口不分页，一次返回该板块全部）。
final indexCatalogProvider = FutureProvider.autoDispose
    .family<List<Instrument>, IndexBoard>(
      (ref, board) =>
          ref.watch(hithinkClientProvider).fetchIndexCatalog(tag: board.tag),
    );

/// 指数总览：目录 + 一次批量快照。
///
/// 板块代码量最大 390，拼进 URL 约 4.7KB，小于快照接口约 8KB 的上限，
/// 所以每个板块一次请求即可；快照失败不抛给页面——没有行情的指数仍展示
/// 名称/代码，涨跌幅显示 `--`，避免一只缺数据就整页报错。
class IndexOverviewController
    extends AutoDisposeFamilyAsyncNotifier<List<IndexOverviewRow>, IndexBoard> {
  @override
  Future<List<IndexOverviewRow>> build(IndexBoard board) async {
    final catalog = await ref.watch(indexCatalogProvider(board).future);
    return _loadRows(catalog, forceRefresh: false, throwOnQuoteError: false);
  }

  /// 下拉刷新：目录与快照都强制重新拉取（否则交易时段内快照会命中 30 秒
  /// TTL 缓存，下拉后看到的仍是旧数据）。
  Future<void> refresh() async {
    final catalog = await ref
        .read(hithinkClientProvider)
        .fetchIndexCatalog(tag: arg.tag);
    final rows = await _loadRows(
      catalog,
      forceRefresh: true,
      throwOnQuoteError: false,
    );
    state = AsyncValue.data(rows);
  }

  /// 自动刷新：沿用当前目录，只强制刷新快照；失败保留旧行情等下一轮。
  ///
  /// 首屏失败（无数据）时自动重试一次完整加载，避免页面一直停在错误态。
  Future<void> refreshQuotes() async {
    final rows = state.valueOrNull;
    try {
      if (rows == null) {
        await refresh();
        return;
      }
      if (rows.isEmpty) {
        return;
      }
      final next = await _loadRows(
        [for (final row in rows) row.instrument],
        forceRefresh: true,
        throwOnQuoteError: true,
      );
      state = AsyncValue.data(next);
    } catch (_) {
      // 自动刷新失败保留旧数据，下次 tick 再试。
    }
  }

  Future<List<IndexOverviewRow>> _loadRows(
    List<Instrument> catalog, {
    required bool forceRefresh,
    required bool throwOnQuoteError,
  }) async {
    if (catalog.isEmpty) {
      return const <IndexOverviewRow>[];
    }
    final ttl = MarketClock.isTrading()
        ? AppConfig.quoteTtlTrading
        : AppConfig.quoteTtlClosed;
    final Map<String, Quote> quotes;
    try {
      final result = await ref
          .read(quoteRepositoryProvider)
          .loadQuotes(
            [for (final item in catalog) item.thscode],
            ttl: ttl,
            isIndex: true,
            forceRefresh: forceRefresh,
          );
      quotes = {for (final quote in result.quotes) quote.thscode: quote};
    } catch (_) {
      if (throwOnQuoteError) {
        rethrow;
      }
      return [for (final item in catalog) IndexOverviewRow(instrument: item)];
    }
    return [
      for (final item in catalog)
        IndexOverviewRow(instrument: item, quote: quotes[item.thscode]),
    ];
  }
}

final indexOverviewProvider = AsyncNotifierProvider.autoDispose
    .family<IndexOverviewController, List<IndexOverviewRow>, IndexBoard>(
      IndexOverviewController.new,
    );
