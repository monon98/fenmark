import 'package:fin_pulse/features/settings/application/throttle_prefs.dart';
import 'package:fin_pulse/shared/widgets/throttle_guard.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeThrottle extends ThrottleModeController {
  _FakeThrottle(this.enabled);

  final bool enabled;

  @override
  Future<bool> build() async => enabled;
}

Future<bool?> Function() _runGuard(WidgetTester tester, bool enabled) {
  late bool? blocked;
  final override = [
    throttleModeProvider.overrideWith(() => _FakeThrottle(enabled)),
  ];
  final container = ProviderContainer(overrides: override);
  addTearDown(container.dispose);
  return () async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: TextButton(
                  onPressed: () => blocked = blockWebUnderThrottle(context),
                  child: const Text('打开'),
                ),
              );
            },
          ),
        ),
      ),
    );
    // 异步 provider 需要先跑一轮，onPressed 里读到的才是就绪值。
    await container.read(throttleModeProvider.future);
    await tester.pump();
    await tester.tap(find.text('打开'));
    await tester.pump();
    return blocked;
  };
}

void main() {
  testWidgets('节流关闭时放行', (tester) async {
    final run = _runGuard(tester, false);
    expect(await run(), isFalse);
  });

  testWidgets('节流开启时拦截并提示', (tester) async {
    final run = _runGuard(tester, true);
    expect(await run(), isTrue);
    expect(find.textContaining('网络节流已开启'), findsOneWidget);
  });
}
