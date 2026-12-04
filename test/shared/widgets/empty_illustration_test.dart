import 'package:fin_pulse/shared/widgets/empty_illustration.dart';
import 'package:fin_pulse/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('EmptyView 默认使用插画而不是图标', (tester) async {
    await tester.pumpWidget(
      _wrap(const EmptyView(title: '还没有自选股', message: '搜索后点星标加入')),
    );
    expect(find.byType(EmptyIllustration), findsOneWidget);
    expect(find.text('还没有自选股'), findsOneWidget);
    expect(find.text('搜索后点星标加入'), findsOneWidget);
  });

  testWidgets('显式指定图标时保留原图标（搜索空态）', (tester) async {
    await tester.pumpWidget(
      _wrap(const EmptyView(title: '没有结果', icon: Icons.search_off_rounded)),
    );
    expect(find.byType(EmptyIllustration), findsNothing);
    expect(find.byIcon(Icons.search_off_rounded), findsOneWidget);
  });
}
