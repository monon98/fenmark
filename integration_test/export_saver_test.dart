import 'dart:io';

import 'package:fin_pulse/features/settings/data/export_saver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 真机验证：导出文件落到用户可见的「下载」目录（Android MediaStore）。
///
/// 运行方式：
///   flutter test integration_test/export_saver_test.dart -d DEVICE_ID
///
/// 测试结束后可从电脑复核：
///   adb shell ls /sdcard/Download | grep fin_pulse_export_probe
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('导出文件保存到系统下载目录', (tester) async {
    final temp = await getTemporaryDirectory();
    final name =
        'fin_pulse_export_probe_${DateTime.now().millisecondsSinceEpoch}.txt';
    final source = File(p.join(temp.path, name));
    await source.writeAsString('fin_pulse export probe');

    final saved = await saveExportToUserFolder(
      sourcePath: source.path,
      fileName: name,
      mimeType: 'text/plain',
    );

    // ignore: avoid_print
    print('SAVED_EXPORT_NAME=$name');
    // ignore: avoid_print
    print('SAVED_EXPORT_PATH=${saved.path}');

    expect(saved.location, isNotEmpty);
    expect(saved.path, isNotNull);
    if (Platform.isAndroid) {
      expect(saved.location, contains('下载'));
    }
  });
}
