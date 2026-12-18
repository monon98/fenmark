import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:fenmark/core/data/watchlist_repository.dart';
import 'package:fenmark/features/settings/data/export_saver.dart';
import 'package:fenmark/features/settings/data/watchlist_csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

/// 记录系统保存框收到的参数，并返回预设路径（null 模拟用户取消）。
class _FakeSaveDialog {
  _FakeSaveDialog(this.selectedPath);

  final String? selectedPath;
  final List<_SaveCall> calls = <_SaveCall>[];

  Future<String?> call({
    String? dialogTitle,
    required String fileName,
    required FileType type,
    List<String>? allowedExtensions,
    required Uint8List bytes,
  }) async {
    calls.add(
      _SaveCall(
        dialogTitle: dialogTitle,
        fileName: fileName,
        type: type,
        allowedExtensions: allowedExtensions,
        bytes: bytes,
      ),
    );
    return selectedPath;
  }
}

class _SaveCall {
  const _SaveCall({
    required this.dialogTitle,
    required this.fileName,
    required this.type,
    required this.allowedExtensions,
    required this.bytes,
  });

  final String? dialogTitle;
  final String fileName;
  final FileType type;
  final List<String>? allowedExtensions;
  final Uint8List bytes;
}

class _FakePathProvider extends PathProviderPlatform {
  _FakePathProvider(this.temp);

  final Directory temp;

  @override
  Future<String?> getTemporaryPath() async => temp.path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory temp;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('fenmark_export_');
  });

  tearDown(() {
    if (temp.existsSync()) temp.deleteSync(recursive: true);
  });

  group('saveExportAs（系统保存框）', () {
    test('弹出保存框，回传文件字节与扩展名过滤', () async {
      final source = File(p.join(temp.path, 'source.csv'))
        ..writeAsStringSync('\uFEFF代码,名称\r\n600519,贵州茅台\r\n');
      final target = p.join(temp.path, 'chosen', '自选.csv');
      final dialog = _FakeSaveDialog(target);

      final saved = await saveExportAs(
        sourcePath: source.path,
        fileName: '自选.csv',
        saveDialog: dialog.call,
      );

      expect(saved.location, '你选择的位置');
      expect(saved.path, target);
      final call = dialog.calls.single;
      expect(call.dialogTitle, '选择保存位置');
      expect(call.fileName, '自选.csv');
      expect(call.type, FileType.custom);
      expect(call.allowedExtensions, ['csv']);
      expect(call.bytes, source.readAsBytesSync());
    });

    test('取消保存框抛 ExportCanceledException', () async {
      final source = File(p.join(temp.path, 'source.csv'))
        ..writeAsStringSync('a,b\r\n1,2\r\n');
      final dialog = _FakeSaveDialog(null);

      await expectLater(
        saveExportAs(
          sourcePath: source.path,
          fileName: 'a.csv',
          saveDialog: dialog.call,
        ),
        throwsA(isA<ExportCanceledException>()),
      );
      expect(dialog.calls, hasLength(1));
    });

    test('无扩展名时使用任意文件类型，不过滤扩展名', () async {
      final source = File(p.join(temp.path, 'source.bin'))
        ..writeAsBytesSync([1, 2, 3]);
      final dialog = _FakeSaveDialog(p.join(temp.path, 'backup'));

      await saveExportAs(
        sourcePath: source.path,
        fileName: 'fenmark_backup',
        saveDialog: dialog.call,
      );

      final call = dialog.calls.single;
      expect(call.type, FileType.any);
      expect(call.allowedExtensions, isNull);
      expect(call.bytes, [1, 2, 3]);
    });

    test('Android 文档树路径只展示保存的文件名', () async {
      final source = File(p.join(temp.path, 'source.db'))
        ..writeAsStringSync('sqlite');
      final dialog = _FakeSaveDialog(
        '/document/primary:Download/fenmark_20261219_0100.db',
      );

      final saved = await saveExportAs(
        sourcePath: source.path,
        fileName: 'fenmark_20261219_0100.db',
        saveDialog: dialog.call,
      );

      expect(saved.location, '你选择的位置');
      expect(saved.path, 'fenmark_20261219_0100.db');
    });

    test('writeWatchlistCsv 复用保存框并输出带 BOM 的 CSV', () async {
      PathProviderPlatform.instance = _FakePathProvider(temp);
      final dialog = _FakeSaveDialog(p.join(temp.path, '自选.csv'));

      final saved = await writeWatchlistCsv(const [
        WatchlistEntry(thscode: '600519.SH', name: '贵州茅台'),
      ], saveDialog: dialog.call);

      expect(saved.path, p.join(temp.path, '自选.csv'));
      final call = dialog.calls.single;
      expect(
        call.fileName,
        matches(RegExp(r'^fenmark_watchlist_\d{8}_\d{4}\.csv$')),
      );
      expect(call.type, FileType.custom);
      expect(call.allowedExtensions, ['csv']);
      expect(call.bytes.take(3), [0xEF, 0xBB, 0xBF]);
      final decoded = utf8.decode(call.bytes);
      expect(decoded.contains('代码,名称,'), isTrue);
      expect(decoded.contains('600519.SH,贵州茅台'), isTrue);
    });
  });
}
