import 'package:fin_pulse/features/news/data/news_tab_prefs.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NewsTabPrefs.parse', () {
    test('空值回到默认栏目 1', () {
      expect(NewsTabPrefs.parse(null), 1);
      expect(NewsTabPrefs.parse(''), 1);
      expect(NewsTabPrefs.parse('   '), 1);
    });

    test('flash 映射为 0（快讯）', () {
      expect(NewsTabPrefs.parse('flash'), 0);
    });

    test('旧版单栏目值升级为热门话题', () {
      for (var i = 1; i <= 9; i++) {
        expect(NewsTabPrefs.parse('$i'), 1);
      }
      expect(NewsTabPrefs.parse('hot'), 1);
    });

    test('越界/非法值回到默认栏目', () {
      expect(NewsTabPrefs.parse('0'), 1);
      expect(NewsTabPrefs.parse('10'), 1);
      expect(NewsTabPrefs.parse('abc'), 1);
      expect(NewsTabPrefs.parse('-1'), 1);
    });
  });
}
