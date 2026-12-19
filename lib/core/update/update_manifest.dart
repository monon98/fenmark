import 'dart:convert';

/// 更新清单校验失败（格式、字段、URL 均不合法）。
class UpdateManifestFormatException implements Exception {
  const UpdateManifestFormatException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// GitHub Release 的 `latest.json` 清单。
class UpdateManifest {
  const UpdateManifest({
    required this.schemaVersion,
    required this.version,
    required this.tag,
    required this.build,
    required this.publishedAt,
    required this.notes,
    required this.releaseUrl,
    required this.apks,
  });

  final int schemaVersion;
  final String version;
  final String tag;
  final int build;
  final String publishedAt;
  final String notes;
  final String releaseUrl;
  final List<UpdateApk> apks;

  /// 解析并校验清单；只接受白名单仓库下的 GitHub Release 地址。
  ///
  /// [repository] 形如 `monon98/fenmark`，需与清单 URL 发布仓库一致。
  static UpdateManifest parse(String source, {required String repository}) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException {
      throw const UpdateManifestFormatException('invalid json');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const UpdateManifestFormatException('manifest must be an object');
    }
    final schemaVersion = _int(decoded['schemaVersion'], 'schemaVersion');
    if (schemaVersion != 1) {
      throw UpdateManifestFormatException(
        'unsupported schemaVersion: $schemaVersion',
      );
    }
    final version = _string(decoded['version'], 'version');
    if (!_semver.hasMatch(version)) {
      throw UpdateManifestFormatException('invalid version: $version');
    }
    final tag = _string(decoded['tag'], 'tag');
    if (tag != 'v$version') {
      throw UpdateManifestFormatException('tag does not match version: $tag');
    }
    final build = _int(decoded['build'], 'build');
    if (build < 0) {
      throw const UpdateManifestFormatException('invalid build');
    }
    final publishedAt = _optionalString(decoded['publishedAt'], 'publishedAt');
    final notes = _optionalString(decoded['notes'], 'notes');
    final releaseUrl = _string(decoded['releaseUrl'], 'releaseUrl');
    _validateReleaseUri(
      releaseUrl,
      repository: repository,
      tag: tag,
      kind: _ReleaseUriKind.tag,
      field: 'releaseUrl',
    );
    final rawApks = decoded['apks'];
    if (rawApks is! List || rawApks.isEmpty) {
      throw const UpdateManifestFormatException(
        'apks must be a non-empty list',
      );
    }
    final apks = <UpdateApk>[];
    final seenAbis = <String>{};
    for (final raw in rawApks) {
      if (raw is! Map<String, dynamic>) {
        throw const UpdateManifestFormatException('invalid apk entry');
      }
      final abi = _string(raw['abi'], 'apk.abi');
      if (!supportedApkAbis.contains(abi) || !seenAbis.add(abi)) {
        throw UpdateManifestFormatException('invalid or duplicate abi: $abi');
      }
      final name = _string(raw['name'], 'apk.name');
      if (name.isEmpty || name.contains('/') || name.contains(r'\')) {
        throw UpdateManifestFormatException('invalid apk name: $name');
      }
      final url = _string(raw['url'], 'apk.url');
      _validateReleaseUri(
        url,
        repository: repository,
        tag: tag,
        kind: _ReleaseUriKind.download,
        field: 'apk.url',
        expectedFileName: name,
      );
      final size = _int(raw['size'], 'apk.size');
      if (size <= 0) {
        throw const UpdateManifestFormatException('invalid apk size');
      }
      final sha256 = _string(raw['sha256'], 'apk.sha256');
      if (!_sha256.hasMatch(sha256)) {
        throw const UpdateManifestFormatException('invalid apk sha256');
      }
      apks.add(
        UpdateApk(abi: abi, name: name, url: url, size: size, sha256: sha256),
      );
    }
    return UpdateManifest(
      schemaVersion: schemaVersion,
      version: version,
      tag: tag,
      build: build,
      publishedAt: publishedAt,
      notes: notes,
      releaseUrl: releaseUrl,
      apks: List<UpdateApk>.unmodifiable(apks),
    );
  }

