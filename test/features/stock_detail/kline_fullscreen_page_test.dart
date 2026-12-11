import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/models/kline.dart';
import 'package:fin_pulse/core/models/quote.dart';
import 'package:fin_pulse/features/stock_detail/application/kline_indicator_prefs.dart';
import 'package:fin_pulse/features/stock_detail/application/stock_detail_provider.dart';
import 'package:fin_pulse/features/stock_detail/presentation/kline_fullscreen_page.dart';
import 'package:fin_pulse/features/stock_detail/presentation/widgets/kline_chart.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeIndicatorPrefs extends KlineIndicatorPrefs {
  @override
  Future<KlineIndicatorSettings> build() async =>
      KlineIndicatorSettings.defaults;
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
  }) => ProviderScope(
    overrides: [
      stockKlineBarsProvider.overrideWith((ref, query) async => bars(20)),
      klineIndicatorSettingsProvider.overrideWith(_FakeIndicatorPrefs.new),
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

  testWidgets('全屏页提供副图/区间预设与指标入口', (tester) async {
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();

    expect(find.text('副图'), findsOneWidget);
    expect(find.text('自由缩放'), findsOneWidget);
    expect(find.text('MA5'), findsOneWidget);
    expect(find.text('成交量'), findsOneWidget);

    // 单击副图切换，MACD 激活后再次点击进入指标参数。
    await tester.tap(find.text('MACD'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MACD'));
    await tester.pumpAndSettle();
    expect(find.text('指标参数'), findsOneWidget);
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
}
