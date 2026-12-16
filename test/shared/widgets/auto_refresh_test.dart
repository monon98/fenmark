import 'dart:async';

import 'package:fenmark/core/config/app_config.dart';
import 'package:fenmark/shared/widgets/auto_refresh.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('统一配置：行情 10 秒、快讯 60 秒', () {
    expect(AppConfig.quoteAutoRefreshInterval, const Duration(seconds: 10));
    expect(AppConfig.newsAutoRefreshInterval, const Duration(seconds: 60));
  });

  testWidgets('交易时段按配置间隔触发；隐藏期间停表，切回可见补刷一次', (tester) async {
    var ticks = 0;
    var visible = true;
    await tester.pumpWidget(
      TickerMode(
        enabled: visible,
        child: _Host(onTick: () async => ticks++),
      ),
    );
    await tester.pump();

    await tester.pump(const Duration(seconds: 10));
    expect(ticks, 1);

    visible = false;
    await tester.pumpWidget(
      TickerMode(
        enabled: visible,
        child: _Host(onTick: () async => ticks++),
      ),
    );
    await tester.pump();
    final hiddenTicks = ticks;
    await tester.pump(const Duration(seconds: 30));
    expect(ticks, hiddenTicks);

    visible = true;
    await tester.pumpWidget(
      TickerMode(
        enabled: visible,
        child: _Host(onTick: () async => ticks++),
      ),
    );
    await tester.pump();
    expect(ticks, hiddenTicks + 1);
  });

  testWidgets('非交易时段不触发请求', (tester) async {
    var ticks = 0;
    await tester.pumpWidget(
      TickerMode(
        enabled: true,
        child: _Host(
          onTick: () async => ticks++,
          // 2026-12-13 是周日。
          now: () => DateTime(2026, 12, 13, 10),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 35));
    expect(ticks, 0);
  });

  testWidgets('App 进入后台停表，恢复前台补刷一次', (tester) async {
    var ticks = 0;
    await tester.pumpWidget(
      TickerMode(enabled: true, child: _Host(onTick: () async => ticks++)),
    );
    await tester.pump();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    await tester.pump(const Duration(seconds: 25));
    expect(ticks, 0);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(ticks, 1);
    await tester.pump(const Duration(seconds: 10));
    expect(ticks, 2);
  });

  testWidgets('上一轮未结束时跳过本轮，不叠加请求', (tester) async {
    final gate = Completer<void>();
    var started = 0;
    await tester.pumpWidget(
      TickerMode(
        enabled: true,
        child: _Host(
          onTick: () {
            started++;
            return gate.future;
          },
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 10));
    expect(started, 1);
    await tester.pump(const Duration(seconds: 20));
    expect(started, 1);

    gate.complete();
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
    expect(started, 2);
  });

  testWidgets('快讯模式：全天触发、60 秒间隔、首次可见补刷', (tester) async {
    var ticks = 0;
    await tester.pumpWidget(
      TickerMode(
        enabled: true,
        child: _Host(
          onTick: () async => ticks++,
          // 周末也应触发：覆盖 autoRefreshEnabled。
          now: () => DateTime(2026, 12, 13, 10),
          interval: AppConfig.newsAutoRefreshInterval,
          alwaysEnabled: true,
          onFirstVisible: true,
        ),
      ),
    );
    await tester.pump();
    expect(ticks, 1);

    await tester.pump(const Duration(seconds: 59));
    expect(ticks, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(ticks, 2);
  });
}

class _Host extends StatefulWidget {
  const _Host({
    required this.onTick,
    this.now,
    this.interval,
    this.alwaysEnabled = false,
    this.onFirstVisible = false,
  });

  final Future<void> Function() onTick;
  final DateTime Function()? now;
  final Duration? interval;
  final bool alwaysEnabled;
  final bool onFirstVisible;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> with AutoRefreshMixin<_Host> {
  @override
  Duration get autoRefreshInterval =>
      widget.interval ?? AppConfig.quoteAutoRefreshInterval;

  @override
  DateTime get autoRefreshNow =>
      widget.now?.call() ?? DateTime(2026, 12, 16, 10);

  @override
  bool get autoRefreshEnabled =>
      widget.alwaysEnabled || super.autoRefreshEnabled;

  @override
  bool get autoRefreshOnFirstVisible => widget.onFirstVisible;

  @override
  Future<void> onAutoRefresh() => widget.onTick();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
