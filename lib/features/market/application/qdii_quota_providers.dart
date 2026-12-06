import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/fund_quota.dart';

/// QDII 额度（一次取 5 类汇总 + 当前列表分类的可见基金）。
class QdiiQuotaView {
  const QdiiQuotaView({required this.summaries, required this.groups});

  final List<QdiiQuotaSummary> summaries;
  final List<QdiiQuotaGroup> groups;

  bool get isEmpty => groups.isEmpty && summaries.isEmpty;
}

final qdiiQuotaProvider = FutureProvider.autoDispose
    .family<QdiiQuotaView, QdiiQuotaListTab>((ref, tab) async {
      final link = ref.keepAlive();
      final timer = Timer(const Duration(minutes: 5), link.close);
      ref.onDispose(timer.cancel);

      final client = ref.watch(hithinkClientProvider);
      final summaries = await client.fetchQdiiQuotaSummary(
        kQdiiQuotaSummaryTabs,
      );
      final groups = await client.fetchQdiiQuotaList(tab.code);
      return QdiiQuotaView(summaries: summaries, groups: groups);
    });
