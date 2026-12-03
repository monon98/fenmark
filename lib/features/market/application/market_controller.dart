import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/market_clock.dart';
import '../../../core/data/quote_repository.dart';
import '../../../core/di/providers.dart';
import '../../../core/error/app_error.dart';
import '../../../core/models/quote.dart';

/// 大盘指数卡片数据。
class MarketIndex {
  const MarketIndex({
    required this.thscode,
    required this.name,
    required this.quote,
  });

  final String thscode;
  final String name;
  final Quote quote;
}

/// 市场页视图状态。
class MarketView {
  const MarketView({
    required this.indices,
    this.asOf,
    this.stale = false,
    this.error,
  });

  final List<MarketIndex> indices;
  final DateTime? asOf;
  final bool stale;
  final AppError? error;
}

/// 首页固定展示的指数（`docs/product-architecture-spec.md` MVP 范围）。
const List<({String code, String name})> kMarketIndices = [
  (code: '000001.SH', name: '上证指数'),
  (code: '399001.SZ', name: '深证成指'),
  (code: '399006.SZ', name: '创业板指'),
  (code: '000300.SH', name: '沪深300'),
  (code: '000688.SH', name: '科创50'),
];

/// 市场页控制器（`AsyncNotifier`：加载 / 刷新 / 错误统一走 `AsyncValue`）。
class MarketViewController extends AsyncNotifier<MarketView> {
  @override
  Future<MarketView> build() => _load();

  Future<void> refresh() async {
    state = const AsyncValue<MarketView>.loading();
    state = await AsyncValue.guard(_load);
  }

  Future<MarketView> _load({bool forceRefresh = false}) async {
    final result = await ref
        .read(quoteRepositoryProvider)
        .loadQuotes(
          kMarketIndices.map((e) => e.code).toList(growable: false),
          ttl: _ttl(),
          isIndex: true,
          forceRefresh: forceRefresh,
        );
    final quotes = <String, Quote>{
      for (final quote in result.quotes) quote.thscode: quote,
    };
    final indices = kMarketIndices
        .map(
          (meta) => MarketIndex(
            thscode: meta.code,
            name: meta.name,
            quote:
                quotes[meta.code] ??
                Quote(thscode: meta.code, stale: result.stale),
          ),
        )
        .toList(growable: false);
    return MarketView(
      indices: indices,
      asOf: result.asOf,
      stale: result.stale,
      error: result.error,
    );
  }

  Duration _ttl() => MarketClock.isTrading()
      ? AppConfig.quoteTtlTrading
      : AppConfig.quoteTtlClosed;
}

final marketViewControllerProvider =
    AsyncNotifierProvider<MarketViewController, MarketView>(
      MarketViewController.new,
    );
