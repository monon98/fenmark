import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../l10n/l10n.dart';

/// 导出文件的最终落点：给用户看的位置描述 + 实际路径。
///
/// Android 通过 MediaStore 写入系统「下载」，返回的是 `content://` URI；
/// 桌面/iOS 是普通文件路径。
class SavedExport {
  const SavedExport({required this.location, this.path});

  /// 展示给用户的位置，如「系统「下载」目录」。
  final String location;

  /// 实际路径：Android 为 content URI，其余平台为绝对路径。
  final String? path;
}

/// 与 MainActivity 约定的导出通道（Android 专用）。
const exportChannel = MethodChannel('com.monon98.fenmark/exports');

/// 把生成好的导出文件搬到「用户可见」的位置。
///
/// - Android：系统「下载」目录（API 29+ MediaStore，旧版本应用外部下载目录）；
/// - Windows / macOS / Linux：系统下载目录，取不到时退回文档目录；
/// - iOS：应用文档目录（Info.plist 已开启 Files App 共享）。
///
/// 调用前 `sourcePath` 已生成在临时目录，函数只负责复制/搬运。
Future<SavedExport> saveExportToUserFolder({
  required String sourcePath,
  required String fileName,
  String mimeType = 'application/octet-stream',
}) async {
  if (kIsWeb) {
    throw UnsupportedError(L10n.current.settingsExportUnsupported);
  }
  if (Platform.isAndroid) {
    try {
      final saved = await exportChannel.invokeMethod<String>('saveDownload', {
        'sourcePath': sourcePath,
        'fileName': fileName,
        'mimeType': mimeType,
      });
      if (saved != null) {
        return SavedExport(
          location: L10n.current.settingsExportDownloadsDir,
          path: saved,
        );
      }
    } on PlatformException catch (error) {
      debugPrint('[export] MediaStore 保存失败，退回应用下载目录: $error');
    } on MissingPluginException catch (error) {
      debugPrint('[export] 导出通道未注册，退回应用下载目录: $error');
    }
  }
  final directory = await _fallbackDirectory();
  final target = await _uniqueTarget(directory, fileName);
  await File(sourcePath).copy(target.path);
  return SavedExport(
    location: Platform.isIOS
        ? L10n.current.settingsExportFilesDir
        : L10n.current.settingsExportDownloadsDir,
    path: target.path,
  );
}

/// 目标目录已有同名文件时追加序号，避免静默覆盖上次导出。
Future<File> _uniqueTarget(Directory directory, String fileName) async {
  final stem = p.basenameWithoutExtension(fileName);
  final extension = p.extension(fileName);
  var candidate = File(p.join(directory.path, fileName));
  var index = 1;
  while (await candidate.exists()) {
    candidate = File(p.join(directory.path, '$stem ($index)$extension'));
    index++;
  }
  return candidate;
}

Future<Directory> _fallbackDirectory() async {
  if (Platform.isIOS) {
    return getApplicationDocumentsDirectory();
  }
  final downloads = await getDownloadsDirectory();
  if (downloads != null) {
    return downloads;
  }
  return getApplicationDocumentsDirectory();
}
