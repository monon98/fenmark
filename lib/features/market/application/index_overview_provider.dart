import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/market_clock.dart';
import '../../../core/di/providers.dart';
import '../../../core/models/instrument.dart';
import '../../../core/models/quote.dart';

/// 指数目录的板块分类（服务端 `tag` 参数）。
///
/// `ths-index-list` 用 `tag` 区分板块，不用 `type`：`industry` 320 条、
/// `cn_concept` 390 条、`region` 33 条（实测 2026-12，`docs/api-contract.md`）。
enum IndexBoard {
  industry('行业板块', 'industry'),
  concept('概念板块', 'cn_concept'),
  region('地域板块', 'region'),

  /// 同花顺特色指数：昨日成交/资金前十、沪股通成交前十、次新股、增发预案等。
  tszs('特色指数', 'tszs');

  const IndexBoard(this.label, this.tag);

  final String label;

  /// 目录接口的 `tag` 取值；每个板块的代码量都远小于快照 URL 上限。
  final String tag;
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
final indexOverviewProvider = FutureProvider.autoDispose
    .family<List<IndexOverviewRow>, IndexBoard>((ref, board) async {
      final catalog = await ref.watch(indexCatalogProvider(board).future);
      if (catalog.isEmpty) {
        return const <IndexOverviewRow>[];
      }
      final ttl = MarketClock.isTrading()
          ? AppConfig.quoteTtlTrading
          : AppConfig.quoteTtlClosed;
      final Map<String, Quote> quotes;
      try {
        final result = await ref
            .watch(quoteRepositoryProvider)
            .loadQuotes(
              [for (final item in catalog) item.thscode],
              ttl: ttl,
              isIndex: true,
            );
        quotes = {for (final quote in result.quotes) quote.thscode: quote};
      } catch (_) {
        return [for (final item in catalog) IndexOverviewRow(instrument: item)];
      }
      return [
        for (final item in catalog)
          IndexOverviewRow(instrument: item, quote: quotes[item.thscode]),
      ];
    });
