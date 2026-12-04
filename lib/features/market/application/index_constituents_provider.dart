import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/instrument.dart';

/// 指数成分股（一次全量返回；指数详情页「成分股」入口用）。
final indexConstituentsProvider = FutureProvider.autoDispose
    .family<List<Instrument>, String>((ref, thscode) {
      return ref.watch(hithinkClientProvider).fetchIndexConstituents(thscode);
    });
