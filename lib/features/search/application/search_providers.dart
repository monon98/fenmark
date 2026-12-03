import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/instrument.dart';

/// 搜索关键词（空串表示未搜索）。
final searchQueryProvider = StateProvider<String>((ref) => '');

/// 搜索结果：空关键词直接返回空列表，不发起请求。
///
/// 去抖由页面层负责（`docs/routing-and-state-management.md` §4「输入 300ms 去抖」）。
final searchResultsProvider = FutureProvider.autoDispose
    .family<List<Instrument>, String>((ref, keyword) async {
      final query = keyword.trim();
      if (query.isEmpty) {
        return const <Instrument>[];
      }
      return ref.watch(instrumentRepositoryProvider).search(query, limit: 20);
    });
