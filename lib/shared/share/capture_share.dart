import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import '../../features/settings/data/export_saver.dart';

/// 把指定 [RepaintBoundary] 渲染成 PNG，并弹系统保存框让用户选择保存位置。
///
/// 无系统分享面板（U-19）时的分享替代；导出落点复用 [saveExportAs]。
Future<SavedExport?> saveWidgetScreenshot(
  GlobalKey boundaryKey, {
  required String fileBase,
  ExportSaveDialog? saveDialog,
}) async {
  final boundary = boundaryKey.currentContext?.findRenderObject();
  if (boundary is! RenderRepaintBoundary) {
    return null;
  }
  final image = await boundary.toImage(pixelRatio: 2.0);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  if (byteData == null) {
    return null;
  }
  final tempDir = await getTemporaryDirectory();
  final safeBase = fileBase.replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_');
  final temp = File('${tempDir.path}/$safeBase.png');
  await temp.writeAsBytes(byteData.buffer.asUint8List(), flush: true);
  return saveExportAs(
    sourcePath: temp.path,
    fileName: '$safeBase.png',
    saveDialog: saveDialog,
  );
}
