import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/calendar/trading_calendar_provider.dart';
import 'core/di/providers.dart';
import 'features/settings/application/instrument_index_controller.dart';
import 'l10n/app_language.dart';
import 'l10n/l10n.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  L10n.use(
    AppLanguage.system.resolve(
      WidgetsBinding.instance.platformDispatcher.locale,
    ),
  );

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

  // 交易日历：启动时后台拉取/读缓存，成功后注入 MarketClock（行情 TTL 与
  // 「是否收盘」判定使用）；失败只记日志，回退到「工作日」近似。
  unawaited(
    container
        .read(tradingCalendarProvider.future)
        .then((calendar) {
          debugPrint('[calendar] 已加载交易日历：${calendar.days.length} 个交易日');
        })
        .catchError((Object error) {
          debugPrint('[calendar] 加载交易日历失败：$error');
        }),
  );

  // 闲时（启动 20 秒后）尝试构建本地全量标的索引：仅当用户开启且已过期时
  // 才会真正拉取；构建中搜索继续走接口，失败只记日志，不影响使用。
  unawaited(
    Future<void>.delayed(const Duration(seconds: 20))
        .then((_) async {
          await container
              .read(instrumentIndexProvider.notifier)
              .maybeAutoBuild();
        })
        .catchError((Object error) {
          debugPrint('[index] 本地全量标的索引构建失败：$error');
        }),
  );

  runApp(
    UncontrolledProviderScope(container: container, child: const FenmarkApp()),
  );
}
