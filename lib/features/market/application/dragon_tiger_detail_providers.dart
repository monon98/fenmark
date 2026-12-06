import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/special_market.dart';

/// 龙虎榜机构详情查询：`date` 用 `yyyy-MM-dd`（空串表示最近交易日）。
typedef DragonTigerQuery = ({String thscode, String date});

final dragonTigerInstitutionProvider = FutureProvider.autoDispose
    .family<DragonTigerInstitution, DragonTigerQuery>((ref, query) {
      return ref
          .watch(hithinkClientProvider)
          .fetchDragonTigerInstitution(
            query.thscode,
            date: query.date.isEmpty ? null : query.date,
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
