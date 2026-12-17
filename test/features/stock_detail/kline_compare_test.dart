import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/features/stock_detail/application/kline_compare_prefs.dart';
import 'package:fenmark/features/stock_detail/presentation/widgets/kline_compare_chart.dart';
import 'package:fenmark/features/stock_detail/presentation/widgets/kline_chart.dart';
import 'package:fenmark/shared/tokens/app_palette.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<Quote> bars(List<double> closes, {String thscode = '600519.SH'}) => [
    for (var i = 0; i < closes.length; i++)
      Quote(
        thscode: thscode,
        timestamp: DateTime(2026, 9, 1 + i).millisecondsSinceEpoch,
        lastPrice: closes[i],
      ),
  ];

  Widget wrap(Widget child) => MaterialApp(
    theme: AppTheme.dark(),
    home: Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: SizedBox(width: 360, child: child),
      ),
    ),
  );

  List<CompareLine> lines(AppPalette palette) => [
    CompareLine(
      label: '本股',
      bars: bars([for (var i = 0.0; i < 10; i++) 10 + i]),
      color: palette.brand,
    ),
    CompareLine(
      label: '沪深300',
      bars: bars([
        for (var i = 0.0; i < 10; i++) 100 + i,
      ], thscode: '000300.SH'),
      color: palette.warning,
    ),
  ];

  testWidgets('对比图渲染图例与区间涨跌幅', (tester) async {
    final palette = AppPalette.dark;
    await tester.pumpWidget(wrap(KlineCompareChart(lines: lines(palette))));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('本股'), findsOneWidget);
    expect(find.text('沪深300'), findsOneWidget);
    // 10 → 19 = +90%，100 → 109 = +9%。
    expect(find.text('+90.00%'), findsOneWidget);
    expect(find.text('+9.00%'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('代表价按高开低收 / 4 加权', (tester) async {
    final palette = AppPalette.dark;
    // 首根 10（四价都是 10）；末根四价 20/24/16/20 → 均值 20，涨 100%。
    final stock = <Quote>[
      Quote(
        thscode: '600519.SH',
        timestamp: DateTime(2026, 9, 1).millisecondsSinceEpoch,
        openPrice: 10,
        highPrice: 10,
        lowPrice: 10,
        lastPrice: 10,
      ),
      Quote(
        thscode: '600519.SH',
        timestamp: DateTime(2026, 9, 2).millisecondsSinceEpoch,
        openPrice: 20,
        highPrice: 24,
        lowPrice: 16,
        lastPrice: 20,
      ),
    ];
    await tester.pumpWidget(
      wrap(
        KlineCompareChart(
          lines: [
            CompareLine(label: '本股', bars: stock, color: palette.brand),
            CompareLine(
              label: '沪深300',
              bars: bars([100, 101], thscode: '000300.SH'),
              color: palette.warning,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('+100.00%'), findsOneWidget);
  });

  testWidgets('个股不足两根时安全返回', (tester) async {
    final palette = AppPalette.dark;
    await tester.pumpWidget(
      wrap(
        KlineCompareChart(
          lines: [
            CompareLine(label: '本股', bars: bars([10]), color: palette.brand),
            CompareLine(
              label: '沪深300',
              bars: bars([100], thscode: '000300.SH'),
              color: palette.warning,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('双指捏合缩放趋势图并回调可见根数', (tester) async {
    final palette = AppPalette.dark;
    final stock = bars([for (var i = 0.0; i < 100; i++) 10 + i * 0.1]);
    final benchmark = bars([
      for (var i = 0.0; i < 100; i++) 100 + i * 0.2,
    ], thscode: '000300.SH');
    final zoomed = <int>[];
    await tester.pumpWidget(
      wrap(
        KlineCompareChart(
          lines: [
            CompareLine(label: '本股', bars: stock, color: palette.brand),
            CompareLine(
              label: '沪深300',
              bars: benchmark,
              color: palette.warning,
            ),
          ],
          visibleBars: 60,
          onZoomChanged: zoomed.add,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Column 在测试里会撑满高度，手势要落在折线图本身（painter 区域）。
    const center = Offset(200, 150);
    final left = await tester.startGesture(
      center - const Offset(50, 0),
      pointer: 1,
      kind: PointerDeviceKind.touch,
    );
    await tester.pump(const Duration(milliseconds: 16));
    final right = await tester.startGesture(
      center + const Offset(50, 0),
      pointer: 2,
      kind: PointerDeviceKind.touch,
    );
    await tester.pump(const Duration(milliseconds: 16));
    for (var i = 0; i < 8; i++) {
      await left.moveBy(const Offset(-12, 0));
      await right.moveBy(const Offset(12, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await left.up();
    await right.up();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(zoomed, isNotEmpty);
    // 张开放大 → 可见根数从 60 变少，但不小于 8。
    expect(zoomed.last, lessThan(60));
    expect(zoomed.last, greaterThanOrEqualTo(8));
  });

  testWidgets('点按趋势图记录选中的交易日并重绘 tooltip', (tester) async {
    final palette = AppPalette.dark;
    await tester.pumpWidget(wrap(KlineCompareChart(lines: lines(palette))));
    await tester.pumpAndSettle();
    final painterFinder = find.byWidgetPredicate(
      (w) =>
          w is CustomPaint &&
          w.painter != null &&
          w.painter.runtimeType.toString() == '_ComparePainter',
    );
    expect(painterFinder, findsOneWidget);
    final before = tester.widget<CustomPaint>(painterFinder).painter as dynamic;
    expect(before.selected, isNull);
    await tester.tapAt(tester.getCenter(painterFinder));
    await tester.pump();
    expect(tester.takeException(), isNull);
    final after = tester.widget<CustomPaint>(painterFinder).painter as dynamic;
    expect(after.selected, isNotNull);
    expect(after.selected, inInclusiveRange(0, 9));
  });

  test('对比图 tooltip 数据含日期、各线标签与涨跌幅', () {
    final tip = compareTooltipData(
      pctSeries: [
        [0, 10.0, -3.5],
        [0, -2.0, 5.25],
        [null, null, null],
      ],
      labels: ['本股', '沪深300', '空线'],
      dates: [DateTime(2026, 9, 1), DateTime(2026, 9, 2), DateTime(2026, 9, 3)],
      picked: 2,
    );
    expect(tip, isNotNull);
    expect(tip!.header, '2026-09-03');
    expect(
      [for (final r in tip.rows) '${r.label} ${r.text}'],
      ['本股 -3.50%', '沪深300 +5.25%'],
    );
    // 越界与所有线都为空 → 不绘制 tooltip。
    expect(
      compareTooltipData(
        pctSeries: [
          [0, 1],
        ],
        labels: ['本股'],
        dates: [DateTime(2026, 9, 1), DateTime(2026, 9, 2)],
        picked: 5,
      ),
      isNull,
    );
    expect(
      compareTooltipData(
        pctSeries: [
          [0, null],
        ],
        labels: ['本股'],
        dates: [DateTime(2026, 9, 1), DateTime(2026, 9, 2)],
        picked: 1,
      ),
      isNull,
    );
  });

  testWidgets('图例涨跌幅按当前可见区间计算', (tester) async {
    final palette = AppPalette.dark;
    await tester.pumpWidget(
      wrap(KlineCompareChart(lines: lines(palette), visibleBars: 8)),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // 最后 8 根：12..19 → +58.33%；102..109 → +6.86%。
    expect(find.text('+58.33%'), findsOneWidget);
    expect(find.text('+6.86%'), findsOneWidget);
    // 不再是整段（10..19）的 +90%。
    expect(find.text('+90.00%'), findsNothing);
  });

  test('趋势图基准候选包含常用宽基，前四个为默认', () {
    final codes = [for (final b in kCompareBenchmarkCatalog) b.thscode];
    expect(codes.take(4), ['000300.SH', '000001.SH', '399001.SZ', '399006.SZ']);
    expect(codes, contains('000688.SH'));
    expect(codes, contains('000852.SH'));
  });

  testWidgets('不传 volumeBars 时不展示成交量副图', (tester) async {
    final palette = AppPalette.dark;
    await tester.pumpWidget(wrap(KlineCompareChart(lines: lines(palette))));
    await tester.pumpAndSettle();

    expect(find.byType(KlineCompareChart), findsOneWidget);
    expect(find.byType(KlineVolumeBars), findsNothing);
  });

  testWidgets('图例超过 6 条折叠，可展开再收起', (tester) async {
    final palette = AppPalette.dark;
    final many = <CompareLine>[
      for (var i = 1; i <= 7; i++)
        CompareLine(
          label: '线$i',
          bars: bars([for (var d = 0.0; d < 10; d++) 10 + d + i]),
          color: palette.chartSeries[i % palette.chartSeries.length],
        ),
    ];
    await tester.pumpWidget(wrap(KlineCompareChart(lines: many)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    expect(find.text('线6'), findsOneWidget);
    expect(find.text('线7'), findsNothing);
    expect(find.text('+1 条'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('klineCompareLegendToggle')));
    await tester.pumpAndSettle();
    expect(find.text('线7'), findsOneWidget);
    expect(find.text('收起'), findsOneWidget);
    expect(find.text('+1 条'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('klineCompareLegendToggle')));
    await tester.pumpAndSettle();
    expect(find.text('线7'), findsNothing);
    expect(find.text('+1 条'), findsOneWidget);
  });

  testWidgets('对比走势图暴露可读语义摘要', (tester) async {
    final handle = tester.ensureSemantics();
    final palette = AppPalette.dark;
    await tester.pumpWidget(wrap(KlineCompareChart(lines: lines(palette))));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp('对比走势图，2 条序列，可见 10 根 K 线')),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('详情滚动列表里趋势图单指横拖可平移视窗', (tester) async {
    final palette = AppPalette.dark;
    final stock = bars([for (var i = 0.0; i < 100; i++) 10 + i * 0.1]);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: ListView(
            children: [
              const SizedBox(height: 120),
              Padding(
                padding: const EdgeInsets.all(12),
                child: KlineCompareChart(
                  lines: [
                    CompareLine(label: '本股', bars: stock, color: palette.brand),
                  ],
                  visibleBars: 30,
                ),
              ),
              const SizedBox(height: 1200),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final painterFinder = find.byWidgetPredicate(
      (w) =>
          w is CustomPaint &&
          w.painter != null &&
          w.painter.runtimeType.toString() == '_ComparePainter',
    );
    expect(painterFinder, findsOneWidget);
    // 初始视窗为最后 30 根：17.0 → 19.9 = +17.06%。
    expect(find.text('+17.06%'), findsOneWidget);

    final center = tester.getCenter(painterFinder);
    final gesture = await tester.startGesture(
      center,
      kind: PointerDeviceKind.touch,
    );
    await tester.pump(const Duration(milliseconds: 16));
    // 斜向滑动带纵向分量：外层列表在纵向超过 18px 后就会抢手势，
    // 趋势图必须在横向刚占优时提前接管。
    for (var i = 0; i < 14; i++) {
      await gesture.moveBy(const Offset(8, 5));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // 向右拖看到更早区间，图例涨跌幅随可见窗口变化。
    expect(find.text('+17.06%'), findsNothing);
  });
}
