import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/market_clock.dart';
import '../../../core/di/keep_alive.dart';
import '../../../core/di/providers.dart';
import '../../../core/models/special_market.dart';

/// 龙虎榜机构详情查询：`date` 用 `yyyy-MM-dd`（空串表示最近交易日）。
typedef DragonTigerQuery = ({String thscode, String date});

final dragonTigerInstitutionProvider = FutureProvider.autoDispose
    .family<DragonTigerInstitution, DragonTigerQuery>((ref, query) async {
      keepAliveFor(ref);
      final client = ref.watch(hithinkClientProvider);
      final requested = query.date.isEmpty
          ? MarketClock.dragonTigerDate()
          : DateTime.tryParse(query.date) ?? MarketClock.dragonTigerDate();
      final detail = await client.fetchDragonTigerInstitution(
        query.thscode,
        date: _dateText(requested),
      );
      if (detail.ranges.isNotEmpty) {
        return detail;
      }
      // 盘后榜单尚未发布时回退上一交易日，页面由 tradeDate 判断并给出声明。
      return client.fetchDragonTigerInstitution(
        query.thscode,
        date: _dateText(MarketClock.previousTradingDay(requested)),
      );
    });

final departmentClassicProvider = FutureProvider.autoDispose
    .family<DepartmentClassicRecord, String>((ref, departmentId) {
      return ref
          .watch(hithinkClientProvider)
          .fetchDragonTigerDepartmentClassic(departmentId);
    });

/// 营业部历史（分页，size 1–30）。
typedef DepartmentHistoryQuery = ({String departmentId, int page});

final departmentHistoryProvider = FutureProvider.autoDispose
    .family<DepartmentHistoryPage, DepartmentHistoryQuery>((ref, query) {
      return ref
          .watch(hithinkClientProvider)
          .fetchDragonTigerDepartmentHistory(
            query.departmentId,
            page: query.page,
            size: 20,
          );
    });

/// `DateTime` → `yyyy-MM-dd`（接口 `date` 参数格式）。
String _dateText(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
