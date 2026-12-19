import 'package:dio/dio.dart';
import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/core/data/watchlist_repository.dart';
import 'package:fenmark/core/di/providers.dart';
import 'package:fenmark/core/error/app_error.dart';
import 'package:fenmark/core/models/instrument.dart';
import 'package:fenmark/core/network/hithink_client.dart';
import 'package:fenmark/core/storage/app_database.dart';
import 'package:fenmark/features/settings/application/app_language_controller.dart';
import 'package:fenmark/features/settings/application/cache_stats_provider.dart';
import 'package:fenmark/features/settings/application/color_prefs.dart';
import 'package:fenmark/features/settings/application/instrument_index_controller.dart';
import 'package:fenmark/features/settings/application/refresh_prefs.dart';
import 'package:fenmark/features/settings/application/theme_accent_controller.dart';
import 'package:fenmark/features/settings/application/theme_mode_controller.dart';
import 'package:fenmark/features/settings/application/throttle_prefs.dart';
import 'package:fenmark/features/settings/presentation/settings_page.dart';
import 'package:fenmark/features/watchlist/application/watchlist_providers.dart';
import 'package:fenmark/l10n/app_language.dart';
import 'package:fenmark/l10n/l10n.dart';
import 'package:fenmark/shared/tokens/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/text_scale.dart';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// 固定索引状态，避免 widget 测试里触发目录构建或网络请求。
class _FakeIndexController extends InstrumentIndexController {
  _FakeIndexController(this.initial);

  final InstrumentIndexState initial;

  @override
  Future<InstrumentIndexState> build() async => initial;

  @override
  Future<void> setEnabled(bool value) async {}

  @override
  Future<void> buildIndex() async {}
}

/// 用内存态替代数据库/安全存储，避免 widget 测试依赖真实异步 IO。
class _FakeApiToken extends ApiTokenController {
  @override
  Future<String?> build() async => 'sk_test_12345678';

  @override
  Future<void> save(String token) async {
    state = AsyncData(token.trim());
  }

  @override
  Future<void> clear() async {
    state = const AsyncData(null);
  }
}

class _RateLimitedProbeClient extends HithinkFinanceClient {
  _RateLimitedProbeClient() : super(dio: Dio());

  @override
  Future<List<Instrument>> searchTickers(
    String keyword, {
    int limit = 10,
    List<String>? assetTypes,
    String? exchange,
  }) async {
    throw const AppException(RateLimitError(dailyLimited: true));
  }
}

class _FakeThemeMode extends ThemeModeController {
  @override
  Future<ThemeMode> build() async => ThemeMode.system;

  @override
  Future<void> setMode(ThemeMode mode) async {}
}

class _FakeThemeAccent extends ThemeAccentController {
  @override
  Future<AppAccent> build() async => AppAccent.blue;

  @override
  Future<void> setAccent(AppAccent accent) async {
    state = AsyncData(accent);
  }
}

class _FakeRiseFall extends RiseFallInvertedController {
  @override
  Future<bool> build() async => false;

  @override
  Future<void> setInverted(bool value) async {}
}

class _FakeWifiOnly extends WifiOnlyRefreshController {
  @override
  Future<bool> build() async => false;

  @override
  Future<void> setEnabled(bool value) async {}
}

class _FakeThrottle extends ThrottleModeController {
  @override
  Future<bool> build() async => false;

  @override
  Future<void> setEnabled(bool value) async {}
}

class _FakeWatchlist extends WatchlistController {
  @override
  Future<List<WatchlistEntry>> build() async => const <WatchlistEntry>[];
}

class _FakeAppLanguage extends AppLanguageController {
  _FakeAppLanguage([this.initial = AppLanguage.system]);

  final AppLanguage initial;

  @override
  Future<AppLanguage> build() async => initial;

  @override
  Future<void> setLanguage(AppLanguage language) async {
    state = AsyncData(language);
  }
}

