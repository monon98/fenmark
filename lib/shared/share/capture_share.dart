import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import '../../features/settings/data/export_saver.dart';

/// 普通控件截图的默认像素倍率。
const double _screenshotPixelRatio = 2.0;

/// 长截图单边允许的最大像素数，避免整页渲染超过设备的纹理/内存上限。
const double kLongScreenshotMaxDimension = 12000;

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
  final image = await boundary.toImage(pixelRatio: _screenshotPixelRatio);
  try {
    final bytes = await _encodePng(image);
    if (bytes == null) {
      return null;
    }
    return await _saveScreenshot(
      bytes,
      fileBase: fileBase,
      saveDialog: saveDialog,
    );
  } finally {
    image.dispose();
  }
}

/// 把多个完整边界的图片按顺序纵向拼成一张长图，再交给系统保存框。
///
/// 详情页的固定行情头与可滚动正文是两块独立边界，在同一像素倍率下渲染后
/// 拼接，避免为了截图改变页面原本的吸顶布局。整页只有一块边界时直接输出。
/// 任一关键帧尚未挂载、或无法编码 PNG 时返回 `null`，不产生半张图。
Future<SavedExport?> saveLongWidgetScreenshot(
  List<GlobalKey> boundaryKeys, {
  required String fileBase,
  ExportSaveDialog? saveDialog,
  double maxDimension = kLongScreenshotMaxDimension,
}) async {
  if (boundaryKeys.isEmpty || maxDimension <= 0) {
    return null;
  }
  final boundaries = <RenderRepaintBoundary>[];
  var logicalWidth = 0.0;
  var logicalHeight = 0.0;
  for (final key in boundaryKeys) {
    final boundary = key.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary ||
        boundary.size.isEmpty ||
        !boundary.size.width.isFinite ||
        !boundary.size.height.isFinite) {
      return null;
    }
    boundaries.add(boundary);
    logicalWidth = math.max(logicalWidth, boundary.size.width);
    logicalHeight += boundary.size.height;
  }
  final maxLogicalSide = math.max(logicalWidth, logicalHeight);
  final pixelRatio = math.min(
    _screenshotPixelRatio,
    maxDimension / maxLogicalSide,
  );
  if (pixelRatio <= 0 || !pixelRatio.isFinite) {
    return null;
  }

  final images = <ui.Image>[];
  try {
    for (final boundary in boundaries) {
      images.add(await boundary.toImage(pixelRatio: pixelRatio));
    }
    final merged = images.length == 1
        ? images.single
        : await _composeVertically(images);
    try {
      final bytes = await _encodePng(merged);
      if (bytes == null) {
        return null;
      }
      return await _saveScreenshot(
        bytes,
        fileBase: fileBase,
        saveDialog: saveDialog,
      );
    } finally {
      if (images.length > 1) {
        merged.dispose();
      }
    }
  } finally {
    for (final image in images) {
      image.dispose();
    }
  }
}

Future<Uint8List?> _encodePng(ui.Image image) async {
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  return byteData?.buffer.asUint8List();
}

/// 同一倍率下各块像素取整可能相差 1px，较窄的块水平居中，底色透明。
Future<ui.Image> _composeVertically(List<ui.Image> images) async {
  var width = 0;
  var height = 0;
  for (final image in images) {
    width = math.max(width, image.width);
    height += image.height;
  }
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(
    recorder,
    ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
  );
  final paint = ui.Paint();
  var top = 0.0;
  for (final image in images) {
    final left = (width - image.width) / 2.0;
    canvas.drawImage(image, ui.Offset(left, top), paint);
    top += image.height;
  }
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(width, height);
  } finally {
    picture.dispose();
  }
}

Future<SavedExport?> _saveScreenshot(
  Uint8List bytes, {
  required String fileBase,
  ExportSaveDialog? saveDialog,
}) async {
  final tempDir = await getTemporaryDirectory();
  final safeBase = fileBase.replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_');
  final temp = File('${tempDir.path}/$safeBase.png');
  await temp.writeAsBytes(bytes, flush: true);
  return saveExportAs(
    sourcePath: temp.path,
    fileName: '$safeBase.png',
    saveDialog: saveDialog,
  );
}
