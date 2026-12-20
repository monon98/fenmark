import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/features/stock_detail/application/kline_indicator_prefs.dart';
import 'package:fenmark/features/stock_detail/application/kline_indicators.dart';
import 'package:fenmark/features/stock_detail/presentation/widgets/kline_indicator_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakePrefs extends KlineIndicatorPrefs {
  _FakePrefs(this.initial);

  final KlineIndicatorSettings initial;

  @override
  Future<KlineIndicatorSettings> build() async => initial;
}

Widget host({
  KlineIndicatorSettings? initial,
  required Future<void> Function(KlineIndicatorSettings) onSave,
}) => ProviderScope(
  overrides: [
    klineIndicatorSettingsProvider.overrideWith(
      () => _FakePrefs(initial ?? KlineIndicatorSettings.defaults),
    ),
  ],
  child: MaterialApp(
    theme: AppTheme.dark(),
    home: Scaffold(
      body: KlineIndicatorSheet(
        initial: initial ?? KlineIndicatorSettings.defaults,
        onSave: onSave,
      ),
    ),
  ),
);

Finder _rowIcon(String rowKey, IconData icon) => find.descendant(
  of: find.byKey(ValueKey(rowKey)),
  matching: find.byIcon(icon),
);

void main() {
  testWidgets('管理面板包含全部主图与副图指标，单选与有序多选立即保存', (tester) async {
    final saved = <KlineIndicatorSettings>[];
    await tester.pumpWidget(host(onSave: (value) async => saved.add(value)));
    await tester.pumpAndSettle();

    for (final id in kOverlayIndicatorIds) {
      expect(
        find.byKey(ValueKey('indicator-overlay-${id?.name ?? 'none'}')),
        findsOneWidget,
      );
    }
    for (final id in kPaneIndicatorIds) {
      expect(find.byKey(ValueKey('indicator-pane-${id.name}')), findsOneWidget);
    }
    expect(
      kPaneIndicatorIds,
      containsAll(<IndicatorId>[
        IndicatorId.dmi,
        IndicatorId.cci,
        IndicatorId.bias,
        IndicatorId.roc,
        IndicatorId.trix,
        IndicatorId.psy,
      ]),
    );
    expect(
      _rowIcon('indicator-overlay-ma', Icons.radio_button_checked),
      findsOneWidget,
    );
    expect(
      _rowIcon('indicator-pane-vol', Icons.check_box_rounded),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('indicator-overlay-ema')));
    await tester.pumpAndSettle();
    expect(saved.last.selectedOverlay, IndicatorId.ema);
    expect(
      _rowIcon('indicator-overlay-ema', Icons.radio_button_checked),
      findsOneWidget,
    );
    expect(
      _rowIcon('indicator-overlay-ma', Icons.radio_button_checked),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey('indicator-pane-macd')));
    await tester.pumpAndSettle();
    expect(saved.last.panes, [IndicatorId.vol, IndicatorId.macd]);

    // 已达两个：第三个不保存并显示限制提示。
    await tester.tap(find.byKey(const ValueKey('indicator-pane-kdj')));
    await tester.pumpAndSettle();
    expect(saved.last.panes, [IndicatorId.vol, IndicatorId.macd]);
    expect(find.text('副图最多同时显示 2 个'), findsOneWidget);

    // 取消后重新选择会排到末尾。
    await tester.tap(find.byKey(const ValueKey('indicator-pane-vol')));
    await tester.pumpAndSettle();
    expect(saved.last.panes, [IndicatorId.macd]);
    await tester.tap(find.byKey(const ValueKey('indicator-pane-vol')));
    await tester.pumpAndSettle();
    expect(saved.last.panes, [IndicatorId.macd, IndicatorId.vol]);

    await tester.tap(find.byKey(const ValueKey('indicator-overlay-none')));
    await tester.pumpAndSettle();
    expect(saved.last.selectedOverlay, isNull);
  });

  testWidgets('P1 指标可展开编辑参数并加入副图', (tester) async {
    final saved = <KlineIndicatorSettings>[];
    await tester.pumpWidget(host(onSave: (value) async => saved.add(value)));
    await tester.pumpAndSettle();

    final params = find.byKey(const ValueKey('indicator-params-dmi'));
    await tester.ensureVisible(params);
    await tester.pumpAndSettle();
    await tester.tap(params);
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('indicator-field-dmi-n'));
    expect(tester.widget<TextField>(field).controller!.text, '14');

    await tester.enterText(field, '10');
    await tester.pumpAndSettle();
    expect(saved.last.paramsOf(IndicatorId.dmi).intOf('n'), 10);
    expect(saved.last.panes, [IndicatorId.vol]);

    final dmi = find.byKey(const ValueKey('indicator-pane-dmi'));
    await tester.ensureVisible(dmi);
    await tester.pumpAndSettle();
    await tester.tap(dmi);
    await tester.pumpAndSettle();
    expect(saved.last.panes, [IndicatorId.vol, IndicatorId.dmi]);
    expect(
      _rowIcon('indicator-pane-dmi', Icons.check_box_rounded),
      findsOneWidget,
    );
  });

  testWidgets('展开 MACD 参数：合法输入立即保存，非法输入行内报错且不保存', (tester) async {
    final saved = <KlineIndicatorSettings>[];
    await tester.pumpWidget(host(onSave: (value) async => saved.add(value)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('indicator-params-macd')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('indicator-editor-macd')), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('indicator-field-macd-fast')),
      '10',
    );
    await tester.pumpAndSettle();
    expect(saved, isNotEmpty);
    expect(saved.last.macdFast, 10);
    expect(saved.last.macdSlow, 26);
    expect(saved.last.macdSignal, 9);
    final countAfterValid = saved.length;

    await tester.enterText(
      find.byKey(const ValueKey('indicator-field-macd-slow')),
      '5',
    );
    await tester.pumpAndSettle();
    expect(saved.length, countAfterValid);
    expect(find.text('参数不合法，请检查范围'), findsOneWidget);

    // 改回合法慢线后恢复自动保存并清除错误。
    await tester.enterText(
      find.byKey(const ValueKey('indicator-field-macd-slow')),
      '30',
    );
    await tester.pumpAndSettle();
    expect(saved.length, countAfterValid + 1);
    expect(saved.last.macdSlow, 30);
    expect(find.text('参数不合法，请检查范围'), findsNothing);

    // 再次点击参数图标收起编辑器。
    await tester.tap(find.byKey(const ValueKey('indicator-params-macd')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('indicator-editor-macd')), findsNothing);
  });

  testWidgets('MA 列表编辑保留可见交集，新增周期自动可见', (tester) async {
    final saved = <KlineIndicatorSettings>[];
    await tester.pumpWidget(host(onSave: (value) async => saved.add(value)));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const ValueKey('indicator-params-ma')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('indicator-params-ma')));
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('indicator-field-ma-periods'));
    expect(tester.widget<TextField>(field).controller!.text, '5, 10, 20');

    await tester.enterText(field, '5, 10, 20, 60');
    await tester.pumpAndSettle();
    expect(saved.last.maPeriods, [5, 10, 20, 60]);
    expect(saved.last.visibleMaPeriods, [5, 10, 20, 60]);

    await tester.enterText(field, '5, 60');
    await tester.pumpAndSettle();
    expect(saved.last.maPeriods, [5, 60]);
    expect(saved.last.visibleMaPeriods, [5, 60]);

    await tester.enterText(field, '5, 5');
    await tester.pumpAndSettle();
    expect(saved.last.maPeriods, [5, 60]);
    expect(find.text('参数不合法，请检查范围'), findsOneWidget);
  });

  testWidgets('RSI / WR / OBV 可编辑参数，成交量不显示参数按钮', (tester) async {
    final saved = <KlineIndicatorSettings>[];
    await tester.pumpWidget(host(onSave: (value) async => saved.add(value)));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('indicator-params-vol')), findsNothing);
    expect(find.byKey(const ValueKey('indicator-params-wr')), findsOneWidget);
    expect(find.byKey(const ValueKey('indicator-params-obv')), findsOneWidget);
    expect(find.byKey(const ValueKey('indicator-params-rsi')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('indicator-params-rsi')));
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('indicator-field-rsi-periods'));
    await tester.enterText(field, '9, 12');
    await tester.pumpAndSettle();
    expect(saved.last.paramsOf(IndicatorId.rsi).intsOf('periods'), [9, 12]);
  });

  testWidgets('恢复默认回填并保存默认布局与参数', (tester) async {
    final initial = KlineIndicatorSettings(
      params: {
        IndicatorId.ma: IndicatorParams({
          'periods': [3, 7],
        }),
        IndicatorId.macd: IndicatorParams({'fast': 8, 'slow': 17, 'signal': 9}),
      },
      selectedOverlay: IndicatorId.ema,
      visibleMaPeriods: [3],
      panes: const [IndicatorId.rsi],
    );
    final saved = <KlineIndicatorSettings>[];
    await tester.pumpWidget(
      host(initial: initial, onSave: (value) async => saved.add(value)),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('恢复默认'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('恢复默认'));
    await tester.pumpAndSettle();
    expect(saved.last, KlineIndicatorSettings.defaults);
    expect(
      _rowIcon('indicator-overlay-ma', Icons.radio_button_checked),
      findsOneWidget,
    );
    expect(
      _rowIcon('indicator-pane-vol', Icons.check_box_rounded),
      findsOneWidget,
    );
    expect(
      _rowIcon('indicator-pane-rsi', Icons.check_box_outline_blank_rounded),
      findsOneWidget,
    );

    // 恢复默认按钮在弹层底部；重置后再点上方 MA 参数按钮前，先滚回可见区域。
    final maParams = find.byKey(const ValueKey('indicator-params-ma'));
    await tester.ensureVisible(maParams);
    await tester.pumpAndSettle();
    await tester.tap(maParams);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey('indicator-field-ma-periods')),
          )
          .controller!
          .text,
      '5, 10, 20',
    );
  });

  testWidgets('保存失败时回滚面板草稿并显示错误', (tester) async {
    final attempts = <KlineIndicatorSettings>[];
    await tester.pumpWidget(
      host(
        onSave: (value) async {
          attempts.add(value);
          throw StateError('disk full');
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('indicator-overlay-ema')));
    await tester.pumpAndSettle();
    expect(attempts, hasLength(1));
    expect(attempts.single.selectedOverlay, IndicatorId.ema);
    expect(find.text('保存失败，请重试'), findsOneWidget);
    // 草稿回滚：MA 仍为选中态，EMA 恢复未选中。
    expect(
      _rowIcon('indicator-overlay-ma', Icons.radio_button_checked),
      findsOneWidget,
    );
    expect(
      _rowIcon('indicator-overlay-ema', Icons.radio_button_checked),
      findsNothing,
    );
    expect(
      _rowIcon('indicator-overlay-ema', Icons.radio_button_unchecked),
      findsOneWidget,
    );
  });
}
