import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/instrument.dart';
import '../../../core/models/quote.dart';

/// 指数成分股（一次全量返回；指数详情页「成分股」入口用）。
final indexConstituentsProvider = FutureProvider.autoDispose
    .family<List<Instrument>, String>((ref, thscode) {
      return ref.watch(hithinkClientProvider).fetchIndexConstituents(thscode);
    });

/// 成分股实时快照：成分股接口只有代码/名称，行情另拉一次快照。
///
/// A 股快照实测 600 个代码仍走一次请求（受 URL 约 8KB 限制，见
/// [AppConfig.snapshotBatchLimit]），成分股通常 300 只以内，一次即可。
final indexConstituentQuotesProvider = FutureProvider.autoDispose
    .family<Map<String, Quote>, String>((ref, indexCode) async {
      final items = await ref.watch(
        indexConstituentsProvider(indexCode).future,
      );
      final codes = items.map((item) => item.thscode).toList(growable: false);
      if (codes.isEmpty) {
        return const <String, Quote>{};
      }
      final quotes = await ref.watch(hithinkClientProvider).fetchQuotes(codes);
      return <String, Quote>{for (final q in quotes) q.thscode: q};
    });
