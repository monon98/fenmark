import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 判断当前网络是否为「计费网络」（走移动数据）。
///
/// 抽象成接口是为了单测能替身：`Connectivity` 没有可注入的实现，
/// 在纯 Dart 测试里直接 new 会触发平台通道。
abstract class NetworkProbe {
  /// 有移动数据、且没有 Wi-Fi/以太网时返回 `true`。
  ///
  /// 完全无网时返回 `false`：让真实请求去报「网络不可用」，
  /// 避免把「没网」误报成「非 Wi-Fi」，也避免把用户永久挡在刷新之外。
  Future<bool> isMetered();
}

/// 基于 connectivity_plus 的实现。
class ConnectivityNetworkProbe implements NetworkProbe {
  ConnectivityNetworkProbe([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<bool> isMetered() async {
    try {
      final results = await _connectivity.checkConnectivity();
      if (results.isEmpty || results.contains(ConnectivityResult.none)) {
        return false;
      }
      final hasWifi =
          results.contains(ConnectivityResult.wifi) ||
          results.contains(ConnectivityResult.ethernet);
      return !hasWifi && results.contains(ConnectivityResult.mobile);
    } on Object catch (error) {
      // 平台通道异常不应阻断刷新：宁可多请求一次，也不要卡住界面。
      debugPrint('[network] 读取连接类型失败，按「非计费网络」继续：$error');
      return false;
    }
  }
}

/// 全局单例；测试用 `overrideWithValue` 替换。
final networkProbeProvider = Provider<NetworkProbe>(
  (ref) => ConnectivityNetworkProbe(),
);
