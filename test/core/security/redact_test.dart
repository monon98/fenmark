import 'package:fin_pulse/core/security/redact.dart';
import 'package:flutter_test/flutter_test.dart';

/// 只验证纯函数，不涉及 Widget / IO / secure storage。
void main() {
  group('Redact.apiKey', () {
    test('保留前 3 后 4，中间固定 4 个 *', () {
      // 19 位：前 3 = sk-，后 4 = 5678。
      expect(Redact.apiKey('sk-abcdefgh12345678'), 'sk-****5678');
    });

    test('保存前带空白时先 trim 再掩码', () {
      expect(Redact.apiKey('  sk-abcdefgh12345678  '), 'sk-****5678');
    });

    test('长度不足 8 位时整体返回 ***', () {
      expect(Redact.apiKey('abc123'), '***');
      expect(Redact.apiKey('abcdefg'), '***');
    });

    test('null / 空串 / 纯空白返回空串', () {
      expect(Redact.apiKey(null), '');
      expect(Redact.apiKey(''), '');
      expect(Redact.apiKey('   '), '');
    });
  });

  group('Redact.phone', () {
    test('保留前 3 后 4', () {
      expect(Redact.phone('13812345678'), '138****5678');
    });

    test('过短号码整体掩码，null / 空串返回空串', () {
      expect(Redact.phone('1234567'), '***');
      expect(Redact.phone(null), '');
      expect(Redact.phone(''), '');
    });
  });

  group('Redact.email', () {
    test('本地部分只留首字符 + ***，域名保留', () {
      expect(Redact.email('alice@example.com'), 'a***@example.com');
    });

    test('单字符本地部分同样处理', () {
      expect(Redact.email('a@example.com'), 'a***@example.com');
    });

    test('非法邮箱整体掩码，null / 空串返回空串', () {
      expect(Redact.email('not-an-email'), '***');
      expect(Redact.email('@example.com'), '***');
      expect(Redact.email(null), '');
      expect(Redact.email(''), '');
    });
  });

  group('Redact.text', () {
    test('混合文本中的手机号、邮箱、疑似 Key 全部掩码', () {
      const input =
          '联系 13812345678 或 alice@example.com；备用 Key：'
          'AbCdEf0123456789AbCdEf0123456789。';
      const expected = '联系 138****5678 或 a***@example.com；备用 Key：***。';
      expect(Redact.text(input), expected);
    });

    test('纯字母长串不视为 Key（必须同时含字母和数字）', () {
      const lettersOnly = 'abcdefghijklmnopqrstuvwxyzabcdef'; // 32 位纯字母
      expect(Redact.text(lettersOnly), lettersOnly);
    });

    test('普通数字与普通单词不误伤', () {
      const input = '沪深300 今日上涨 1.25%，成交额 123456789 元。';
      expect(Redact.text(input), input);
    });

    test('空串原样返回，重复调用保持幂等', () {
      expect(Redact.text(''), '');
      const input = '手机 13812345678，邮箱 alice@example.com';
      final once = Redact.text(input);
      expect(Redact.text(once), once);
    });
  });
}
