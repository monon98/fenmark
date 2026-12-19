import 'dart:io';

import 'update_manifest_builder.dart';

const String _usage = '''
用法:
  dart run tool/gen_update_manifest.dart \\
    --version 0.1.1 --tag v0.1.1 --build 12 \\
    --dist dist/release --changelog CHANGELOG.md \\
    --output dist/release/latest.json [--repository monon98/fenmark] \\
    [--published-at 2026-12-18T00:00:00Z]
''';

Future<void> main(List<String> args) async {
  try {
    final options = _parseArgs(args);
    if (options.containsKey('help')) {
      stdout.writeln(_usage);
      return;
    }
    String required(String name) {
      final value = options[name];
      if (value == null || value.isEmpty) {
        throw UpdateManifestBuildException('缺少参数 --$name');
      }
      return value;
    }

    final version = required('version');
    final tag = required('tag');
    final build = int.tryParse(required('build'));
    if (build == null) {
      throw const UpdateManifestBuildException('--build 必须为整数');
    }
    final changelog = await File(required('changelog')).readAsString();
    final publishedAtRaw = options['published-at'];
    final publishedAt = publishedAtRaw == null
        ? null
        : DateTime.tryParse(publishedAtRaw)?.toUtc();
    if (publishedAtRaw != null && publishedAt == null) {
      throw UpdateManifestBuildException(
        '--published-at 不是合法时间：$publishedAtRaw',
      );
    }
    final json = await buildUpdateManifestJson(
      version: version,
      tag: tag,
      build: build,
      repository: options['repository'] ?? 'monon98/fenmark',
      distDir: Directory(required('dist')),
      changelog: changelog,
      publishedAt: publishedAt,
    );
    final output = File(required('output'));
    await output.parent.create(recursive: true);
    await output.writeAsString(json);
    stdout.writeln('已生成更新清单：${output.path}（v$version，+$build）');
  } on UpdateManifestBuildException catch (error) {
    stderr.writeln('生成失败：${error.message}');
    exitCode = 1;
  } on Object catch (error) {
    stderr.writeln('生成失败：$error');
    exitCode = 1;
  }
}

Map<String, String> _parseArgs(List<String> args) {
  final result = <String, String>{};
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--help' || arg == '-h') {
      result['help'] = 'true';
      continue;
    }
    if (!arg.startsWith('--')) {
      throw UpdateManifestBuildException('未知参数：$arg');
    }
    final eq = arg.indexOf('=');
    if (eq > 0) {
      result[arg.substring(2, eq)] = arg.substring(eq + 1);
      continue;
    }
    if (i + 1 >= args.length) {
      throw UpdateManifestBuildException('参数 $arg 缺少取值');
    }
    result[arg.substring(2)] = args[++i];
  }
  return result;
}
