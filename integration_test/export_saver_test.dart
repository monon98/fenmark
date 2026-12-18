import 'dart:io';

import 'package:fenmark/features/settings/data/export_saver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 真机人工验证：导出文件通过系统保存框写入用户选择的位置。
///
/// 运行方式：
///   flutter test integration_test/export_saver_test.dart -d DEVICE_ID
///
/// 运行后需在系统保存框中选择位置并确认保存；测试会打印返回路径。
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('导出文件通过系统保存框保存', (tester) async {
    final temp = await getTemporaryDirectory();
    final name =
        'fenmark_export_probe_${DateTime.now().millisecondsSinceEpoch}.txt';
    final source = File(p.join(temp.path, name));
    await source.writeAsString('fenmark export probe');

    final saved = await saveExportAs(sourcePath: source.path, fileName: name);

    // ignore: avoid_print
    print('SAVED_EXPORT_NAME=$name');
    // ignore: avoid_print
    print('SAVED_EXPORT_PATH=${saved.path}');

    expect(saved.location, isNotEmpty);
    expect(saved.path, isNotNull);
  });
}
