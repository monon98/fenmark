import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n.dart';

/// 用户通过系统文件选择器选中的导入文件。
class PickedImportFile {
  const PickedImportFile({required this.path, required this.name});

  final String path;
  final String name;
}

/// 选择要导入的文件；用户取消时返回 `null`。
typedef PickImportFile = Future<PickedImportFile?> Function(
  List<String> extensions,
);

/// 默认实现：调用系统文件选择器（Android / iOS / 桌面）。
Future<PickedImportFile?> pickImportFile(List<String> extensions) async {
  if (kIsWeb) {
    throw UnsupportedError(L10n.current.settingsImportUnsupported);
  }
  final result = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: extensions,
    allowMultiple: false,
  );
  final file = result?.files.single;
  if (file == null) {
    return null;
  }
  final path = file.path;
  if (path == null) {
    throw UnsupportedError(L10n.current.settingsImportNoLocalPath);
  }
  return PickedImportFile(path: path, name: file.name);
}

/// 文件选择器入口，测试可覆盖为返回临时文件路径的假实现。
final importFilePickerProvider = Provider<PickImportFile>(
  (ref) => pickImportFile,
);