/// 模拟应用根：跟随 appLanguageProvider 切换 locale 并刷新当前页。
class _SettingsHost extends ConsumerWidget {
  const _SettingsHost({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language =
        ref.watch(appLanguageProvider).valueOrNull ?? AppLanguage.system;
    final locale = language.resolve(const Locale('zh'));
    L10n.use(locale);
    return MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: theme,
      home: const SettingsPage(),
    );
  }
}

void main() {
  sqfliteFfiInit();

  Future<ProviderContainer> pumpSettings(
    WidgetTester tester, {
    Size size = const Size(1236, 2748),
    double dpr = 3.0,
    bool settle = true,
    AppLanguage initialLanguage = AppLanguage.system,
    InstrumentIndexState index = const InstrumentIndexState(
      enabled: true,
      builtAtMs: 1734000000000,
      count: 79072,
    ),
    HithinkFinanceClient? client,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = dpr;
    addTearDown(tester.view.reset);
    final db = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          apiTokenControllerProvider.overrideWith(_FakeApiToken.new),
          themeModeProvider.overrideWith(_FakeThemeMode.new),
          appLanguageProvider.overrideWith(
            () => _FakeAppLanguage(initialLanguage),
          ),
          themeAccentProvider.overrideWith(_FakeThemeAccent.new),
          riseFallInvertedProvider.overrideWith(_FakeRiseFall.new),
          wifiOnlyRefreshProvider.overrideWith(_FakeWifiOnly.new),
          throttleModeProvider.overrideWith(_FakeThrottle.new),
          watchlistControllerProvider.overrideWith(_FakeWatchlist.new),
          cacheStatsProvider.overrideWith(
            (ref) => (
              quoteCount: 3,
              barCount: 5,
              updatedAt: null,
              dbBytes: 2 * 1024 * 1024,
            ),
          ),
          instrumentIndexProvider.overrideWith(
            () => _FakeIndexController(index),
          ),
          if (client != null) hithinkClientProvider.overrideWithValue(client),
        ],
        child: _SettingsHost(theme: AppTheme.dark()),
      ),
    );
    await tester.pump();
    if (settle) {
      await tester.pumpAndSettle();
    }
    return ProviderScope.containerOf(tester.element(find.byType(SettingsPage)));
  }

  testWidgets('窄屏（360dp）长列表不溢出，区块标题 18 号', (tester) async {
    await pumpSettings(tester, size: const Size(1080, 2340));
    expect(tester.takeException(), isNull);
    final title = tester.widget<Text>(find.text('账户与连接'));
    expect(title.style?.fontSize, 18);
  });

  testWidgets('英文 320dp × 1.3 倍字号长列表滚动到底不溢出', (tester) async {
    useTextScale13(tester);
    addTearDown(() => L10n.use(const Locale('zh')));
    await pumpSettings(
      tester,
      initialLanguage: AppLanguage.en,
      size: const Size(960, 9000),
      dpr: 3.0,
    );
    expect(find.text('Settings'), findsWidgets);
    for (final title in const [
      'Account & connection',
      'Display & appearance',
      'Network & refresh',
      'Local cache',
      'Full local thscode index',
      'Data management',
      'Software Update',
      'Clear & reset',
      'About',
    ]) {
      await tester.scrollUntilVisible(find.text(title), 200);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: title);
    }
  });

  testWidgets('九个区块按顺序排列', (tester) async {
    await pumpSettings(tester, size: const Size(800, 3600), dpr: 1.0);
    const titles = <String>[
      '账户与连接',
      '显示与外观',
      '网络与刷新',
      '本地缓存',
      '本地全量 thscode 索引',
      '数据管理',
      '软件更新',
      '清空与重置',
      '关于',
    ];
    final topYs = <double>[];
    for (final title in titles) {
      final finder = find.text(title);
      expect(finder, findsOneWidget, reason: '应找到区块「$title」');
      topYs.add(tester.getTopLeft(finder).dy);
    }
    for (var i = 1; i < topYs.length; i++) {
      expect(
        topYs[i],
        greaterThan(topYs[i - 1]),
        reason: '「${titles[i]}」应排在「${titles[i - 1]}」之后',
      );
    }
  });

  testWidgets('主题色改为弹窗选择，选中后立即生效', (tester) async {
    final container = await pumpSettings(tester);
    expect(container.read(themeAccentProvider).valueOrNull, AppAccent.blue);
    final field = find.text('主题色');
    await tester.scrollUntilVisible(field, 200);
    await tester.pumpAndSettle();
    await tester.tap(field);
    await tester.pumpAndSettle();
    final option = find.text('深海青');
    expect(find.byType(Dialog), findsOneWidget);
    expect(option, findsOneWidget);
    await tester.tap(option);
    await tester.pumpAndSettle();
    expect(container.read(themeAccentProvider).valueOrNull, AppAccent.teal);
  });

  testWidgets('关于：开发者信息默认折叠，点击展开/收起', (tester) async {
    await pumpSettings(tester);
    final toggle = find.text('开发者信息与缓存口径');
    await tester.scrollUntilVisible(toggle, 200);
    await tester.pumpAndSettle();
    expect(find.text('接口地址'), findsNothing);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text('接口地址'), findsOneWidget);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text('接口地址'), findsNothing);
  });

  testWidgets('缓存卡展示数据库占用；Key 回显掩码', (tester) async {
    await pumpSettings(tester);
    expect(find.text('sk_****5678'), findsOneWidget);
    final size = find.text('2.0 MB');
    await tester.scrollUntilVisible(size, 200);
    await tester.pumpAndSettle();
    expect(size, findsOneWidget);
  });

  testWidgets('数据管理提供自选与数据库的导入、导出入口', (tester) async {
    await pumpSettings(tester, size: const Size(800, 3600), dpr: 1.0);
    for (final label in const <String>['导出 CSV', '导入 CSV', '导出数据库', '导入数据库']) {
      final button = find.text(label);
      await tester.scrollUntilVisible(button, 200);
      expect(button, findsOneWidget, reason: '应显示「$label」入口');
    }
  });

  testWidgets('索引构建中显示线性进度条', (tester) async {
    await pumpSettings(
      tester,
      settle: false,
      index: const InstrumentIndexState(
        enabled: true,
        building: true,
        progress: 0.42,
        count: 1200,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final status = find.text('构建中 42% · 1200 条');
    await tester.scrollUntilVisible(status, 200);
    await tester.pump(const Duration(milliseconds: 200));
    expect(status, findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('构建中…'), findsOneWidget);
  });
  testWidgets('大字体（1.3×）设置页窄屏不溢出', (tester) async {
    useTextScale13(tester);
    await pumpSettings(tester, size: const Size(1080, 3600), dpr: 3.0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('切换语言为 English 后设置页文案即时更新', (tester) async {
    final container = await pumpSettings(
      tester,
      size: const Size(800, 3600),
      dpr: 1.0,
    );
    final currentLanguage = find.text('应用语言');
    await tester.scrollUntilVisible(currentLanguage, 200);
    await tester.tap(currentLanguage);
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(container.read(appLanguageProvider).valueOrNull, AppLanguage.en);
    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Display & appearance'), findsOneWidget);
    expect(find.text('显示与外观'), findsNothing);
  });

  testWidgets('更换 API Key 后清掉旧 Key 的 429 连接测试结果', (tester) async {
    final container = await pumpSettings(
      tester,
      client: _RateLimitedProbeClient(),
    );
    await tester.tap(find.text('测试连接'));
    await tester.pumpAndSettle();
    expect(find.text('今日请求额度已用完，请明日再试'), findsOneWidget);

    await container
        .read(apiTokenControllerProvider.notifier)
        .save('sk_new_key_9999');
    await tester.pumpAndSettle();
    expect(find.text('今日请求额度已用完，请明日再试'), findsNothing);
    expect(find.text('sk_****9999'), findsOneWidget);
  });
}
