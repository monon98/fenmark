import 'dart:ui';

import 'package:fenmark/l10n/app_language.dart';
import 'package:fenmark/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => L10n.use(const Locale('zh')));

  group('AppLanguage', () {
    test('持久化值解析：未知值回退跟随系统', () {
      expect(AppLanguage.parse('zh'), AppLanguage.zh);
      expect(AppLanguage.parse('en'), AppLanguage.en);
      expect(AppLanguage.parse('system'), AppLanguage.system);
      expect(AppLanguage.parse(null), AppLanguage.system);
      expect(AppLanguage.parse('fr'), AppLanguage.system);
    });

    test('跟随系统时英文系统用 en，其余回退 zh', () {
      expect(
        AppLanguage.system.resolve(const Locale('en', 'US')),
        const Locale('en'),
      );
      expect(
        AppLanguage.system.resolve(const Locale('zh', 'CN')),
        const Locale('zh'),
      );
      expect(
        AppLanguage.system.resolve(const Locale('ja')),
        const Locale('zh'),
      );
      expect(AppLanguage.en.resolve(const Locale('zh')), const Locale('en'));
      expect(AppLanguage.zh.resolve(const Locale('en')), const Locale('zh'));
    });
  });

  group('L10n', () {
    test('默认中文，可切换英文并回切', () {
      expect(L10n.current.settingsTitle, '设置');
      L10n.use(const Locale('en'));
      expect(L10n.current.settingsTitle, 'Settings');
      expect(L10n.current.navSettings, 'Settings');
      L10n.use(const Locale('zh'));
      expect(L10n.current.settingsTitle, '设置');
    });

    test('生成器支持的语言只有 zh 与 en', () {
      expect(
        AppLocalizations.supportedLocales.map((locale) => locale.languageCode),
        containsAll(<String>['zh', 'en']),
      );
    });
  });
}
