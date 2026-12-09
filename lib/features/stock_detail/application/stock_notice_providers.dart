import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/stock_notice.dart';

/// 公告列表 5 分钟内复用，切换分类 / 进出详情页不重复请求。
void _keepAlive(Ref ref) {
  final link = ref.keepAlive();
  Timer(const Duration(minutes: 5), link.close);
}

/// 公告分页查询：个股 + 分类（`all`/`types[].value`）。
typedef StockNoticeQuery = ({String thscode, String classify});

/// 个股公告的分页状态；`loadMore()` 用上一页的 `nextCtime` 继续。
class StockNoticeFeed {
  const StockNoticeFeed({
    required this.items,
    required this.types,
    required this.total,
    required this.nextCtime,
    this.loadingMore = false,
  });

  final List<StockNotice> items;
  final List<StockNoticeType> types;
  final int total;
  final String nextCtime;
  final bool loadingMore;

  bool get hasMore => nextCtime.isNotEmpty;
}

class StockNoticesController
    extends AutoDisposeFamilyAsyncNotifier<StockNoticeFeed, StockNoticeQuery> {
  @override
  Future<StockNoticeFeed> build(StockNoticeQuery arg) async {
    _keepAlive(ref);
    final page = await ref
        .watch(hithinkClientProvider)
        .fetchStockNotices(arg.thscode, classify: arg.classify);
    return StockNoticeFeed(
      items: page.items,
      types: page.types,
      total: page.total,
      nextCtime: page.nextCtime,
    );
  }

  /// 加载下一页；失败保留现有列表，不把页面打回错误态。
  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(
      StockNoticeFeed(
        items: current.items,
        types: current.types,
        total: current.total,
        nextCtime: current.nextCtime,
        loadingMore: true,
      ),
    );
    try {
      final page = await ref
          .read(hithinkClientProvider)
          .fetchStockNotices(
            arg.thscode,
            ctime: current.nextCtime,
            classify: arg.classify,
          );
      final known = {for (final item in current.items) item.seq};
      final added = [
        for (final item in page.items)
          if (!known.contains(item.seq)) item,
      ];
      state = AsyncData(
        StockNoticeFeed(
          items: [...current.items, ...added],
          types: page.types.isEmpty ? current.types : page.types,
          total: page.total,
          nextCtime: page.nextCtime,
        ),
      );
    } on Object {
      state = AsyncData(
        StockNoticeFeed(
          items: current.items,
          types: current.types,
          total: current.total,
          nextCtime: current.nextCtime,
        ),
      );
    }
  }
}

final stockNoticesProvider = AsyncNotifierProvider.autoDispose
    .family<StockNoticesController, StockNoticeFeed, StockNoticeQuery>(
      StockNoticesController.new,
    );
