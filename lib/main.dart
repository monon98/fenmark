import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/di/providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final container = ProviderContainer();
  // 启动时清理一次过期缓存：失败只记日志，绝不阻塞首帧。
  unawaited(
    container
        .read(quoteRepositoryProvider)
        .pruneExpired()
        .then((result) {
          if (result.deletedQuotes > 0 || result.deletedBars > 0) {
            debugPrint(
              '[cache] 已清理过期缓存：行情 ${result.deletedQuotes} 条、'
              'K 线 ${result.deletedBars} 根',
            );
          }
        })
        .catchError((Object error) {
          debugPrint('[cache] 清理过期缓存失败：$error');
        }),
  );

  runApp(
    UncontrolledProviderScope(container: container, child: const FinPulseApp()),
  );
}
