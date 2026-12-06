import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/special_market.dart';

/// 期货仓单查询：`startDate`/`endDate` 为 `yyyy-MM-dd`。
typedef ReceiptQuery = ({String thscode, String startDate, String endDate});

final warehouseReceiptsProvider = FutureProvider.autoDispose
    .family<List<WarehouseReceiptPoint>, ReceiptQuery>((ref, query) {
      return ref
          .watch(hithinkClientProvider)
          .fetchWarehouseReceipts(
            query.thscode,
            startDate: query.startDate,
            endDate: query.endDate,
          );
    });
