import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/market_clock.dart';
import '../../../core/di/providers.dart';
import '../../../core/error/app_error.dart';
import '../../../core/models/instrument.dart';
import '../../../core/models/quote.dart';

/// 个股详情页数据（名称解析 + 行情快照）。
class StockDetail {
  const StockDetail({
    required this.thscode,
    this.instrument,
    this.quote,
    this.asOf,
    this.stale = false,
    this.error,
  });

  final String thscode;
  final Instrument? instrument;
  final Quote? quote;
  final DateTime? asOf;
  final bool stale;
  final AppError? error;

  /// 展示名：中文名 → 代码。
  String get displayName => instrument?.name ?? thscode;
}

/// 个股详情：一次拉取「名称 + 快照」，缓存优先（`docs/api-contract.md` §3.1）。
final stockDetailProvider = FutureProvider.autoDispose
    .family<StockDetail, String>((ref, thscode) async {
      final quotes = ref.watch(quoteRepositoryProvider);
      final instruments = ref.watch(instrumentRepositoryProvider);

      final ttl = MarketClock.isTrading()
          ? AppConfig.quoteTtlTrading
          : AppConfig.quoteTtlClosed;

      final result = await quotes.loadQuotes([thscode], ttl: ttl);
      final names = await instruments.resolve([thscode]);

      return StockDetail(
        thscode: thscode,
        instrument: names[thscode],
        quote: result.quotes.isEmpty ? null : result.quotes.first,
        asOf: result.asOf,
        stale: result.stale,
        error: result.error,
      );
    });
