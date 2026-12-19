import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 根 Navigator 的 key：GoRouter 与启动更新弹窗共用，避免更新入口依赖整棵路由图。
final rootNavigatorKeyProvider = Provider<GlobalKey<NavigatorState>>(
  (ref) => GlobalKey<NavigatorState>(debugLabel: 'rootNavigator'),
);
