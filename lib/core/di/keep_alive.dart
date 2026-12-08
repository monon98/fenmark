import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';

/// 详情页临时保活：autoDispose provider 在最后一个监听者移除后继续存活
/// [AppConfig.detailKeepAlive]，期间回到页面直接复用已有数据，不再闪一次加载。
///
/// 超过窗口后自动释放，避免浏览大量个股时内存里堆积行情。
void keepAliveFor(Ref ref, {Duration ttl = AppConfig.detailKeepAlive}) {
  final link = ref.keepAlive();
  final timer = Timer(ttl, link.close);
  ref.onDispose(timer.cancel);
}
