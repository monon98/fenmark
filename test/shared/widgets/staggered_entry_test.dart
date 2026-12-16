import 'package:fenmark/shared/widgets/staggered_entry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _opacityOf(WidgetTester tester, Key key) {
  final fade = tester.widget<FadeTransition>(
    find.descendant(of: find.byKey(key), matching: find.byType(FadeTransition)),
  );
  return fade.opacity.value;
}

Widget _app({bool disableAnimations = false}) {
  return MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(disableAnimations: disableAnimations),
      child: child!,
    ),
    home: const Scaffold(
      body: Column(
        children: [
          StaggeredEntry(key: ValueKey('first'), index: 0, child: Text('第一项')),
          StaggeredEntry(key: ValueKey('third'), index: 2, child: Text('第三项')),
          StaggeredEntry(key: ValueKey('late'), index: 30, child: Text('长列表项')),
          StaggeredEntry(key: ValueKey('capped'), index: 8, child: Text('上限项')),
        ],
      ),
    ),
  );
}

void main() {
  testWidgets('按 index 以 40ms 错峰淡入并上移', (tester) async {
    await tester.pumpWidget(_app());
    expect(_opacityOf(tester, const ValueKey('first')), 0);
    expect(_opacityOf(tester, const ValueKey('third')), 0);

    await tester.pump(const Duration(milliseconds: 50));
    expect(_opacityOf(tester, const ValueKey('first')), greaterThan(0));
    expect(_opacityOf(tester, const ValueKey('third')), 0);

    await tester.pump(const Duration(milliseconds: 50));
    expect(_opacityOf(tester, const ValueKey('third')), greaterThan(0));

    await tester.pumpAndSettle();
    expect(_opacityOf(tester, const ValueKey('first')), 1);
    expect(_opacityOf(tester, const ValueKey('third')), 1);
    expect(_opacityOf(tester, const ValueKey('late')), 1);
    final slide = tester.widget<SlideTransition>(
      find.descendant(
        of: find.byKey(const ValueKey('first')),
        matching: find.byType(SlideTransition),
      ),
    );
    expect(slide.position.value, Offset.zero);
  });

  testWidgets('超过错峰上限的项与第 cap 项同延迟', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pump(const Duration(milliseconds: 300));
    // 第 8 项之后不再增加延迟：index 8 与 index 30 都尚未开始。
    expect(_opacityOf(tester, const ValueKey('capped')), 0);
    expect(_opacityOf(tester, const ValueKey('late')), 0);

    await tester.pump(const Duration(milliseconds: 80));
    final capped = _opacityOf(tester, const ValueKey('capped'));
    expect(capped, greaterThan(0));
    expect(_opacityOf(tester, const ValueKey('late')), capped);
    await tester.pumpAndSettle();
    expect(_opacityOf(tester, const ValueKey('late')), 1);
  });

  testWidgets('系统关闭动画时直接呈现', (tester) async {
    await tester.pumpWidget(_app(disableAnimations: true));
    expect(_opacityOf(tester, const ValueKey('first')), 1);
    expect(_opacityOf(tester, const ValueKey('third')), 1);
    expect(_opacityOf(tester, const ValueKey('late')), 1);
  });
}
