import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/config/app_config.dart';
import '../../core/config/market_clock.dart';

/// 页面级自动刷新：仅在「页面可见 + App 在前台 +（默认）交易时段」时按固定节奏触发。
///
/// - 可见性通过 [TickerMode] 判断：底部 Tab 切换、被不透明路由覆盖都会关闭 Ticker；
/// - 后台 / 息屏（非 resumed）停表，回到前台恢复；
/// - 首次进入只启动计时器不补刷；从隐藏或后台恢复时补刷一次；
/// - 上一轮仍在刷新时跳过本轮，避免请求叠加。
///
/// 配置统一来自 [AppConfig.quoteAutoRefreshInterval]，页面只在 [onAutoRefresh] 里
/// 写自己的刷新动作。
mixin AutoRefreshMixin<T extends StatefulWidget> on State<T> {
  Timer? _autoRefreshTimer;
  _AutoRefreshLifecycleObserver? _autoRefreshObserver;
  bool? _autoRefreshVisible;
  bool _autoRefreshAppResumed = true;
  bool _autoRefreshRunning = false;

  /// 自动刷新间隔，默认使用行情统一配置（10 秒）。
  Duration get autoRefreshInterval => AppConfig.quoteAutoRefreshInterval;

  /// 时间源；测试可覆写成固定时间。
  DateTime get autoRefreshNow => DateTime.now();

  /// 到点是否触发，默认仅交易时段；快讯等全天更新的页面可覆写为恒 true。
  bool get autoRefreshEnabled => MarketClock.isTrading(autoRefreshNow);

  /// 首次进入页面（第一次变为可见）时是否立即补刷一次。
  /// 默认 false：首屏数据由 Provider 正常加载，等第一个间隔再自动刷新。
  bool get autoRefreshOnFirstVisible => false;

  /// 计时器到点（以及从隐藏/后台恢复补刷）的动作。
  ///
  /// 调用方自行处理错误提示；本 mixin 只负责时机与防重入。
  Future<void> onAutoRefresh();

  @override
  void initState() {
    super.initState();
    _autoRefreshObserver = _AutoRefreshLifecycleObserver(_onLifecycleChanged);
    WidgetsBinding.instance.addObserver(_autoRefreshObserver!);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible == _autoRefreshVisible) {
      return;
    }
    final wasVisible = _autoRefreshVisible;
    _autoRefreshVisible = visible;
    _syncAutoRefreshTimer();
    final shouldCatchUp =
        wasVisible == false ||
        (autoRefreshOnFirstVisible && wasVisible == null);
    if (visible && shouldCatchUp) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _runAutoRefresh());
    }
  }

  @override
  void dispose() {
    final observer = _autoRefreshObserver;
    if (observer != null) {
      WidgetsBinding.instance.removeObserver(observer);
    }
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = null;
    super.dispose();
  }

  void _onLifecycleChanged(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (resumed == _autoRefreshAppResumed) {
      return;
    }
    _autoRefreshAppResumed = resumed;
    _syncAutoRefreshTimer();
    if (resumed && _autoRefreshVisible == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _runAutoRefresh());
    }
  }

  void _syncAutoRefreshTimer() {
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = null;
    if (_autoRefreshVisible != true || !_autoRefreshAppResumed) {
      return;
    }
    _autoRefreshTimer = Timer.periodic(
      autoRefreshInterval,
      (_) => _runAutoRefresh(),
    );
  }

  Future<void> _runAutoRefresh() async {
    if (!mounted || _autoRefreshVisible != true || !_autoRefreshAppResumed) {
      return;
    }
    if (_autoRefreshRunning || !autoRefreshEnabled) {
      return;
    }
    _autoRefreshRunning = true;
    try {
      await onAutoRefresh();
    } finally {
      _autoRefreshRunning = false;
    }
  }
}

class _AutoRefreshLifecycleObserver with WidgetsBindingObserver {
  _AutoRefreshLifecycleObserver(this._onChanged);

  final void Function(AppLifecycleState state) _onChanged;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _onChanged(state);
  }
}
