import 'dart:io';

import 'package:fenmark/core/update/app_version.dart';
import 'package:fenmark/app/navigation_keys.dart';
import 'package:fenmark/features/settings/application/app_update_controller.dart';
import 'package:fenmark/features/settings/presentation/app_update_panel.dart';
import 'package:fenmark/l10n/l10n.dart';
import 'package:fenmark/shared/widgets/app_button.dart';
import 'package:fenmark/app/theme/app_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/update_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    L10n.use(const Locale('zh'));
  });

  tearDown(() {
    L10n.use(const Locale('zh'));
  });

  Future<ProviderContainer> pumpWithUpdate(
    WidgetTester tester, {
    required FakeUpdateService service,
    required FakeAppInstaller installer,
    required Widget home,
    FakeUpdatePrefs? prefs,
  }) async {
    final tempDir = Directory.systemTemp.createTempSync('fenmark_update_ui_');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appVersionProvider.overrideWith(
            (ref) async => const AppVersion(version: '0.1.0', buildNumber: '5'),
          ),
          appUpdateServiceProvider.overrideWithValue(service),
          appInstallerProvider.overrideWithValue(installer),
          updatePrefsProvider.overrideWithValue(prefs ?? FakeUpdatePrefs()),
          updateDownloadDirectoryProvider.overrideWith((ref) async => tempDir),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: home,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    return ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
  }

  testWidgets('非 Android 只展示运行时版本与平台说明', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      await pumpWithUpdate(
        tester,
        service: FakeUpdateService(),
        installer: FakeAppInstaller(),
        home: const Scaffold(
          body: SingleChildScrollView(child: AppUpdateSection()),
        ),
      );
      expect(find.text('0.1.0 (build 5)'), findsOneWidget);
      expect(find.textContaining('应用内更新目前只支持 Android'), findsOneWidget);
      expect(find.text('检查更新'), findsNothing);
      expect(find.text('自动检查更新'), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('Android 设置区块：手动检查 → 发现更新 → 跳过版本', (tester) async {
    final service = FakeUpdateService();
    final installer = FakeAppInstaller();
    final prefs = FakeUpdatePrefs();
    final container = await pumpWithUpdate(
      tester,
      service: service,
      installer: installer,
      prefs: prefs,
      home: const Scaffold(
        body: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: AppUpdateSection(),
        ),
      ),
    );
    expect(find.text('0.1.0 (build 5)'), findsOneWidget);
    expect(find.text('自动检查更新'), findsOneWidget);

    await tester.tap(find.text('检查更新'));
    await tester.pumpAndSettle();
    expect(find.text('发现新版本 v0.2.0'), findsOneWidget);
    expect(find.textContaining('优化使用体验'), findsOneWidget);
    expect(find.text('下载并更新'), findsOneWidget);
    expect(find.text('跳过此版本'), findsOneWidget);

    await tester.tap(find.text('跳过此版本'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(
      container.read(appUpdateControllerProvider).phase,
      AppUpdatePhase.upToDate,
    );
    expect(find.text('已是最新版本'), findsOneWidget);
    expect(find.textContaining('已跳过 v0.2.0'), findsOneWidget);
    expect(prefs.skipped, '0.2.0');
    await tester.pumpAndSettle();
  });

  testWidgets('自动检查开关即时写入更新设置', (tester) async {
    final prefs = FakeUpdatePrefs();
    await pumpWithUpdate(
      tester,
      service: FakeUpdateService(),
      installer: FakeAppInstaller(),
      prefs: prefs,
      home: const Scaffold(
        body: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: AppUpdateSection(),
        ),
      ),
    );
    expect(prefs.autoCheck, isTrue);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(prefs.autoCheck, isFalse);
  });

  testWidgets('启动弹窗：下载 → 校验 → 未知来源权限 → 唤起安装器', (tester) async {
    final service = FakeUpdateService();
    final installer = FakeAppInstaller()..allowed = false;
    final prefs = FakeUpdatePrefs();
    final container = await pumpWithUpdate(
      tester,
      service: service,
      installer: installer,
      prefs: prefs,
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: AppButton(
              '打开更新弹窗',
              onPressed: () => showAppUpdateDialog(context),
            ),
          ),
        ),
      ),
    );
    await container.read(appUpdateControllerProvider.notifier).checkNow();
    await tester.pump();
    await tester.tap(find.text('打开更新弹窗'));
    await tester.pumpAndSettle();
    expect(find.text('发现新版本 v0.2.0'), findsOneWidget);
    expect(find.text('稍后'), findsOneWidget);

    await tester.tap(find.text('下载并更新'));
    await tester.pumpAndSettle();
    expect(find.textContaining('下载完成，校验通过'), findsOneWidget);
    expect(find.text('安装更新'), findsWidgets);
    expect(service.downloadCalls, 1);

    await tester.tap(find.text('安装更新').last);
    await tester.pumpAndSettle();
    expect(find.text('允许安装未知应用'), findsOneWidget);
    expect(find.text('去开启权限'), findsOneWidget);
    expect(installer.openSettingsCalls, 1);
    expect(installer.installCalls, 0);

    installer.allowed = true;
    await tester.tap(find.text('继续安装'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(installer.installCalls, 1);
    expect(find.textContaining('已打开系统安装器'), findsOneWidget);
    expect(find.text('允许安装未知应用'), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('首帧后延迟 3 秒自动检查', (tester) async {
    final service = FakeUpdateService()
      ..manifest = testManifest(version: '0.1.0');
    final installer = FakeAppInstaller();
    final prefs = FakeUpdatePrefs();
    final tempDir = Directory.systemTemp.createTempSync('fenmark_update_ui_');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appVersionProvider.overrideWith(
            (ref) async => const AppVersion(version: '0.1.0', buildNumber: '5'),
          ),
          appUpdateServiceProvider.overrideWithValue(service),
          appInstallerProvider.overrideWithValue(installer),
          updatePrefsProvider.overrideWithValue(prefs),
          updateDownloadDirectoryProvider.overrideWith((ref) async => tempDir),
        ],
        child: MaterialApp(
          home: AppUpdateStartup(child: const Scaffold(body: Text('home'))),
        ),
      ),
    );
    await tester.pump();
    expect(service.fetchCalls, 0);
    await tester.pump(const Duration(seconds: 2));
    expect(service.fetchCalls, 0);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(service.fetchCalls, 1);
  });

  testWidgets('启动发现更新后自动弹出更新弹窗', (tester) async {
    final service = FakeUpdateService();
    final installer = FakeAppInstaller();
    final prefs = FakeUpdatePrefs();
    final navigatorKey = GlobalKey<NavigatorState>();
    final tempDir = Directory.systemTemp.createTempSync('fenmark_update_ui_');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appVersionProvider.overrideWith(
            (ref) async => const AppVersion(version: '0.1.0', buildNumber: '5'),
          ),
          appUpdateServiceProvider.overrideWithValue(service),
          appInstallerProvider.overrideWithValue(installer),
          updatePrefsProvider.overrideWithValue(prefs),
          updateDownloadDirectoryProvider.overrideWith((ref) async => tempDir),
          rootNavigatorKeyProvider.overrideWithValue(navigatorKey),
        ],
        child: MaterialApp(
          navigatorKey: navigatorKey,
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const AppUpdateStartup(child: Scaffold(body: Text('home'))),
        ),
      ),
    );
    await tester.pump();
    expect(service.fetchCalls, 0);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(service.fetchCalls, 1);
    expect(find.text('发现新版本 v0.2.0'), findsOneWidget);
    expect(find.text('下载并更新'), findsOneWidget);
  });
}
