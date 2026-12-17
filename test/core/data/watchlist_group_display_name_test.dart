import 'dart:ui';

import 'package:fenmark/core/data/watchlist_repository.dart';
import 'package:fenmark/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => L10n.use(const Locale('zh')));

  test('内置分组名按当前语言展示，用户自定义名称保持不变', () {
    expect(watchlistGroupDisplayName('自选'), '自选');
    expect(watchlistGroupDisplayName('指数'), '指数');
    expect(watchlistGroupDisplayName('基金'), '基金');
    expect(watchlistGroupDisplayName('A 股'), 'A 股');

    L10n.use(const Locale('en'));
    expect(watchlistGroupDisplayName('自选'), 'Watchlist');
    expect(watchlistGroupDisplayName('指数'), 'Index');
    expect(watchlistGroupDisplayName('基金'), 'Fund');
    expect(watchlistGroupDisplayName('A 股'), 'A-shares');
    expect(watchlistGroupDisplayName('科技'), '科技');
  });
}
