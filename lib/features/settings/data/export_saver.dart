import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../../../l10n/l10n.dart';

/// 导出文件的最终落点：给用户看的位置描述 + 保存后的路径。
///
/// Android 的 `ACTION_CREATE_DOCUMENT` 返回的是文档树 path（如
/// `/document/primary:Download/xxx.csv`），不是可再次打开的本地路径，
/// 因此展示时只保留文件名；桌面/iOS 返回绝对路径。
class SavedExport {
  const SavedExport({required this.location, this.path});

  /// 展示给用户的位置，如「你选择的位置」。
  final String location;

  /// 保存后的路径；Android 文档路径退化为保存的文件名。
  final String? path;
}

/// 用户取消系统保存框。
class ExportCanceledException implements Exception {
  const ExportCanceledException();

  @override
  String toString() => 'ExportCanceledException';
}

/// 系统保存框：返回用户选择的保存路径，取消时返回 `null`。
typedef ExportSaveDialog = Future<String?> Function({
  String? dialogTitle,
  required String fileName,
  required FileType type,
  List<String>? allowedExtensions,
  required Uint8List bytes,
});

/// 默认实现：Android / iOS 弹系统保存（创建文档）界面，
/// Windows / macOS / Linux 弹原生「另存为」对话框。
Future<String?> systemExportSaveDialog({
  String? dialogTitle,
  required String fileName,
  required FileType type,
  List<String>? allowedExtensions,
  required Uint8List bytes,
}) {
  return FilePicker.saveFile(
    dialogTitle: dialogTitle,
    fileName: fileName,
    type: type,
    allowedExtensions: allowedExtensions,
    bytes: bytes,
  );
}

/// 每次导出让用户选择保存位置，再写入所选文件。
///
/// - Android：`ACTION_CREATE_DOCUMENT`，无需存储权限；
/// - iOS：写入应用文档副本后弹系统导出界面；
/// - Windows / macOS / Linux：原生保存框；Web 不支持。
///
/// 调用前 `sourcePath` 已生成在临时目录。取消保存框抛
/// [ExportCanceledException]，调用方据此静默返回，不提示失败。
Future<SavedExport> saveExportAs({
  required String sourcePath,
  required String fileName,
  ExportSaveDialog? saveDialog,
}) async {
  if (kIsWeb) {
    throw UnsupportedError(L10n.current.settingsExportUnsupported);
  }
  final bytes = await File(sourcePath).readAsBytes();
  final dot = fileName.lastIndexOf('.');
  final extension = dot > 0 && dot < fileName.length - 1
      ? fileName.substring(dot + 1).toLowerCase()
      : '';
  final type = extension.isEmpty ? FileType.any : FileType.custom;
  final allowedExtensions = extension.isEmpty ? null : <String>[extension];
  final selected = await (saveDialog ?? systemExportSaveDialog)(
    dialogTitle: L10n.current.settingsExportDialogTitle,
    fileName: fileName,
    type: type,
    allowedExtensions: allowedExtensions,
    bytes: bytes,
  );
  if (selected == null) {
    throw const ExportCanceledException();
  }
  return SavedExport(
    location: L10n.current.settingsExportChosenLocation,
    path: _displayPath(selected, fileName),
  );
}

String _displayPath(String selected, String fileName) {
  if (selected.startsWith('/document/') || selected.startsWith('/tree/')) {
    return fileName;
  }
  return selected;
}
