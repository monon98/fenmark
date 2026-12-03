import 'package:fin_pulse/app/app.dart';
import 'package:fin_pulse/features/market/presentation/market_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// 真机/模拟器冒烟测试（不进默认 `flutter test` 套件）。
///
/// 运行方式：
///   flutter test integration_test/app_smoke_test.dart -d DEVICE_ID
///
/// 覆盖的是「沙箱里验证不了」的那部分：插件（secure_storage / sqflite）
/// 在真实平台通道上可用、应用能渲染首帧、首启落到引导页而不是崩溃。
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('应用可启动并渲染首帧（无 Token 时落在引导页）', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: FinPulseApp()));
    // 首帧之后留一拍给异步 Token 读取与路由重定向。
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(tester.takeException(), isNull);
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(MarketPage), findsNothing);
    // 引导页或加载态二者其一，重点是「没有白屏/崩溃」。
    expect(find.byType(Scaffold), findsWidgets);
  });
}
