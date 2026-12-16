import 'dart:io';

import 'package:fenmark/shared/share/capture_share.dart';
import 'package:fenmark/shared/share/share_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _FakePathProvider extends PathProviderPlatform {
  _FakePathProvider({required this.temp, required this.downloads});

  final Directory temp;
  final Directory downloads;

  @override
  Future<String?> getTemporaryPath() async => temp.path;

  @override
  Future<String?> getDownloadsPath() async => downloads.path;

  @override
  Future<String?> getApplicationDocumentsPath() async => downloads.path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;
  late Directory temp;
  late Directory downloads;

  setUp(() {
    root = Directory.systemTemp.createTempSync('fenmark_share_');
    temp = Directory(p.join(root.path, 'temp'))..createSync();
    downloads = Directory(p.join(root.path, 'downloads'))..createSync();
    PathProviderPlatform.instance = _FakePathProvider(
      temp: temp,
      downloads: downloads,
    );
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

  List<String> mockClipboard() {
    final copied = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<Object?, Object?>;
            copied.add(args['text'] as String? ?? '');
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    return copied;
  }

  Widget page({
    required GlobalKey shotKey,
    required String summary,
    Future<dynamic> Function()? onSaveScreenshot,
  }) => MaterialApp(
    home: Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: '打开分享',
            icon: const Icon(Icons.share_rounded),
            onPressed: () {
              showShareSheet(
                context: shotKey.currentContext!,
                summary: summary,
                label: '行情摘要',
                onSaveScreenshot: onSaveScreenshot == null
                    ? null
                    : () async => await onSaveScreenshot(),
              );
            },
          ),
        ],
      ),
      body: RepaintBoundary(
        key: shotKey,
        child: const SizedBox(
          width: 240,
          height: 160,
          child: ColoredBox(color: Color(0xFF1565C0)),
        ),
      ),
    ),
  );

  testWidgets('分享弹层：复制摘要写入剪贴板并提示', (tester) async {
    final copied = mockClipboard();
    final key = GlobalKey();
    await tester.pumpWidget(
      page(shotKey: key, summary: '股票｜贵州茅台（600519.SH）\n最新 1,500.50'),
    );
    await tester.tap(find.byTooltip('打开分享'));
    await tester.pumpAndSettle();
    expect(find.text('分享'), findsOneWidget);
    expect(find.text('复制行情摘要'), findsOneWidget);
    expect(find.text('保存截图到「下载」'), findsNothing);

    await tester.tap(find.text('复制行情摘要'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(copied, ['股票｜贵州茅台（600519.SH）\n最新 1,500.50']);
    expect(find.text('已复制行情摘要，可粘贴分享'), findsOneWidget);
  });

  testWidgets('分享弹层：保存截图写入下载目录并提示', (tester) async {
    mockClipboard();
    final key = GlobalKey();
    await tester.pumpWidget(
      page(
        shotKey: key,
        summary: '摘要',
        onSaveScreenshot: () =>
            saveWidgetScreenshot(key, fileBase: 'fenmark_shot'),
      ),
    );
    await tester.tap(find.byTooltip('打开分享'));
    await tester.pumpAndSettle();
    expect(find.text('保存截图到「下载」'), findsOneWidget);
    await tester.tap(find.text('保存截图到「下载」'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 15 && downloads.listSync().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 100));
    final files = downloads.listSync().whereType<File>().toList();
    expect(files, isNotEmpty);
    expect(files.first.path, endsWith('fenmark_shot.png'));
    expect(files.first.readAsBytesSync().take(4), [0x89, 0x50, 0x4E, 0x47]);
    // 全量并发跑测试时保存回调可能稍晚于落盘，轮询等待轻提示出现。
    for (
      var i = 0;
      i < 20 && find.textContaining('截图已保存到').evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump();
    expect(find.textContaining('截图已保存到'), findsOneWidget);
  });
}
