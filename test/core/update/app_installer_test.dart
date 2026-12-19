import 'package:fenmark/core/update/app_installer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.monon98.fenmark/updater');
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  void mock(Future<Object?> Function(MethodCall call) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) {
          calls.add(call);
          return handler(call);
        });
  }

  test('读取 ABI、权限状态与安装设置入口', () async {
    mock((call) async {
      switch (call.method) {
        case 'getSupportedAbis':
          return <String>['arm64-v8a', 'armeabi-v7a'];
        case 'canRequestPackageInstalls':
          return true;
        case 'openInstallPermissionSettings':
          return true;
        default:
          return null;
      }
    });
    const installer = AndroidAppInstaller();
    expect(await installer.supportedAbis(), ['arm64-v8a', 'armeabi-v7a']);
    expect(await installer.canRequestPackageInstalls(), isTrue);
    expect(await installer.openInstallPermissionSettings(), isTrue);
    expect(calls.map((c) => c.method), [
      'getSupportedAbis',
      'canRequestPackageInstalls',
      'openInstallPermissionSettings',
    ]);
  });

  test('verifyAndInstall 传递校验参数，原生错误映射为 AppInstallException', () async {
    mock((call) async {
      if (call.method == 'verifyAndInstall') {
        final args = call.arguments as Map<Object?, Object?>;
        if (args['apkPath'] == '/fail') {
          throw PlatformException(
            code: 'SIGNATURE_MISMATCH',
            message: 'signer differs',
          );
        }
        return args['expectedVersion'] == '0.2.0';
      }
      return null;
    });
    const installer = AndroidAppInstaller();
    expect(
      await installer.verifyAndInstall(
        apkPath: '/cache/update.apk',
        expectedSha256: 'abc',
        expectedPackage: 'com.monon98.fenmark.fenmark',
        expectedVersion: '0.2.0',
      ),
      isTrue,
    );
    final args = calls.last.arguments as Map<Object?, Object?>;
    expect(args['apkPath'], '/cache/update.apk');
    expect(args['expectedSha256'], 'abc');
    expect(args['expectedPackage'], 'com.monon98.fenmark.fenmark');
    await expectLater(
      installer.verifyAndInstall(
        apkPath: '/fail',
        expectedSha256: 'abc',
        expectedPackage: 'com.monon98.fenmark.fenmark',
        expectedVersion: '0.2.0',
      ),
      throwsA(
        isA<AppInstallException>().having(
          (e) => e.code,
          'code',
          'SIGNATURE_MISMATCH',
        ),
      ),
    );
  });

  test('未注册通道映射为 UNAVAILABLE', () async {
    const installer = AndroidAppInstaller();
    await expectLater(
      installer.verifyAndInstall(
        apkPath: '/cache/update.apk',
        expectedSha256: 'abc',
        expectedPackage: 'com.monon98.fenmark.fenmark',
        expectedVersion: '0.2.0',
      ),
      throwsA(
        isA<AppInstallException>().having((e) => e.code, 'code', 'UNAVAILABLE'),
      ),
    );
  });
}
