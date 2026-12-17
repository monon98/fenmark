import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/config/market_indices.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/features/market/application/market_controller.dart';
import 'package:fenmark/features/market/data/market_index_prefs.dart';
import 'package:fenmark/features/market/presentation/market_page.dart';
import 'package:fenmark/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 一次性 Widget 截图脚本（不参与默认 `flutter test`）。
///
/// 运行：
///   flutter test tool/screenshots/app_screenshot_test.dart
///
/// 输出：build/screenshots/market-zh-{dark,light}.png
///
/// 说明：Widget 测试默认没有中文字体，脚本会优先读取
/// `FENMARK_SCREENSHOT_FONT`，否则在常见系统字体路径里查找。

class _FakeMarketController extends MarketViewController {
  @override
  Future<MarketView> build() async => _view();
}

class _FixedColumns extends MarketIndexColumns {
  _FixedColumns(this.columns);

  final int columns;

  @override
  Future<int> build() async => columns;
}

MarketView _view() => MarketView(
  asOf: DateTime(2026, 12, 3, 15, 0),
  indices: [
    for (final (i, item) in kMarketIndices.indexed)
      MarketIndex(
        thscode: item.code,
        name: item.name,
        quote: Quote(
          thscode: item.code,
          lastPrice: 3999.99 + i.toDouble(),
          priceChange: 123.45,
          priceChangeRatioPct: 3.21,
        ),
      ),
  ],
);

String? _firstExisting(Iterable<String> paths) {
  for (final path in paths) {
    if (File(path).existsSync()) {
      return path;
    }
  }
  return null;
}

String? _findCjkFont() {
  final fromEnv = Platform.environment['FENMARK_SCREENSHOT_FONT'];
  final candidates = <String>[
    if (fromEnv != null && fromEnv.trim().isNotEmpty) fromEnv.trim(),
    'C:/Windows/Fonts/SourceHanSansCN-Regular.otf',
    'C:/Windows/Fonts/Deng.ttf',
    'C:/Windows/Fonts/msyh.ttc',
    '/System/Library/Fonts/PingFang.ttc',
    '/Library/Fonts/Arial Unicode.ttf',
    '/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc',
    '/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc',
  ];
  return _firstExisting(candidates);
}

/// 从当前 Dart / Flutter 进程向上查找 Flutter SDK 的 MaterialIcons 字体。
String? _findIconFont() {
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 8; i++) {
    for (final name in [
      'material_fonts/materialicons-regular.otf',
      'material_fonts/MaterialIcons-Regular.otf',
    ]) {
      final candidate =
          '${dir.path}${Platform.pathSeparator}bin'
          '${Platform.pathSeparator}cache'
          '${Platform.pathSeparator}artifacts'
          '${Platform.pathSeparator}$name';
      if (File(candidate).existsSync()) {
        return candidate;
      }
    }
    dir = dir.parent;
  }
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot == null || flutterRoot.isEmpty) {
    // flutter test 进程不一定带 FLUTTER_ROOT；从 package_config 里的
    // flutter SDK 包路径反推 SDK 根目录。
    try {
      final config = jsonDecode(
        File('.dart_tool/package_config.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      for (final package in config['packages'] as List<dynamic>? ?? const []) {
        if (package is Map && package['name'] == 'flutter') {
          final rootUri = package['rootUri'] as String?;
          if (rootUri != null && rootUri.startsWith('file://')) {
            // rootUri = <flutter>/packages/flutter
            final flutterDir = Directory(Uri.parse(rootUri).toFilePath());
            final sdkRoot = flutterDir.parent.parent.path;
            return _firstExisting([
              '$sdkRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
              '$sdkRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
            ]);
          }
        }
      }
    } on Object {
      // 下面统一返回 null 并给出明确错误。
    }
    return null;
  }
  return _firstExisting([
    '$flutterRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ]);
}

Future<void> _loadFonts() async {
  final cjkPath = _findCjkFont();
  if (cjkPath == null) {
    throw StateError('未找到中文字体：请设置 FENMARK_SCREENSHOT_FONT 指向 .otf/.ttf 字体文件。');
  }
  final cjkBytes = await File(cjkPath).readAsBytes();
  // 测试环境默认文字走 Roboto；把中文字体注册为 Roboto 可让所有
  // 未显式指定 fontFamily 的页面文字（含按钮、AppBar）正常显示中文。
  final roboto = FontLoader('Roboto')
    ..addFont(Future.value(ByteData.sublistView(cjkBytes)));
  await roboto.load();

  final iconPath = _findIconFont();
  if (iconPath == null) {
    throw StateError('未找到 Flutter 的 MaterialIcons 字体，无法渲染图标。');
  }
  final iconBytes = await File(iconPath).readAsBytes();
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(iconBytes)));
  await icons.load();
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String name,
) async {
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final outputPath = 'build/screenshots/$name.png';
  final written = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3.0);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (data == null) {
      throw StateError('截图编码失败：$name');
    }
    final output = File(outputPath);
    await output.parent.create(recursive: true);
    await output.writeAsBytes(data.buffer.asUint8List(), flush: true);
    return data.lengthInBytes;
  });
  if (written == null) {
    throw StateError('截图写入失败：$name');
  }
  // ignore: avoid_print
  print('screenshot: $outputPath ($written bytes)');
}

Future<void> _pumpMarket(
  WidgetTester tester, {
  required ThemeData theme,
  required GlobalKey boundaryKey,
}) async {
  tester.view.physicalSize = const Size(1170, 2532); // 390×844 @3x
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  L10n.use(const Locale('zh'));
  addTearDown(() => L10n.use(const Locale('zh')));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        marketViewControllerProvider.overrideWith(_FakeMarketController.new),
        marketIndexColumnsProvider.overrideWith(() => _FixedColumns(2)),
      ],
      child: MaterialApp(
        theme: theme.copyWith(
          appBarTheme: theme.appBarTheme.copyWith(
            // AppBar 的 titleTextStyle 在测试里不会自动继承 Roboto 字体。
            titleTextStyle: theme.appBarTheme.titleTextStyle?.copyWith(
              fontFamily: 'Roboto',
            ),
          ),
        ),
        home: RepaintBoundary(key: boundaryKey, child: const MarketPage()),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
  expect(tester.takeException(), isNull);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(_loadFonts);

  testWidgets('生成市场页截图（中文·深色）', (tester) async {
    final boundaryKey = GlobalKey();
    await _pumpMarket(tester, theme: AppTheme.dark(), boundaryKey: boundaryKey);
    await _capture(tester, boundaryKey, 'market-zh-dark');
  });

  testWidgets('生成市场页截图（中文·浅色）', (tester) async {
    final boundaryKey = GlobalKey();
    await _pumpMarket(
      tester,
      theme: AppTheme.light(),
      boundaryKey: boundaryKey,
    );
    await _capture(tester, boundaryKey, 'market-zh-light');
  });
}
