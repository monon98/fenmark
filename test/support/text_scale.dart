import 'package:flutter_test/flutter_test.dart';

/// UI-15：将平台文字缩放固定为 1.3×，测试结束自动还原。
///
/// 放在 `pumpWidget` 之前调用；`MaterialApp` 内经 `MediaQuery.fromView`
/// 读取该值，页面按 1.3× 字号布局。
void useTextScale13(WidgetTester tester) {
  tester.platformDispatcher.textScaleFactorTestValue = 1.3;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}
