import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/models/kline.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/core/models/special_market.dart';
import 'package:fenmark/features/stock_detail/application/kline_indicator_prefs.dart';
import 'package:fenmark/features/stock_detail/application/kline_indicators.dart';
import 'package:fenmark/features/stock_detail/application/stock_detail_provider.dart';
import 'package:fenmark/features/stock_detail/presentation/kline_fullscreen_page.dart';
import 'package:fenmark/features/stock_detail/presentation/widgets/kline_chart.dart';
import 'package:fenmark/features/stock_detail/presentation/widgets/kline_indicator_pane.dart';
import 'package:fenmark/features/stock_detail/presentation/widgets/kline_weekly_overview.dart';
import 'package:fenmark/l10n/l10n.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/text_scale.dart';

class _FakeIndicatorPrefs extends KlineIndicatorPrefs {
  _FakeIndicatorPrefs([this.initial]);

  final KlineIndicatorSettings? initial;

  @override
  Future<KlineIndicatorSettings> build() async =>
      initial ?? KlineIndicatorSettings.defaults;

  @override
  Future<void> save(KlineIndicatorSettings next) async {
    state = AsyncData(next.normalized());
  }
}

void main() {
  tearDown(() => L10n.use(const Locale('zh')));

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
    KlineIndicatorSettings? indicatorSettings,
    List<AdjustmentEvent> events = const <AdjustmentEvent>[],
  }) {
    final settings = indicatorSettings ?? KlineIndicatorSettings.defaults;
    return ProviderScope(
      overrides: [
        stockKlineBarsProvider.overrideWith((ref, query) async => bars(20)),
        klineIndicatorSettingsProvider.overrideWith(
          () => _FakeIndicatorPrefs(settings),
        ),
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
        ),
      ),
    );
  }

  KlineIndicatorSettings settingsOf(WidgetTester tester) {
    final container = ProviderScope.containerOf(
      tester.element(find.byType(KlineFullscreenPage)),
    );
    return container.read(klineIndicatorSettingsProvider).valueOrNull!;
  }

  Finder inSidebar(String text) => find.descendant(
    of: find.byKey(const ValueKey('klineFullscreenLeftColumn')),
    matching: find.text(text),
  );

  Finder inSidebarKey(String key) => find.descendant(
    of: find.byKey(const ValueKey('klineFullscreenLeftColumn')),
    matching: find.byKey(ValueKey(key)),
  );

  testWidgets('全屏页展示标题、根数与可交互图表', (tester) async {
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();

    expect(find.text('贵州茅台 · 日K · 前复权'), findsOneWidget);
    expect(find.text('共 20 根'), findsOneWidget);
    expect(find.byType(PannableKlineChart), findsOneWidget);
    expect(find.byType(CandlestickChart), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(find.byType(KlineIndicatorPane), findsOneWidget);
  });

  testWidgets('全屏按 v2 设置渲染 MACD 副图，侧栏点击可关闭', (tester) async {
    final settings = KlineIndicatorSettings.defaults.copyWith(
      panes: const [IndicatorId.macd],
    );
    await tester.pumpWidget(page(indicatorSettings: settings));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(KlineIndicatorPane), findsOneWidget);
    final chart = tester.widget<PannableKlineChart>(
      find.byType(PannableKlineChart),
    );
    expect(chart.indicatorSettings, settings);
    expect(chart.indicatorSettings!.panes, [IndicatorId.macd]);
    expect(inSidebarKey('indicator-pane-macd'), findsOneWidget);

    await tester.tap(inSidebarKey('indicator-pane-macd'));
    await tester.pumpAndSettle();
    expect(settingsOf(tester).panes, isEmpty);
    expect(find.byType(KlineIndicatorPane), findsNothing);
    expect(inSidebarKey('indicator-pane-macd'), findsNothing);
    expect(inSidebar('无'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('侧栏长按主图/副图只编辑当前指标，两个副图按序渲染', (tester) async {
    final settings = KlineIndicatorSettings(
      selectedOverlay: IndicatorId.ema,
      panes: const [IndicatorId.macd, IndicatorId.rsi],
    );
    await tester.pumpWidget(page(indicatorSettings: settings));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // EMA 已选中：侧栏仅一行，不展示 MA 周期列表。
    expect(inSidebarKey('indicator-overlay-ema'), findsOneWidget);
    expect(inSidebarKey('indicator-ma-line-5'), findsNothing);
    expect(find.byType(KlineIndicatorPane), findsNWidgets(2));
    expect(
      tester.getTopLeft(inSidebarKey('indicator-pane-macd')).dy,
      lessThan(tester.getTopLeft(inSidebarKey('indicator-pane-rsi')).dy),
    );

    await tester.longPress(inSidebarKey('indicator-overlay-ema'));
    await tester.pumpAndSettle();
    expect(find.text('EMA 参数'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('indicator-dialog-field-ema-periods')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('indicator-params-rsi')), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey('indicator-dialog-field-ema-periods')),
      '10, 20',
    );
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(settingsOf(tester).paramsOf(IndicatorId.ema).intsOf('periods'), [
      10,
      20,
    ]);

    await tester.longPress(inSidebarKey('indicator-pane-rsi'));
    await tester.pumpAndSettle();
    expect(find.text('RSI 参数'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('indicator-dialog-field-rsi-periods')),
      findsOneWidget,
    );
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();

    // 点击已选副图行仅关闭该副图，不弹管理面板。
    await tester.tap(inSidebarKey('indicator-pane-macd'));
    await tester.pumpAndSettle();
    expect(find.text('指标管理'), findsNothing);
    expect(settingsOf(tester).panes, [IndicatorId.rsi]);
    expect(find.byType(KlineIndicatorPane), findsOneWidget);
    await tester.tap(inSidebarKey('indicator-overlay-ema'));
    await tester.pumpAndSettle();
    expect(settingsOf(tester).selectedOverlay, isNull);
    expect(inSidebarKey('indicator-overlay-ema'), findsNothing);
    expect(inSidebar('无'), findsOneWidget);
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

  testWidgets('侧栏默认仅展示当前指标，MA 逐线开关与指标管理面板生效', (tester) async {
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();

    expect(inSidebar('主图指标'), findsOneWidget);
    expect(inSidebar('副图指标'), findsOneWidget);
    expect(inSidebarKey('indicator-ma-line-5'), findsOneWidget);
    expect(inSidebarKey('indicator-ma-line-10'), findsOneWidget);
    expect(inSidebarKey('indicator-ma-line-20'), findsOneWidget);
    // 未选中的主图指标不在侧栏占行。
    expect(inSidebarKey('indicator-overlay-ema'), findsNothing);
    expect(inSidebarKey('indicator-overlay-boll'), findsNothing);
    expect(inSidebarKey('indicator-pane-macd'), findsNothing);
    expect(inSidebarKey('indicator-add'), findsOneWidget);
    // 添加按钮只保留左侧一个加号图标，文案不再重复带加号。
    expect(
      find.descendant(
        of: inSidebarKey('indicator-add'),
        matching: find.byIcon(Icons.add_rounded),
      ),
      findsOneWidget,
    );
    expect(inSidebar('指标'), findsOneWidget);
    expect(inSidebar('＋ 指标'), findsNothing);

    await tester.tap(inSidebarKey('indicator-ma-line-5'));
    await tester.pumpAndSettle();
    expect(settingsOf(tester).visibleMaPeriods, [10, 20]);
    // 仍保留配置行，只是不再选中。
    expect(
      find.descendant(
        of: inSidebarKey('indicator-ma-line-5'),
        matching: find.byIcon(Icons.radio_button_unchecked_rounded),
      ),
      findsOneWidget,
    );

    await tester.ensureVisible(inSidebarKey('indicator-add'));
    await tester.pumpAndSettle();
    await tester.tap(inSidebarKey('indicator-add'));
    await tester.pumpAndSettle();
    expect(find.text('指标管理'), findsOneWidget);
    expect(find.byKey(const ValueKey('indicator-overlay-ema')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('indicator-overlay-ema')));
    await tester.pumpAndSettle();
    expect(settingsOf(tester).selectedOverlay, IndicatorId.ema);
    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();

    expect(inSidebarKey('indicator-overlay-ema'), findsOneWidget);
    expect(inSidebarKey('indicator-ma-line-5'), findsNothing);
    expect(find.byType(CandlestickChart), findsOneWidget);

    // 关闭叠加后仅保留主图与副图分区标题，不再残留旧指标行。
    await tester.tap(inSidebarKey('indicator-overlay-ema'));
    await tester.pumpAndSettle();
    expect(settingsOf(tester).selectedOverlay, isNull);
    expect(inSidebar('无'), findsOneWidget);
  });

  testWidgets('长按 MA / MACD 只保存当前指标参数', (tester) async {
    await tester.pumpWidget(
      page(
        indicatorSettings: KlineIndicatorSettings.defaults.copyWith(
          panes: const [IndicatorId.vol, IndicatorId.macd],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(KlineFullscreenPage)),
    );

    await tester.longPress(inSidebarKey('indicator-ma-line-5'));
    await tester.pumpAndSettle();
    expect(find.text('MA5 · 参数'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('indicator-dialog-field-ma-periods')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('indicator-dialog-field-macd-fast')),
      findsNothing,
    );
    await tester.enterText(
      find.byKey(const ValueKey('indicator-dialog-field-ma-periods')),
      '7',
    );
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    final afterMa = container.read(klineIndicatorSettingsProvider).valueOrNull!;
    expect(afterMa.maPeriods, [7, 10, 20]);
    expect(afterMa.visibleMaPeriods, [7, 10, 20]);
    expect(inSidebar('MA7'), findsOneWidget);
    expect(inSidebar('MA5'), findsNothing);

    await tester.longPress(inSidebarKey('indicator-pane-macd'));
    await tester.pumpAndSettle();
    expect(find.text('MACD 参数'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('indicator-dialog-field-ma-periods')),
      findsNothing,
    );
    await tester.enterText(
      find.byKey(const ValueKey('indicator-dialog-field-macd-fast')),
      '6',
    );
    await tester.enterText(
      find.byKey(const ValueKey('indicator-dialog-field-macd-slow')),
      '13',
    );
    await tester.enterText(
      find.byKey(const ValueKey('indicator-dialog-field-macd-signal')),
      '5',
    );
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    final settings = container
        .read(klineIndicatorSettingsProvider)
        .valueOrNull!;
    expect(settings.maPeriods, [7, 10, 20]);
    expect(settings.macdFast, 6);
    expect(settings.macdSlow, 13);
    expect(settings.macdSignal, 5);
    expect(find.text('MACD 参数'), findsNothing);

    // 单条 MA 输入非法时不保存且不关闭弹层。
    await tester.longPress(inSidebarKey('indicator-ma-line-7'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('indicator-dialog-field-ma-periods')),
      '10',
    );
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(find.text('MA7 · 参数'), findsOneWidget);
    expect(find.text('参数不合法，请检查范围'), findsOneWidget);
    expect(
      container.read(klineIndicatorSettingsProvider).valueOrNull!.maPeriods,
      [7, 10, 20],
    );
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
  });

  testWidgets('点击自由缩放切换区间预设', (tester) async {
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    expect(find.text('自由缩放'), findsOneWidget);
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
          klineIndicatorSettingsProvider.overrideWith(
            () => _FakeIndicatorPrefs(KlineIndicatorSettings.defaults),
          ),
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

  testWidgets('窄屏与矮屏：左侧配置栏始终存在，可纵向滚动访问全部选项', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final sidebar = find.byKey(const ValueKey('klineFullscreenLeftColumn'));
    final topBar = find.byKey(const ValueKey('klineFullscreenTopBar'));
    expect(sidebar, findsOneWidget);
    expect(topBar, findsNothing);
    for (final label in [
      '配置',
      '周期',
      '范围',
      '主图指标',
      '副图指标',
      'MA5',
      'MA10',
      'MA20',
      '成交量',
      '指标',
      '复权',
    ]) {
      expect(inSidebar(label), findsOneWidget, reason: label);
    }
    expect(find.byTooltip('退出全屏'), findsOneWidget);
    expect(find.byType(PannableKlineChart), findsOneWidget);
    final sidebarRect = tester.getRect(sidebar);
    final chartRect = tester.getRect(find.byType(PannableKlineChart));
    expect(sidebarRect.left, 0);
    expect(sidebarRect.width, closeTo(klineFullscreenSidebarWidth(320), 0.01));
    expect(chartRect.left, greaterThanOrEqualTo(sidebarRect.right));
    expect(chartRect.right, lessThanOrEqualTo(320));
    expect(chartRect.width, greaterThan(0));

    // 矮屏同样保留左栏，栏内纵向滚动即可触达底部的复权选项。
    tester.view.physicalSize = const Size(800, 330);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(sidebar, findsOneWidget);
    expect(topBar, findsNothing);
    final scrollable = find.descendant(
      of: sidebar,
      matching: find.byType(SingleChildScrollView),
    );
    expect(scrollable, findsOneWidget);
    await tester.ensureVisible(inSidebar('复权'));
    await tester.pumpAndSettle();
    final adjustRect = tester.getRect(inSidebar('复权'));
    expect(adjustRect.top, greaterThanOrEqualTo(0));
    expect(adjustRect.bottom, lessThanOrEqualTo(330));
    expect(inSidebar('周期'), findsOneWidget);
    expect(find.byType(PannableKlineChart), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('常规横屏：右侧图表显示周线概览并点选聚焦，左栏选项竖向排列', (tester) async {
    tester.view.physicalSize = const Size(800, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final sidebar = find.byKey(const ValueKey('klineFullscreenLeftColumn'));
    final topBar = find.byKey(const ValueKey('klineFullscreenTopBar'));
    expect(sidebar, findsOneWidget);
    expect(topBar, findsNothing);
    final sidebarRect = tester.getRect(sidebar);
    final chartRect = tester.getRect(find.byType(PannableKlineChart));
    expect(sidebarRect.left, 0);
    expect(sidebarRect.width, closeTo(klineFullscreenSidebarWidth(800), 0.01));
    expect(chartRect.left, greaterThanOrEqualTo(sidebarRect.right));
    expect(chartRect.width, greaterThan(600));
    expect(inSidebar('配置'), findsOneWidget);

    // 左栏内各配置自上而下一条一条排列，均在左栏边界内。
    const labels = [
      '周期',
      '范围',
      '主图指标',
      'MA5',
      'MA10',
      'MA20',
      '副图指标',
      '成交量',
      '指标',
      '复权',
    ];
    double? previousBottom;
    for (final label in labels) {
      final rect = tester.getRect(inSidebar(label));
      expect(rect.left, greaterThanOrEqualTo(sidebarRect.left), reason: label);
      expect(rect.right, lessThanOrEqualTo(sidebarRect.right), reason: label);
      if (previousBottom != null) {
        expect(
          rect.top,
          greaterThanOrEqualTo(previousBottom),
          reason: '$label 应在上一项下方',
        );
      }
      previousBottom = rect.bottom;
    }
    expect(
      tester.getCenter(inSidebar('MA5')).dx,
      lessThan(tester.getCenter(find.byType(PannableKlineChart)).dx),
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

    // 高度不足 420 时隐藏周线概览；左侧配置栏与已选区间统计保留。
    tester.view.physicalSize = const Size(800, 400);
    await tester.pumpAndSettle();
    expect(find.byType(KlineWeeklyOverview), findsNothing);
    expect(sidebar, findsOneWidget);
    expect(topBar, findsNothing);
    expect(find.byType(KlineRangeStatsBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('英文 1.3× 矮屏：左侧配置栏不溢出，滚动后可切换复权', (tester) async {
    L10n.use(const Locale('en'));
    useTextScale13(tester);
    tester.view.physicalSize = const Size(640, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final sidebar = find.byKey(const ValueKey('klineFullscreenLeftColumn'));
    expect(sidebar, findsOneWidget);
    expect(find.byKey(const ValueKey('klineFullscreenTopBar')), findsNothing);
    expect(inSidebar('Settings'), findsOneWidget);
    for (final label in [
      'Interval',
      'Range',
      'Main indicator',
      'Sub charts',
      'MA5',
      'Volume',
      'Indicators',
      'Adjustment',
    ]) {
      expect(inSidebar(label), findsOneWidget, reason: label);
    }

    await tester.ensureVisible(inSidebar('Adjustment'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final adjustmentLabel = inSidebar('Adjustment');
    // 侧栏的「复权」是 _SettingSelect：点该文本所在设置区。
    await tester.tap(inSidebar('Forward-adjusted'));
    await tester.pumpAndSettle();
    expect(find.text('Unadjusted'), findsOneWidget);
    await tester.tap(find.text('Unadjusted'));
    await tester.pumpAndSettle();
    expect(find.text('Unadjusted'), findsOneWidget);
    expect(find.text('贵州茅台 · Daily · Unadjusted'), findsOneWidget);
    expect(adjustmentLabel, findsOneWidget);
    expect(find.byType(PannableKlineChart), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('横屏矮屏：两个副图都有可读高度，主图仍占最大绘图区', (tester) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final settings = KlineIndicatorSettings.defaults.copyWith(
      panes: const [IndicatorId.macd, IndicatorId.rsi],
    );
    await tester.pumpWidget(page(indicatorSettings: settings));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final panes = find.byType(KlineIndicatorPane);
    expect(panes, findsNWidgets(2));
    for (var i = 0; i < 2; i++) {
      final rect = tester.getRect(panes.at(i));
      expect(
        rect.height,
        greaterThanOrEqualTo(kKlineManagedPaneMinPlotHeight - 0.01),
        reason: '第 ${i + 1} 个副图绘图区不应被压扁',
      );
    }
    final priceRect = tester.getRect(find.byType(CandlestickChart));
    expect(priceRect.height, greaterThan(tester.getRect(panes.first).height));

    // 极矮屏幕仍不能溢出：优先保住主图最小高度，副图按余量收缩。
    tester.view.physicalSize = const Size(800, 240);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getRect(panes.first).height, greaterThan(0));
    expect(tester.getRect(panes.last).height, greaterThan(0));
    expect(
      tester.getRect(find.byType(CandlestickChart)).height,
      greaterThan(0),
    );
  });

  testWidgets('侧栏宽度随视口收敛，800 宽横屏明显窄于旧比例', (tester) async {
    tester.view.physicalSize = const Size(800, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    expect(klineFullscreenSidebarWidth(800), 128);
    expect(klineFullscreenSidebarWidth(1280), 148);
    expect(klineFullscreenSidebarWidth(640), 124);
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    final sidebarRect = tester.getRect(
      find.byKey(const ValueKey('klineFullscreenLeftColumn')),
    );
    expect(sidebarRect.width, 128);
    expect(tester.takeException(), isNull);
  });

  testWidgets('指标弹层编辑输入时键盘弹起：底层图表尺寸不变，输入区仍可滚动', (tester) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final settings = KlineIndicatorSettings.defaults.copyWith(
      panes: const [IndicatorId.macd, IndicatorId.rsi],
    );
    await tester.pumpWidget(page(indicatorSettings: settings));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final chartBefore = tester.getRect(find.byType(PannableKlineChart));
    final paneBefore = tester.getRect(find.byType(KlineIndicatorPane).last);

    await tester.ensureVisible(inSidebarKey('indicator-add'));
    await tester.pumpAndSettle();
    await tester.tap(inSidebarKey('indicator-add'));
    await tester.pumpAndSettle();
    final params = find.byKey(const ValueKey('indicator-params-macd'));
    await tester.ensureVisible(params);
    await tester.pumpAndSettle();
    await tester.tap(params);
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('indicator-field-macd-fast'));
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.tap(field);
    await tester.pump();

    // 模拟横屏键盘弹出：底层 Scaffold 不 resize，弹层只在键盘上方滚动。
    tester.view.viewInsets = const FakeViewPadding(bottom: 200);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.byType(PannableKlineChart)), chartBefore);
    expect(tester.getRect(find.byType(KlineIndicatorPane).last), paneBefore);

    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final fieldRect = tester.getRect(field);
    expect(fieldRect.top, greaterThanOrEqualTo(0));
    expect(fieldRect.bottom, lessThanOrEqualTo(360 - 200));
    await tester.enterText(field, '11');
    await tester.pumpAndSettle();
    expect(settingsOf(tester).macdFast, 11);
  });

  testWidgets('长按参数弹窗中弹出数字键盘：底层图表不变形且弹窗不溢出', (tester) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    final chartBefore = tester.getRect(find.byType(PannableKlineChart));

    await tester.longPress(inSidebarKey('indicator-ma-line-5'));
    await tester.pumpAndSettle();
    final field = find.byKey(
      const ValueKey('indicator-dialog-field-ma-periods'),
    );
    expect(field, findsOneWidget);
    await tester.tap(field);
    await tester.pump();

    tester.view.viewInsets = const FakeViewPadding(bottom: 180);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.byType(PannableKlineChart)), chartBefore);
    expect(field, findsOneWidget);
    final fieldRect = tester.getRect(field);
    expect(fieldRect.top, greaterThanOrEqualTo(0));
    expect(fieldRect.bottom, lessThanOrEqualTo(360 - 180));
    final saveRect = tester.getRect(find.text('保存'));
    expect(saveRect.bottom, lessThanOrEqualTo(360 - 180));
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