  /// 按设备支持的 ABI 顺序选取第一个可用的 APK；无匹配返回 null。
  UpdateApk? selectApk(List<String> supportedAbis) {
    for (final abi in supportedAbis) {
      for (final apk in apks) {
        if (apk.abi == abi) {
          return apk;
        }
      }
    }
    return null;
  }
}

class UpdateApk {
  const UpdateApk({
    required this.abi,
    required this.name,
    required this.url,
    required this.size,
    required this.sha256,
  });

  final String abi;
  final String name;
  final String url;
  final int size;
  final String sha256;
}

const List<String> updateApkAbiOrder = <String>[
  'arm64-v8a',
  'armeabi-v7a',
  'x86_64',
];

const Set<String> supportedApkAbis = <String>{
  'arm64-v8a',
  'armeabi-v7a',
  'x86_64',
};

final RegExp _semver = RegExp(r'^\d+\.\d+\.\d+$');
final RegExp _sha256 = RegExp(r'^[0-9a-fA-F]{64}$');

enum _ReleaseUriKind { tag, download }

void _validateReleaseUri(
  String value, {
  required String repository,
  required String tag,
  required _ReleaseUriKind kind,
  required String field,
  String? expectedFileName,
}) {
  final uri = Uri.tryParse(value);
  if (uri == null || uri.scheme != 'https' || uri.host != 'github.com') {
    throw UpdateManifestFormatException('$field must be a GitHub https URL');
  }
  final repo = repository.trim().replaceAll(RegExp(r'^/+|/+$'), '');
  final List<String> segments;
  try {
    segments = uri.pathSegments;
  } on FormatException {
    throw UpdateManifestFormatException('$field has an invalid path');
  }
  final repoParts = repo.split('/');
  if (repoParts.length != 2 || repoParts.any((p) => p.isEmpty)) {
    throw const UpdateManifestFormatException('invalid repository');
  }
  if (segments.length < 2 ||
      segments[0] != repoParts[0] ||
      segments[1] != repoParts[1]) {
    throw UpdateManifestFormatException('$field is outside repository $repo');
  }
  final rest = segments.sublist(2);
  if (kind == _ReleaseUriKind.tag) {
    if (rest.length != 3 || rest[0] != 'releases' || rest[1] != 'tag') {
      throw UpdateManifestFormatException('$field must be a release tag URL');
    }
    if (rest[2] != tag) {
      throw UpdateManifestFormatException('$field tag mismatch');
    }
    return;
  }
  if (rest.length != 4 ||
      rest[0] != 'releases' ||
      rest[1] != 'download' ||
      rest[2] != tag) {
    throw UpdateManifestFormatException('$field must be a release asset URL');
  }
  if (expectedFileName != null && rest[3] != expectedFileName) {
    throw UpdateManifestFormatException('$field file name mismatch');
  }
}

String _string(Object? value, String field) {
  if (value is! String || value.isEmpty) {
    throw UpdateManifestFormatException('$field must be a non-empty string');
  }
  return value;
}

String _optionalString(Object? value, String field) {
  if (value == null) return '';
  if (value is! String) {
    throw UpdateManifestFormatException('$field must be a string');
  }
  return value;
}

int _int(Object? value, String field) {
  if (value is int) return value;
  if (value is num && value == value.roundToDouble()) return value.toInt();
  throw UpdateManifestFormatException('$field must be an integer');
}

/// 比较 major.minor.patch；格式不合法时按 0.0.0 处理。
int compareAppVersions(String a, String b) {
  int cmp(String x, String y) => x.compareTo(y);
  final pa = _versionParts(a);
  final pb = _versionParts(b);
  for (var i = 0; i < 3; i++) {
    final r = cmp(pa[i], pb[i]);
    if (r != 0) return r;
  }
  return 0;
}

List<String> _versionParts(String value) {
  final parts = value.split('.');
  if (parts.length != 3 || int.tryParse(parts[0]) == null) {
    return const <String>['0', '0', '0'];
  }
  final nums = <int>[];
  for (final part in parts) {
    final num = int.tryParse(part);
    if (num == null || num < 0) {
      return const <String>['0', '0', '0'];
    }
    nums.add(num);
  }
  return nums.map((n) => n.toString().padLeft(10, '0')).toList();
}
