import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/models/kline.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/core/models/special_market.dart';
import 'package:fenmark/features/stock_detail/application/kline_indicator_prefs.dart';
import 'package:fenmark/features/stock_detail/application/stock_detail_provider.dart';
import 'package:fenmark/features/stock_detail/presentation/kline_fullscreen_page.dart';
import 'package:fenmark/features/stock_detail/presentation/widgets/kline_chart.dart';
import 'package:fenmark/features/stock_detail/presentation/widgets/kline_weekly_overview.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeIndicatorPrefs extends KlineIndicatorPrefs {
  @override
  Future<KlineIndicatorSettings> build() async =>
      KlineIndicatorSettings.defaults;

  @override
  Future<void> save(KlineIndicatorSettings next) async {
    state = AsyncData(next);
  }
}

void main() {
  List<Quote> bars(int count) => [
    for (var i = 0; i < count; i++)
      Quote(
        thscode: '600519.SH',
        timestamp: DateTime(2026, 9, 1 + i).millisecondsSinceEpoch,
        openPrice: 1500 + i.toDouble(),
        highPrice: 1520 + i.toDouble(),
        lowPrice: 1490 + i.toDouble(),
        lastPrice: 1500 + i.toDouble(),
        volume: 1000,
        turnover: 1500000,
      ),
  ];

  Widget page({
    KlineInterval interval = KlineInterval.day,
    AdjustType? adjust,
    bool isIndex = false,
    KlineSubchart subchart = KlineSubchart.volume,
    List<AdjustmentEvent> events = const <AdjustmentEvent>[],
  }) => ProviderScope(
    overrides: [
      stockKlineBarsProvider.overrideWith((ref, query) async => bars(20)),
      klineIndicatorSettingsProvider.overrideWith(_FakeIndicatorPrefs.new),
      adjustmentEventsProvider.overrideWith((ref, thscode) async => events),
    ],
    child: MaterialApp(
      theme: AppTheme.dark(),
      home: KlineFullscreenPage(
        thscode: '600519.SH',
        name: '贵州茅台',
        isIndex: isIndex,
        initialInterval: interval,
        initialAdjust:
            adjust ?? (isIndex ? AdjustType.none : AdjustType.forward),
        initialBars: bars(20),
        subchart: subchart,
      ),
    ),
  );

  testWidgets('全屏页展示标题、根数与可交互图表', (tester) async {
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();

    expect(find.text('贵州茅台 · 日K · 前复权'), findsOneWidget);
    expect(find.text('共 20 根'), findsOneWidget);
    expect(find.byType(PannableKlineChart), findsOneWidget);
    expect(find.byType(CandlestickChart), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
  });

  testWidgets('全屏页按传入副图渲染 MACD', (tester) async {
    await tester.pumpWidget(page(subchart: KlineSubchart.macd));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // 价格区 MA 叠加层 + MACD 的 DIF/DEA 折线。
    expect(find.byType(LineChart), findsNWidgets(2));
  });

  testWidgets('全屏页提供周期与复权切换；指数隐藏切换', (tester) async {
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    expect(find.text('周期'), findsOneWidget);
    expect(find.text('复权'), findsOneWidget);
    expect(find.text('日K'), findsOneWidget);
    expect(find.text('前复权'), findsOneWidget);

    await tester.tap(find.text('日K'));
    await tester.pumpAndSettle();
    expect(find.text('周K'), findsOneWidget);
    expect(find.text('月K'), findsOneWidget);
    await tester.tap(find.text('周K'));
    await tester.pumpAndSettle();
    expect(find.text('贵州茅台 · 周K · 前复权'), findsOneWidget);

    await tester.tap(find.text('前复权'));
    await tester.pumpAndSettle();
    expect(find.text('不复权'), findsOneWidget);
    expect(find.text('后复权'), findsOneWidget);
    await tester.tap(find.text('后复权'));
    await tester.pumpAndSettle();
    expect(find.text('贵州茅台 · 周K · 后复权'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(page(isIndex: true));
    await tester.pumpAndSettle();
    expect(find.text('周期'), findsNothing);
    expect(find.text('复权'), findsNothing);
    expect(find.text('贵州茅台 · 日K · 不复权'), findsOneWidget);
  });

  testWidgets('全屏页提供副图/区间预设；长按 MACD 打开单项参数', (tester) async {
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();

    expect(find.text('副图'), findsOneWidget);
    expect(find.text('自由缩放'), findsOneWidget);
    expect(find.text('MA5'), findsOneWidget);
    expect(find.text('成交量'), findsOneWidget);

    // 单击副图切换；不会弹出全部指标配置。
    await tester.tap(find.text('MACD'));
    await tester.pumpAndSettle();
    expect(find.text('指标参数'), findsNothing);
    await tester.longPress(find.text('MACD'));
    await tester.pumpAndSettle();
    expect(find.text('MACD 参数'), findsOneWidget);
    expect(find.byKey(const ValueKey('kline-edit-macd-fast')), findsOneWidget);
    expect(find.byKey(const ValueKey('kline-edit-ma-period')), findsNothing);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('自由缩放'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('近3月'));
    await tester.pumpAndSettle();
    expect(find.text('近3月'), findsOneWidget);
    expect(find.text('共 20 根'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('长按 MA / MACD 只保存当前指标参数', (tester) async {
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(KlineFullscreenPage)),
    );

    await tester.longPress(find.text('MA5'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('kline-edit-ma-period')), findsOneWidget);
    expect(find.byKey(const ValueKey('kline-edit-macd-fast')), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey('kline-edit-ma-period')),
      '7',
    );
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(
      container.read(klineIndicatorSettingsProvider).valueOrNull?.maPeriods,
      [7, 10, 20],
    );
    expect(find.text('MA7'), findsOneWidget);
    expect(find.text('MA5'), findsNothing);

    await tester.longPress(find.text('MACD'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('kline-edit-ma-period')), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey('kline-edit-macd-fast')),
      '6',
    );
    await tester.enterText(
      find.byKey(const ValueKey('kline-edit-macd-slow')),
      '13',
    );
    await tester.enterText(
      find.byKey(const ValueKey('kline-edit-macd-signal')),
      '5',
    );
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    final settings = container.read(klineIndicatorSettingsProvider).valueOrNull;
    expect(settings?.maPeriods, [7, 10, 20]);
    expect(settings?.macdFast, 6);
    expect(settings?.macdSlow, 13);
    expect(settings?.macdSignal, 5);
    expect(find.text('MACD 参数'), findsNothing);
  });

  testWidgets('退出全屏：先转回竖屏并正常关闭（修复 PopScope 拦截）', (tester) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    // 需要一个可退的导航栈，否则根路由 pop 掉不了。
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          stockKlineBarsProvider.overrideWith((ref, query) async => bars(20)),
          klineIndicatorSettingsProvider.overrideWith(_FakeIndicatorPrefs.new),
          adjustmentEventsProvider.overrideWith(
            (ref, thscode) async => const <AdjustmentEvent>[],
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const Scaffold(body: SizedBox.shrink()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => KlineFullscreenPage(
          thscode: '600519.SH',
          name: '贵州茅台',
          isIndex: false,
          initialInterval: KlineInterval.day,
          initialAdjust: AdjustType.forward,
          initialBars: bars(20),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(KlineFullscreenPage), findsOneWidget);

    await tester.tap(find.byTooltip('退出全屏'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));
    await tester.pumpAndSettle();
    expect(find.byType(KlineFullscreenPage), findsNothing);
    final orientations = calls
        .where((c) => c.method == 'SystemChrome.setPreferredOrientations')
        .map((c) => c.arguments)
        .toList();
    expect(orientations, isNotEmpty);
    expect(orientations.last, contains('DeviceOrientation.portraitUp'));
  });

  testWidgets('窄屏与矮屏：顶部横条保留，左侧栏始终不出现', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const ValueKey('klineFullscreenLeftColumn')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('klineFullscreenTopBar')), findsOneWidget);
    for (final label in ['周期', '范围', '副图', '成交量', 'MACD', '均线', 'MA5', '复权']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.byTooltip('退出全屏'), findsOneWidget);
    expect(find.byType(PannableKlineChart), findsOneWidget);

    // 矮屏同样使用顶部横条，不占用图表宽度。
    tester.view.physicalSize = const Size(800, 330);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const ValueKey('klineFullscreenLeftColumn')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('klineFullscreenTopBar')), findsOneWidget);
    expect(find.text('周期'), findsOneWidget);
  });

  testWidgets('常规横屏选项位于顶部，周全宽显示并点选聚焦', (tester) async {
    tester.view.physicalSize = const Size(800, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const ValueKey('klineFullscreenLeftColumn')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('klineFullscreenTopBar')), findsOneWidget);
    expect(
      tester.getSize(find.byType(PannableKlineChart)).width,
      greaterThan(700),
    );
    expect(find.byType(KlineWeeklyOverview), findsOneWidget);

    // 点选最早一周：主图聚焦到该周，底部出现区间统计。
    final rect = tester.getRect(find.byType(KlineWeeklyOverview));
    await tester.tapAt(Offset(rect.left + 2, rect.center.dy));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(KlineRangeStatsBar), findsOneWidget);
    final stats = tester.widget<KlineRangeStatsBar>(
      find.byType(KlineRangeStatsBar),
    );
    expect(stats.start, 0);
    expect(stats.end, lessThan(19));
    final overview = tester.widget<KlineWeeklyOverview>(
      find.byType(KlineWeeklyOverview),
    );
    expect(overview.selectedWeekStart, 0);

    // 高度不足 420 时隐藏周线概览（顶部横条仍在）。
    tester.view.physicalSize = const Size(800, 400);
    await tester.pumpAndSettle();
    expect(find.byType(KlineWeeklyOverview), findsNothing);
    expect(find.byKey(const ValueKey('klineFullscreenTopBar')), findsOneWidget);
    expect(find.byType(KlineRangeStatsBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('日 K 命中除权除息日时显示「除」标记', (tester) async {
    tester.view.physicalSize = const Size(800, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      page(
        events: [
          AdjustmentEvent(
            ticker: '600519.SH',
            exDateMs: DateTime(2026, 9, 2).millisecondsSinceEpoch,
            dividendPerShare: 0.5,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('kline-event-1')), findsOneWidget);
    expect(find.text('除'), findsOneWidget);
    // 指数不请求复权事件（isIndex 分支不显示标记）。
    tester.view.physicalSize = const Size(800, 500);
    await tester.pumpWidget(
      page(
        isIndex: true,
        events: [
          AdjustmentEvent(
            ticker: '000300.SH',
            exDateMs: DateTime(2026, 9, 2).millisecondsSinceEpoch,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('除'), findsNothing);
  });
}
