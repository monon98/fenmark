import 'package:fin_pulse/features/settings/application/throttle_prefs.dart';
import 'package:fin_pulse/shared/widgets/throttled_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeThrottle extends ThrottleModeController {
  _FakeThrottle(this.value);

  final bool value;

  @override
  Future<bool> build() async => value;
}

Widget wrap(bool throttled, Widget child) => ProviderScope(
  overrides: [
    throttleModeProvider.overrideWith(() => _FakeThrottle(throttled)),
  ],
  child: MaterialApp(
    home: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('节流关闭：直接请求图片', (tester) async {
    await tester.pumpWidget(
      wrap(
        false,
        const ThrottledImage(
          url: 'https://example.com/a.png',
          width: 96,
          height: 64,
        ),
      ),
    );
    await tester.pump();
    expect(find.text('点按加载'), findsNothing);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('节流开启：先占位，点按后才真正加载', (tester) async {
    await tester.pumpWidget(
      wrap(
        true,
        const ThrottledImage(
          url: 'https://example.com/a.png',
          width: 96,
          height: 64,
        ),
      ),
    );
    await tester.pump();
    expect(find.text('点按加载'), findsOneWidget);
    expect(find.byType(Image), findsNothing);

    await tester.tap(find.text('点按加载'));
    await tester.pump();
    expect(find.byType(Image), findsOneWidget);
  });
}
