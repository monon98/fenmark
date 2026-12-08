import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/data/constituents_repository.dart';
import '../../../core/di/keep_alive.dart';
import '../../../core/di/providers.dart';
import '../../../core/models/instrument.dart';
import '../../../core/models/quote.dart';
import '../../../core/config/market_clock.dart';

/// 指数成分股（一次全量返回；指数详情页「成分股」入口用）。
///
/// 先读 SQLite 缓存：7 天内直接命中；过期先返回旧数据，同时在后台
/// 静默刷新缓存（下次进入生效）；无缓存时才阻塞请求接口。
final indexConstituentsProvider = FutureProvider.autoDispose
    .family<List<Instrument>, String>((ref, thscode) async {
      keepAliveFor(ref);
      final repository = ref.watch(constituentsRepositoryProvider);
      final cached = await repository.read(thscode);
      if (cached != null) {
        if (!cached.isFresh(ConstituentsRepository.ttl)) {
          unawaited(repository.refreshInBackground(thscode));
        }
        return cached.items;
      }
      final items = await repository.fetchRemote(thscode);
      if (items.isNotEmpty) {
        await repository.write(thscode, items);
      }
      return items;
    });

/// 成分股行情快照：复用 `quotes` 缓存表（[QuoteRepository.loadQuotes]）。
///
/// - 盘中：30 秒 TTL，与自选/详情一致；
/// - 收盘后到次日 9:15：数据已定，直接复用当天收盘快照，不再重复请求；
/// - 盘前（9:15 前）/ 非交易时段：5 分钟 TTL。
///
/// 成分股通常 300 只以内，一次快照即可（受 URL 约 8KB 限制，见
/// [AppConfig.snapshotBatchLimit]）。
final indexConstituentQuotesProvider = FutureProvider.autoDispose
    .family<Map<String, Quote>, String>((ref, indexCode) async {
      final items = await ref.watch(
        indexConstituentsProvider(indexCode).future,
      );
      final codes = items.map((item) => item.thscode).toList(growable: false);
      if (codes.isEmpty) {
        return const <String, Quote>{};
      }
      final result = await ref
          .watch(quoteRepositoryProvider)
          .loadQuotes(codes, ttl: _constituentQuoteTtl());
      return <String, Quote>{
        for (final quote in result.quotes) quote.thscode: quote,
      };
    });

/// 成分股快照时效：交易时段 30 秒；收盘后到次日 9:15 视为已定稿。
Duration _constituentQuoteTtl() {
  if (MarketClock.isTrading()) {
    return AppConfig.quoteTtlTrading;
  }
  final now = DateTime.now();
  final closeTime = DateTime(now.year, now.month, now.day, 15, 5);
  if (now.isAfter(closeTime)) {
    final nextOpen = DateTime(
      now.year,
      now.month,
      now.day,
      9,
      15,
    ).add(const Duration(days: 1));
    final untilNextOpen = nextOpen.difference(now);
    // 至少保留 5 分钟，避免时钟误差导致刚写入就过期。
    return untilNextOpen > AppConfig.quoteTtlClosed
        ? untilNextOpen
        : AppConfig.quoteTtlClosed;
  }
  return AppConfig.quoteTtlClosed;
}
