import 'dart:io';

import 'package:fin_pulse/features/settings/data/export_saver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

/// 桌面/兜底分支：非 Android 平台复制到系统「下载」目录。
class _FakePathProvider extends PathProviderPlatform {
  _FakePathProvider(this.downloads);

  final Directory downloads;

  @override
  Future<String?> getDownloadsPath() async => downloads.path;

  @override
  Future<String?> getApplicationDocumentsPath() async => downloads.path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('saveExportToUserFolder（桌面兜底）', () {
    late Directory temp;
    late Directory downloads;

    setUp(() {
      temp = Directory.systemTemp.createTempSync('fin_pulse_export_');
      downloads = Directory(p.join(temp.path, 'downloads'))..createSync();
      PathProviderPlatform.instance = _FakePathProvider(downloads);
    });

    tearDown(() {
      if (temp.existsSync()) temp.deleteSync(recursive: true);
    });

    test('复制到下载目录并保留内容', () async {
      final source = File(p.join(temp.path, 'watchlist.csv'))
        ..writeAsStringSync('\uFEFF代码,名称\n600519,贵州茅台\n');

      final saved = await saveExportToUserFolder(
        sourcePath: source.path,
        fileName: '自选_20261207.csv',
        mimeType: 'text/csv',
      );

      expect(saved.path, p.join(downloads.path, '自选_20261207.csv'));
      expect(saved.location, contains('下载'));
      final copied = File(saved.path!);
      expect(copied.existsSync(), isTrue);
      expect(copied.readAsBytesSync().take(3), [0xEF, 0xBB, 0xBF]);
      expect(copied.readAsStringSync(), contains('贵州茅台'));
      expect(source.existsSync(), isTrue);
    });

    test('重名时追加序号而不覆盖', () async {
      final first = File(p.join(temp.path, 'a.csv'))..writeAsStringSync('1');
      final second = File(p.join(temp.path, 'b.csv'))..writeAsStringSync('2');

      final a = await saveExportToUserFolder(
        sourcePath: first.path,
        fileName: 'data.csv',
        mimeType: 'text/csv',
      );
      final b = await saveExportToUserFolder(
        sourcePath: second.path,
        fileName: 'data.csv',
        mimeType: 'text/csv',
      );

      expect(a.path, p.join(downloads.path, 'data.csv'));
      expect(b.path, p.join(downloads.path, 'data (1).csv'));
      expect(File(b.path!).readAsStringSync(), '2');
    });
  });
}
