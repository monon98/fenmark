import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/application/throttle_prefs.dart';

/// 节流模式下的网页入口守卫。
///
/// 开启「网络节流」时直接不打开 WebView（整页含图片流量不可控），
/// 改为提示用户去哪里关闭；返回 `true` 表示已拦截。
bool blockWebUnderThrottle(BuildContext context) {
  final ref = ProviderScope.containerOf(context, listen: false);
  if (!(ref.read(throttleModeProvider).valueOrNull ?? false)) {
    return false;
  }
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(content: Text('网络节流已开启，未加载网页；可在「设置 → 网络节流」关闭')),
    );
  return true;
}
