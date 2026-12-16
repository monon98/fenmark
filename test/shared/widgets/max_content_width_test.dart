import 'package:fenmark/shared/tokens/tokens.dart';
import 'package:fenmark/shared/widgets/max_content_width.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pumpPage(
  WidgetTester tester, {
  required Size size,
  required Widget body,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('宽屏页')),
        body: body,
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('宽屏 1200：正文限宽 720 居中，AppBar 保持满宽', (tester) async {
    await _pumpPage(
      tester,
      size: const Size(1200, 800),
      body: const MaxContentWidth(
        child: SizedBox.expand(key: ValueKey<String>('content')),
      ),
    );

    expect(tester.getSize(find.byType(AppBar)).width, 1200);
    final rect = tester.getRect(find.byKey(const ValueKey<String>('content')));
    expect(rect.width, AppLayout.maxContentWidth);
    expect(rect.left, (1200 - AppLayout.maxContentWidth) / 2);
    expect(rect.right, 1200 - (1200 - AppLayout.maxContentWidth) / 2);
    expect(rect.height, greaterThan(0));
  });

  testWidgets('窄屏 390：正文占满全宽，不额外居中留白', (tester) async {
    await _pumpPage(
      tester,
      size: const Size(390, 800),
      body: const MaxContentWidth(
        child: SizedBox.expand(key: ValueKey<String>('content')),
      ),
    );

    final rect = tester.getRect(find.byKey(const ValueKey<String>('content')));
    expect(rect.width, 390);
    expect(rect.left, 0);
  });

  testWidgets('TabBar / TabBarView 在限宽正文内同样收窄到 720', (tester) async {
    await _pumpPage(
      tester,
      size: const Size(1200, 800),
      body: const MaxContentWidth(
        child: DefaultTabController(
          length: 2,
          child: Column(
            children: [
              TabBar(
                tabs: [
                  Tab(text: '一'),
                  Tab(text: '二'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    Center(key: ValueKey<String>('tab-a'), child: Text('A')),
                    Center(child: Text('B')),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(
      tester.getSize(find.byType(TabBar)).width,
      AppLayout.maxContentWidth,
    );
    final tab = tester.getRect(find.byKey(const ValueKey<String>('tab-a')));
    expect(tab.width, AppLayout.maxContentWidth);
  });
}
