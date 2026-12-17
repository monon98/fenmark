import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/application/throttle_prefs.dart';
import '../../l10n/l10n.dart';
import './top_toast.dart';

/// 节流模式下的网页入口守卫。
///
/// 开启「网络节流」时直接不打开 WebView（整页含图片流量不可控），
/// 改为提示用户去哪里关闭；返回 `true` 表示已拦截。
bool blockWebUnderThrottle(BuildContext context) {
  final ref = ProviderScope.containerOf(context, listen: false);
  if (!(ref.read(throttleModeProvider).valueOrNull ?? false)) {
    return false;
  }
  showAppNotice(context, L10n.current.sharedThrottleWebBlocked, success: false);
  return true;
}
