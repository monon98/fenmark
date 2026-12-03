import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/quote_repository.dart';
import '../../../core/di/providers.dart';

/// 本地缓存概览：设置页展示行数，清理后 `ref.invalidate` 即可刷新。
final cacheStatsProvider = FutureProvider.autoDispose<CacheStats>((ref) {
  return ref.watch(quoteRepositoryProvider).cacheStats();
});
