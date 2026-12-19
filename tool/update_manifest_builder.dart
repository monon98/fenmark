import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// 生成更新清单时的输入/产物错误。
class UpdateManifestBuildException implements Exception {
  const UpdateManifestBuildException(this.message);

  final String message;

  @override
  String toString() => message;
}

const List<String> _abiOrder = <String>['arm64-v8a', 'armeabi-v7a', 'x86_64'];

final RegExp _semver = RegExp(r'^\d+\.\d+\.\d+$');

/// 读取 CHANGELOG 的 `[version]` 章节并转成纯文本。
String extractReleaseNotes(String changelog, String version) {
  final escaped = RegExp.escape(version);
  final heading = RegExp('^## \\[$escaped\\][^\\n]*\$', multiLine: true);
  final match = heading.firstMatch(changelog);
  if (match == null) {
    throw UpdateManifestBuildException('CHANGELOG 缺少 [$version] 章节，无法生成更新说明');
  }
  final rest = changelog.substring(match.end);
  final next = RegExp(r'^## \[', multiLine: true).firstMatch(rest);
  final body = next == null ? rest : rest.substring(0, next.start);
  final notes = plainTextNotes(body);
  if (notes.isEmpty) {
    throw UpdateManifestBuildException('CHANGELOG [$version] 章节为空');
  }
  return notes;
}

/// 轻量 markdown → 纯文本；App 内用 Text 展示，不渲染 HTML/Markdown。
String plainTextNotes(String markdown) {
  final out = <String>[];
  for (final rawLine in markdown.replaceAll('\r\n', '\n').split('\n')) {
    var line = rawLine.trimRight();
    final trimmed = line.trimLeft();
    if (trimmed.startsWith('### ')) {
      line = trimmed.substring(4).trim();
    } else if (trimmed.startsWith('#### ')) {
      line = trimmed.substring(5).trim();
    } else if (trimmed.startsWith('- ')) {
      line = '• ${trimmed.substring(2).trim()}';
    } else if (trimmed.startsWith('* ')) {
      line = '• ${trimmed.substring(2).trim()}';
    } else {
      line = trimmed;
    }
    line = line.replaceAllMapped(
      RegExp(r'\[([^\]]+)\]\([^)]+\)'),
      (m) => m.group(1) ?? '',
    );
    line = line.replaceAll('**', '').replaceAll('`', '');
    out.add(line);
  }
  var text = out.join('\n');
  text = text.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  return text;
}

Future<String> buildUpdateManifestJson({
  required String version,
  required String tag,
  required int build,
  required String repository,
  required Directory distDir,
  required String changelog,
  DateTime? publishedAt,
}) async {
  if (!_semver.hasMatch(version)) {
    throw UpdateManifestBuildException('version 必须为 x.y.z：$version');
  }
  if (tag != 'v$version') {
    throw UpdateManifestBuildException('tag $tag 与 version 不匹配');
  }
  if (build < 0) {
    throw const UpdateManifestBuildException('build 必须为非负整数');
  }
  final repoParts = repository.split('/');
  if (repoParts.length != 2 ||
      repoParts.any((part) => part.isEmpty) ||
      repoParts.any((part) => part.contains(RegExp(r'[^A-Za-z0-9_.-]')))) {
    throw UpdateManifestBuildException('repository 必须为 owner/repo：$repository');
  }
  final notes = extractReleaseNotes(changelog, version);
  final apks = <Map<String, Object?>>[];
  for (final abi in _abiOrder) {
    final fileName = 'Fenmark_${version}_app-$abi-release.apk';
    final file = File('${distDir.path}${Platform.pathSeparator}$fileName');
    if (!await file.exists()) {
      throw UpdateManifestBuildException('缺少 APK：${file.path}（需先构建全部 ABI）');
    }
    final size = await file.length();
    if (size <= 0) {
      throw UpdateManifestBuildException('APK 为空：${file.path}');
    }
    final digest = await sha256.bind(file.openRead()).first;
    final encodedName = Uri.encodeComponent(fileName);
    apks.add(<String, Object?>{
      'abi': abi,
      'name': fileName,
      'url':
          'https://github.com/$repository/releases/download/'
          '${Uri.encodeComponent(tag)}/$encodedName',
      'size': size,
      'sha256': digest.toString(),
    });
  }
  final encodedTag = Uri.encodeComponent(tag);
  final manifest = <String, Object?>{
    'schemaVersion': 1,
    'version': version,
    'tag': tag,
    'build': build,
    'publishedAt': (publishedAt ?? DateTime.now().toUtc()).toIso8601String(),
    'notes': notes,
    'releaseUrl': 'https://github.com/$repository/releases/tag/$encodedTag',
    'apks': apks,
  };
  return '${const JsonEncoder.withIndent('  ').convert(manifest)}\n';
}
