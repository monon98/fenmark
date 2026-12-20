import 'dart:io';
import 'dart:typed_data';

import 'package:fenmark/shared/share/capture_share.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _FakePathProvider extends PathProviderPlatform {
  _FakePathProvider({required this.temp});

  final Directory temp;

  @override
  Future<String?> getTemporaryPath() async => temp.path;
}

class _FakeSaveDialog {
  _FakeSaveDialog(this.selectedPath);

  final String? selectedPath;
  int calls = 0;
  Uint8List? bytes;

  Future<String?> call({
    String? dialogTitle,
    required String fileName,
    required FileType type,
    List<String>? allowedExtensions,
    required Uint8List bytes,
  }) async {
    calls++;
    this.bytes = bytes;
    return selectedPath;
  }
}

/// PNG 的 IHDR 紧跟在固定 8 字节签名与 8 字节块头之后。
({int width, int height}) _pngSize(Uint8List bytes) {
  int readUint32(int offset) =>
      (bytes[offset] << 24) |
      (bytes[offset + 1] << 16) |
      (bytes[offset + 2] << 8) |
      bytes[offset + 3];
  return (width: readUint32(16), height: readUint32(20));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;
  late Directory temp;

  setUp(() {
    root = Directory.systemTemp.createTempSync('fenmark_capture_');
    temp = Directory(p.join(root.path, 'temp'))..createSync();
    PathProviderPlatform.instance = _FakePathProvider(temp: temp);
  });

  tearDown(() {
    if (root.existsSync()) {
      try {
        root.deleteSync(recursive: true);
      } on FileSystemException {
        // Windows 上偶发文件句柄未释放，忽略临时目录清理失败。
      }
    }
  });

  testWidgets('长截图：固定头与滚动正文按完整高度纵向拼接', (tester) async {
    final headerKey = GlobalKey();
    final bodyKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              RepaintBoundary(
                key: headerKey,
                child: const ColoredBox(
                  color: Color(0xFFFF0000),
                  child: SizedBox(width: 200, height: 120),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: RepaintBoundary(
                    key: bodyKey,
                    child: const ColoredBox(
                      color: Color(0xFF0000FF),
                      child: SizedBox(width: 200, height: 3000),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final dialog = _FakeSaveDialog(
      p.join(root.path, 'picked', 'fenmark_long.png'),
    );
    final saved = await tester.runAsync(
      () => saveLongWidgetScreenshot(
        [headerKey, bodyKey],
        fileBase: 'fenmark_long',
        saveDialog: dialog.call,
      ),
    );

    expect(saved, isNotNull);
    expect(dialog.calls, 1);
    final size = _pngSize(dialog.bytes!);
    // 视口只有 600 高，正文仍以完整的 3000 逻辑像素参与拼接，默认 2 倍。
    expect(size.width, 400);
    expect(size.height, (120 + 3000) * 2);
  });

  testWidgets('长截图：单块超长内容自动降低倍率，单边不超过像素上限', (tester) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: RepaintBoundary(
              key: key,
              child: const ColoredBox(
                color: Color(0xFF00AA00),
                child: SizedBox(width: 100, height: 7000),
              ),
            ),
          ),
        ),
      ),
    );
    final dialog = _FakeSaveDialog(
      p.join(root.path, 'picked', 'fenmark_tall.png'),
    );
    final saved = await tester.runAsync(
      () => saveLongWidgetScreenshot(
        [key],
        fileBase: 'fenmark_tall',
        saveDialog: dialog.call,
        maxDimension: 12000,
      ),
    );

    expect(saved, isNotNull);
    final size = _pngSize(dialog.bytes!);
    expect(size.height, 12000);
    expect(size.width, lessThan(200));
  });

  testWidgets('长截图：边界未挂载时返回空且不弹保存框', (tester) async {
    final dialog = _FakeSaveDialog(p.join(root.path, 'unused.png'));
    final saved = await tester.runAsync(
      () => saveLongWidgetScreenshot(
        [GlobalKey()],
        fileBase: 'fenmark_missing',
        saveDialog: dialog.call,
      ),
    );

    expect(saved, isNull);
    expect(dialog.calls, 0);
  });
}
